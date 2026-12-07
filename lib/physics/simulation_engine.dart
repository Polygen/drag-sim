import 'dart:math';

/// Canonical audited 4th-order Runge-Kutta (RK4) Drag & Acceleration Physics Engine.
///
/// Audited against `Polygen/drag-sim` with the following mathematical fixes:
/// 1. Exact SI power-torque consistency: `P_kW = T_Nm * RPM / 9549.2966`
///    (`7127.0` mechanical HP = 745.7 W, `7023.5` metric PS = 735.5 W).
/// 2. Newton-consistent dynamic weight transfer (`dW = m * a * h_cog / L`)
///    without artificial AWD/FWD normal-force fudge multipliers.
/// 3. Realistic coasting deceleration during gear shifts (`-(F_d + F_r) / m_shift`)
///    instead of freezing acceleration at zero or skipping `dt`.
/// 4. Aspiration-aware ISA barometric air density power correction.
/// 5. Exact 400 m AND 1/4 mile (`402.336 m`) tracking with linear sub-step
///    crossing interpolation for `0-100`, `100-200`, `60 ft`, `330 ft`, `400 m`,
///    and `1/4 mile`.
class DragSimPhysics {
  static const double gravity = 9.80665;
  static const double standardAirDensity = 1.225;
  static const double kwRpmFactor = 9549.2966;
  static const double mechHpRpmFactor = 7127.0;
  static const double metricPsRpmFactor = 7023.5;

  static const double distance60ftM = 18.288;
  static const double distance330ftM = 100.584;
  static const double distance400mM = 400.0;
  static const double distanceQuarterMileM = 402.336;

  /// Parses a standard tire size string (e.g. `"205/45 R17"`) into outer rolling
  /// radius in meters. Falls back to [fallbackRadiusM] if unparseable.
  static double parseTireRadiusM(
    String? tireSize, {
    double fallbackRadiusM = 0.32,
  }) {
    if (tireSize == null || tireSize.trim().isEmpty) return fallbackRadiusM;
    final match = RegExp(
      r'(\d{3})\s*/\s*(\d{2})\s*[RrZz]?\s*(\d{2})',
    ).firstMatch(tireSize);
    if (match == null) return fallbackRadiusM;
    final widthMm = double.tryParse(match.group(1)!) ?? 205.0;
    final aspectPct = double.tryParse(match.group(2)!) ?? 45.0;
    final rimInch = double.tryParse(match.group(3)!) ?? 17.0;
    final sidewallMm = widthMm * (aspectPct / 100.0);
    final diameterMm = rimInch * 25.4 + 2.0 * sidewallMm;
    return (diameterMm / 2000.0).clamp(0.24, 0.45);
  }

  /// ISA barometric air density (kg/m^3) from altitude (m) and ambient temp (C).
  static double calculateAirDensity({
    double altitudeM = 0.0,
    double temperatureC = 20.0,
  }) {
    final double clampedAlt = altitudeM.clamp(-500.0, 6000.0);
    final double tempK = (temperatureC + 273.15).clamp(220.0, 340.0);
    final double pressurePa =
        101325.0 * pow(1.0 - 2.25577e-5 * clampedAlt, 5.25588).toDouble();
    const double rSpecific = 287.058;
    return pressurePa / (rSpecific * tempK);
  }

  /// Aerodynamic drag force (N): `F_d = 0.5 * rho * Cd * A * v^2`.
  static double calculateAeroDrag(
    double airDensity,
    double dragCoefficient,
    double frontalAreaM2,
    double speedMs,
  ) {
    return 0.5 * airDensity * dragCoefficient * frontalAreaM2 * speedMs * speedMs;
  }

  /// Rolling resistance force (N): `F_r = C_rr * m * g`.
  static double calculateRollingResistance(double crr, double weightKg) {
    return crr * weightKg * gravity;
  }

  /// Dynamic longitudinal weight transfer (N): `dW = m * a * h_cog / L`.
  static double calculateWeightTransfer(
    double weightKg,
    double accelerationMs2,
    double cogHeightM,
    double wheelbaseM,
  ) {
    if (wheelbaseM <= 0.1) return 0.0;
    return (weightKg * accelerationMs2 * cogHeightM) / wheelbaseM;
  }

  /// Newton-consistent normal force on driven wheels (N).
  /// Total normal force never exceeds `m*g + F_downforce`.
  static double calculateDrivenNormalForce(
    double weightKg,
    double weightDistFrontPct,
    String drivetrain,
    double weightTransferN, {
    double aeroDownforceN = 0.0,
  }) {
    final double totalWeightN = weightKg * gravity;
    final double totalNormalN = totalWeightN + aeroDownforceN;
    final double frontFrac = (weightDistFrontPct / 100.0).clamp(0.30, 0.75);
    final double staticFrontN = totalWeightN * frontFrac;
    final double staticRearN = totalWeightN * (1.0 - frontFrac);
    final String drive = drivetrain.toUpperCase();

    if (drive.contains('AWD') || drive.contains('4WD')) {
      return totalNormalN;
    }
    if (drive.contains('RWD')) {
      return (staticRearN + weightTransferN + aeroDownforceN * 0.5)
          .clamp(0.0, totalNormalN);
    }
    // FWD
    return (staticFrontN - weightTransferN + aeroDownforceN * 0.5)
        .clamp(0.0, totalNormalN);
  }

  /// Linear interpolation on a sorted `(rpm, torqueNm)` curve.
  static double getTorqueAtRpm(List<List<num>> torqueCurve, double rpm) {
    if (torqueCurve.isEmpty) return 0.0;
    if (rpm <= torqueCurve.first[0]) return torqueCurve.first[1].toDouble();
    if (rpm >= torqueCurve.last[0]) return torqueCurve.last[1].toDouble();

    for (int i = 0; i < torqueCurve.length - 1; i++) {
      final double r0 = torqueCurve[i][0].toDouble();
      final double r1 = torqueCurve[i + 1][0].toDouble();
      if (rpm >= r0 && rpm <= r1) {
        final double span = r1 - r0;
        if (span <= 0) return torqueCurve[i][1].toDouble();
        final double t = (rpm - r0) / span;
        final double nm0 = torqueCurve[i][1].toDouble();
        final double nm1 = torqueCurve[i + 1][1].toDouble();
        return nm0 + t * (nm1 - nm0);
      }
    }
    return torqueCurve.last[1].toDouble();
  }

  /// Builds a physically consistent torque curve from peak HP, peak torque,
  /// peak RPMs, redline, and aspiration when no dyno table is supplied.
  static List<List<num>> buildParametricTorqueCurve({
    required double peakHp,
    required double peakTorqueNm,
    required double redlineRpm,
    double idleRpm = 800.0,
    double? peakTorqueRpm,
    double? peakPowerRpm,
    String aspiration = 'NA',
  }) {
    final bool isTurbo = aspiration.toLowerCase().contains('turbo');
    final bool isSupercharged = aspiration.toLowerCase().contains('kompres') ||
        aspiration.toLowerCase().contains('super');
    final double pTqRpm = (peakTorqueRpm ??
            (isTurbo
                ? redlineRpm * 0.42
                : (isSupercharged ? redlineRpm * 0.52 : redlineRpm * 0.62)))
        .clamp(idleRpm + 800.0, redlineRpm - 1000.0);
    final double pHpRpm = (peakPowerRpm ?? redlineRpm * 0.88)
        .clamp(pTqRpm + 400.0, redlineRpm);

    // Exact torque at peak power RPM from SI P = T * omega
    final double torqueAtPeakHp =
        min(peakTorqueNm, (peakHp * mechHpRpmFactor) / pHpRpm);
    final double lowRpmFactor = isTurbo ? 0.58 : (isSupercharged ? 0.82 : 0.72);

    final rpms = <double>{
      idleRpm,
      idleRpm + (pTqRpm - idleRpm) * 0.45,
      pTqRpm,
      pTqRpm + (pHpRpm - pTqRpm) * 0.5,
      pHpRpm,
      redlineRpm,
    }.toList()
      ..sort();

    return rpms.map((rpm) {
      double nm;
      if (rpm <= pTqRpm) {
        final f = ((rpm - idleRpm) / max(1.0, pTqRpm - idleRpm)).clamp(0.0, 1.0);
        nm = peakTorqueNm * (lowRpmFactor + (1.0 - lowRpmFactor) * sin(f * pi * 0.5));
      } else if (rpm <= pHpRpm) {
        final f = ((rpm - pTqRpm) / max(1.0, pHpRpm - pTqRpm)).clamp(0.0, 1.0);
        nm = peakTorqueNm - (peakTorqueNm - torqueAtPeakHp) * f;
      } else {
        final f = ((rpm - pHpRpm) / max(1.0, redlineRpm - pHpRpm)).clamp(0.0, 1.0);
        nm = torqueAtPeakHp * (1.0 - 0.14 * f);
      }
      return <num>[rpm, nm];
    }).toList();
  }

  /// Main RK4 Drag & Acceleration Simulator.
  ///
  /// Returns all backward-compatible keys (`elapsed_time_s`, `speed_at_end_kmh`,
  /// `timeTo100`, `quarterMileTime`, `quarterMileSpeedKmh`, `split_60ft_s`,
  /// `split_330ft_s`, `total_slip_time_s`, `gear_shifts`, `slip_events`,
  /// `time_series`, `mode_target_met`) plus `time100To200`, `time400m`, and
  /// `speed400mKmh`.
  static Map<String, dynamic> simulate(Map<String, dynamic> config) {
    const double dt = 0.002;

    double timeS = 0.0;
    double distanceM = 0.0;
    double speedMs = 0.0;
    double accelerationMs2 = 0.0;

    final int launchGear = (config['launchGear'] as num?)?.toInt() ?? 1;
    final List<double> gearRatios = (config['gearRatios'] as List?)
            ?.map((e) => (e as num).toDouble())
            .where((r) => r > 0)
            .toList() ??
        <double>[3.5, 2.0, 1.4, 1.0, 0.8];
    int currentGearIndex = (launchGear - 1).clamp(0, gearRatios.length - 1);
    bool isShifting = false;
    double shiftTimeRemaining = 0.0;

    double slipTimeTotal = 0.0;
    final List<Map<String, dynamic>> slipEvents = [];
    final List<Map<String, dynamic>> gearShifts = [];
    final List<Map<String, dynamic>> timeSeries = [];

    double split60ft = 0.0;
    double split330ft = 0.0;
    double? timeTo100;
    double? timeTo200;
    double? time400m;
    double? speed400mKmh;
    double? quarterMileTime;
    double? quarterMileSpeedKmh;

    // Vehicle parameters
    final double driverWeightKg = (config['driverWeightKg'] as num?)?.toDouble() ?? 80.0;
    final double weight = ((config['weightKg'] as num?)?.toDouble() ?? 1200.0) + driverWeightKg;
    final double weightFrontPct = (config['weightDistFrontPct'] as num?)?.toDouble() ?? 54.0;
    final String drivetrain = (config['drivetrain'] as String?) ?? 'RWD';
    final double wheelbase = (config['wheelbaseM'] as num?)?.toDouble() ?? 2.55;
    final double cogHeight = (config['cogHeightM'] as num?)?.toDouble() ?? 0.50;
    final double dragCoefficient = (config['dragCoefficient'] as num?)?.toDouble() ?? 0.32;
    final double frontalArea = (config['frontalAreaM2'] as num?)?.toDouble() ?? 2.05;
    final double crr = (config['rollingResistanceCoefficient'] as num?)?.toDouble() ?? 0.012;
    final double tireRadiusM = (config['tireRadiusM'] as num?)?.toDouble() ??
        parseTireRadiusM(config['tireSize'] as String?);
    final double aeroDownforceCoeff =
        (config['downforceCoeff'] as num?)?.toDouble() ?? 0.0;

    // Engine & torque curve
    final double redlineRpm = (config['redlineRpm'] as num?)?.toDouble() ?? 7500.0;
    final double idleRpm = (config['idleRpm'] as num?)?.toDouble() ?? 800.0;
    final String aspiration = (config['aspiration'] as String?) ?? 'NA';
    final List<List<num>> torqueCurve = ((config['torqueCurve'] as List?)
            ?.map((e) => (e as List).cast<num>().toList())
            .toList() ??
        <List<num>>[])
      ..sort((a, b) => a[0].compareTo(b[0]));

    // Transmission
    final double finalDrive = (config['finalDriveRatio'] as num?)?.toDouble() ?? 3.5;
    final double shiftTimeMs = (config['shiftTimeMs'] as num?)?.toDouble() ?? 200.0;
    final double efficiency = ((config['efficiencyPct'] as num?)?.toDouble() ?? 88.0) / 100.0;
    final String transmissionType =
        (config['transmissionType'] as String? ?? '').toLowerCase();
    final bool isCvt = transmissionType.contains('cvt');

    // Tire & surface
    final double mu = (config['mu'] as num?)?.toDouble() ?? 1.0;
    final double tractionFactor = (config['tractionFactor'] as num?)?.toDouble() ?? 1.0;
    final double tirePressurePsi = (config['tirePressurePsi'] as num?)?.toDouble() ?? 32.0;
    final double pressureGripMod =
        (1.0 - ((tirePressurePsi - 30.0).abs() * 0.004)).clamp(0.88, 1.04);
    final String driverStyle = (config['driverStyle'] as String?) ?? 'balanced';
    final bool launchControl = (config['launchControl'] as bool?) ?? false;

    // Environment
    final double altitude = (config['altitudeM'] as num?)?.toDouble() ?? 0.0;
    final double tempC = (config['temperatureC'] as num?)?.toDouble() ?? 20.0;
    final double airDensity = calculateAirDensity(
      altitudeM: altitude,
      temperatureC: tempC,
    );
    final bool isForcedInduction = aspiration.toLowerCase().contains('turbo') ||
        aspiration.toLowerCase().contains('kompres') ||
        aspiration.toLowerCase().contains('super');
    final double densityRatio = airDensity / standardAirDensity;
    final double powerLossFactor = isForcedInduction
        ? pow(densityRatio, 0.35).toDouble()
        : densityRatio;

    double shiftTimeSec = max(0.0, shiftTimeMs / 1000.0);
    double targetLaunchRpm =
        (config['launchRpm'] as num?)?.toDouble() ?? (idleRpm + 2400.0);

    if (driverStyle == 'aggressive') {
      shiftTimeSec = max(0.04, shiftTimeSec - 0.04);
      targetLaunchRpm = min(redlineRpm - 500.0, targetLaunchRpm + 500.0);
    } else if (driverStyle == 'smooth') {
      shiftTimeSec += 0.12;
      targetLaunchRpm = max(idleRpm + 800.0, targetLaunchRpm - 400.0);
    }

    final Map<dynamic, dynamic>? boostByGear =
        config['boostByGear'] as Map<dynamic, dynamic>?;
    final double nosShotHp = (config['nosShot'] as num?)?.toDouble() ?? 0.0;
    final double? topSpeedKmh = (config['topSpeedKmh'] as num?)?.toDouble();
    final double maxSpeedMs = topSpeedKmh != null ? topSpeedKmh / 3.6 : 1000.0;

    final String mode = (config['raceMode'] as String?) ?? '400m';
    double engineRpm = targetLaunchRpm;

    if (mode == '100-200') {
      speedMs = 100.0 / 3.6;
      timeTo100 = 0.0;
      for (int g = 0; g < gearRatios.length; g++) {
        final double wRpm = (speedMs * 60.0) / (2.0 * pi * tireRadiusM);
        final double eRpm = wRpm * gearRatios[g] * finalDrive;
        if (eRpm > 3000.0 && eRpm < redlineRpm - 500.0) {
          currentGearIndex = g;
        }
      }
      final double finalWheelRpm = (speedMs * 60.0) / (2.0 * pi * tireRadiusM);
      engineRpm = finalWheelRpm * gearRatios[currentGearIndex] * finalDrive;
    }

    // Helper: compute instantaneous acceleration at speed v for current gear/shift state
    ({double accel, double rpm, double slipPct}) evalDynamics(
      double v,
      double prevAccel,
      bool shifting,
    ) {
      final double aeroDrag =
          calculateAeroDrag(airDensity, dragCoefficient, frontalArea, v);
      final double rollingResistance = calculateRollingResistance(crr, weight);

      if (shifting) {
        // Realistic coasting deceleration during gear shift torque cut
        final double shiftMass = weight * 1.04;
        return (
          accel: -(aeroDrag + rollingResistance) / shiftMass,
          rpm: engineRpm,
          slipPct: 0.0,
        );
      }

      final double wheelRpm = (v * 60.0) / (2.0 * pi * tireRadiusM);
      double overallRatio = gearRatios[currentGearIndex] * finalDrive;
      double calcRpm;

      if (isCvt) {
        // CVT holds near peak power band once moving
        final double targetCvtRpm = redlineRpm * 0.86;
        final double minRatio = gearRatios.last * finalDrive;
        final double maxRatio = gearRatios.first * finalDrive;
        if (wheelRpm > 1.0) {
          overallRatio = (targetCvtRpm / wheelRpm).clamp(minRatio, maxRatio);
        }
        calcRpm = max(targetLaunchRpm * (v < 8.0 ? 1.0 : 0.0), wheelRpm * overallRatio);
      } else {
        calcRpm = wheelRpm * overallRatio;
      }

      double rpm;
      if (calcRpm < targetLaunchRpm &&
          currentGearIndex == (launchGear - 1).clamp(0, gearRatios.length - 1)) {
        rpm = max(calcRpm, targetLaunchRpm);
      } else if (calcRpm < idleRpm) {
        rpm = max(calcRpm, idleRpm);
      } else {
        rpm = calcRpm;
      }

      final bool revLimiterCut = rpm > redlineRpm;
      double engineTorque =
          revLimiterCut ? 0.0 : getTorqueAtRpm(torqueCurve, rpm);

      // Boost by gear HP cap (consistent SI constant)
      final int gearNum = currentGearIndex + 1;
      if (boostByGear != null) {
        final rawLimit = boostByGear[gearNum] ?? boostByGear['$gearNum'];
        if (rawLimit != null && rawLimit.toString().isNotEmpty) {
          final double? hpLimit = double.tryParse(rawLimit.toString());
          if (hpLimit != null && hpLimit > 0) {
            final double currentHp =
                (engineTorque * max(rpm, 1000.0)) / mechHpRpmFactor;
            if (currentHp > hpLimit) {
              engineTorque = (hpLimit * mechHpRpmFactor) / max(rpm, 1000.0);
            }
          }
        }
      }

      engineTorque *= powerLossFactor;

      if (nosShotHp > 0 && currentGearIndex >= 1 && v > 13.8) {
        engineTorque += (nosShotHp * mechHpRpmFactor) / max(rpm, 3000.0);
      }

      final double wheelTorque = engineTorque * overallRatio * efficiency;
      final double grossWheelForce = wheelTorque / tireRadiusM;

      final double aeroDownforce =
          0.5 * airDensity * aeroDownforceCoeff * frontalArea * v * v;
      final double weightTransfer = calculateWeightTransfer(
        weight,
        max(0.0, prevAccel),
        cogHeight,
        wheelbase,
      );
      final double drivenNormalForce = calculateDrivenNormalForce(
        weight,
        weightFrontPct,
        drivetrain,
        weightTransfer,
        aeroDownforceN: aeroDownforce,
      );
      final double maxTractionForce =
          drivenNormalForce * mu * tractionFactor * pressureGripMod;

      double appliedForce = grossWheelForce;
      double slipPct = 0.0;
      if (grossWheelForce > maxTractionForce && maxTractionForce > 0) {
        if (launchControl || driverStyle == 'smooth') {
          appliedForce = maxTractionForce * 0.99;
          slipPct = 2.0;
        } else if (driverStyle == 'aggressive') {
          appliedForce = maxTractionForce * 0.85;
          slipPct =
              ((grossWheelForce - maxTractionForce) / grossWheelForce) * 100.0;
        } else {
          appliedForce = maxTractionForce * 0.94;
          slipPct =
              ((grossWheelForce - maxTractionForce) / grossWheelForce) * 100.0;
        }
      }

      final double netForce = appliedForce - aeroDrag - rollingResistance;
      final double inertiaFactor =
          1.04 + 0.0015 * (overallRatio * overallRatio);
      final double dynamicMass = weight * inertiaFactor;

      return (
        accel: netForce / dynamicMass,
        rpm: rpm,
        slipPct: slipPct,
      );
    }

    double timeAtConstantSpeed = 0.0;
    final double maxSimulationTime = mode == 'Top Speed' ? 300.0 : 60.0;
    bool isFinished = false;
    int stepCount = 0;

    while (!isFinished && timeS < maxSimulationTime) {
      final double prevTimeS = timeS;
      final double prevDistM = distanceM;
      final double prevSpeedMs = speedMs;

      // Gear shift trigger (non-CVT)
      if (!isShifting && !isCvt) {
        final double wheelRpm = (speedMs * 60.0) / (2.0 * pi * tireRadiusM);
        final double calcRpm =
            wheelRpm * gearRatios[currentGearIndex] * finalDrive;
        if (calcRpm > redlineRpm - 180.0 &&
            currentGearIndex < gearRatios.length - 1) {
          gearShifts.add({
            'time': double.parse(timeS.toStringAsFixed(3)),
            'gear': currentGearIndex + 2,
          });
          currentGearIndex++;
          if (shiftTimeSec > 0) {
            isShifting = true;
            shiftTimeRemaining = shiftTimeSec;
          }
        }
      }

      // 4th-order Runge-Kutta (RK4) integration for (distance, speed)
      final s1 = evalDynamics(speedMs, accelerationMs2, isShifting);
      final double k1v = s1.accel;
      final double k1x = speedMs;

      final double v2 = max(0.0, speedMs + 0.5 * dt * k1v);
      final s2 = evalDynamics(v2, k1v, isShifting);
      final double k2v = s2.accel;
      final double k2x = v2;

      final double v3 = max(0.0, speedMs + 0.5 * dt * k2v);
      final s3 = evalDynamics(v3, k2v, isShifting);
      final double k3v = s3.accel;
      final double k3x = v3;

      final double v4 = max(0.0, speedMs + dt * k3v);
      final s4 = evalDynamics(v4, k3v, isShifting);
      final double k4v = s4.accel;
      final double k4x = v4;

      speedMs += (dt / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
      distanceM += (dt / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);
      if (speedMs < 0.0) speedMs = 0.0;
      accelerationMs2 = (k1v + 2.0 * k2v + 2.0 * k3v + k4v) / 6.0;
      engineRpm = s1.rpm;

      if (speedMs > maxSpeedMs) {
        speedMs = maxSpeedMs;
        accelerationMs2 = 0.0;
      }

      if (isShifting) {
        shiftTimeRemaining -= dt;
        if (shiftTimeRemaining <= 0.0) {
          isShifting = false;
        }
      } else if (s1.slipPct > 1.0) {
        slipTimeTotal += dt * (driverStyle == 'smooth' || launchControl ? 0.15 : 1.0);
        if (stepCount % 25 == 0) {
          slipEvents.add({
            'distance': double.parse(distanceM.toStringAsFixed(2)),
            'time': double.parse(timeS.toStringAsFixed(3)),
            'pct': double.parse(s1.slipPct.toStringAsFixed(1)),
          });
        }
      }

      timeS += dt;
      stepCount++;

      // Linear sub-step crossing interpolation helper
      double interpTime(double prevVal, double nextVal, double target) {
        final double span = nextVal - prevVal;
        if (span.abs() < 1e-9) return timeS;
        final double f = ((target - prevVal) / span).clamp(0.0, 1.0);
        return prevTimeS + f * dt;
      }

      double interpSpeedKmh(double prevVal, double nextVal, double target) {
        final double span = nextVal - prevVal;
        if (span.abs() < 1e-9) return speedMs * 3.6;
        final double f = ((target - prevVal) / span).clamp(0.0, 1.0);
        return (prevSpeedMs + f * (speedMs - prevSpeedMs)) * 3.6;
      }

      final double prevKmh = prevSpeedMs * 3.6;
      final double currentKmh = speedMs * 3.6;

      if (timeTo100 == null && currentKmh >= 100.0) {
        timeTo100 = interpTime(prevKmh, currentKmh, 100.0);
      }
      if (timeTo200 == null && currentKmh >= 200.0) {
        timeTo200 = interpTime(prevKmh, currentKmh, 200.0);
      }
      if (split60ft == 0.0 && distanceM >= distance60ftM) {
        split60ft = interpTime(prevDistM, distanceM, distance60ftM);
      }
      if (split330ft == 0.0 && distanceM >= distance330ftM) {
        split330ft = interpTime(prevDistM, distanceM, distance330ftM);
      }
      if (time400m == null && distanceM >= distance400mM) {
        time400m = interpTime(prevDistM, distanceM, distance400mM);
        speed400mKmh = interpSpeedKmh(prevDistM, distanceM, distance400mM);
      }
      if (quarterMileTime == null && distanceM >= distanceQuarterMileM) {
        quarterMileTime = interpTime(prevDistM, distanceM, distanceQuarterMileM);
        quarterMileSpeedKmh =
            interpSpeedKmh(prevDistM, distanceM, distanceQuarterMileM);
      }

      if (mode == '200m' && distanceM >= 200.0) isFinished = true;
      if (mode == '400m' && distanceM >= distanceQuarterMileM) isFinished = true;
      if (mode == '1/4mile' && distanceM >= distanceQuarterMileM) {
        isFinished = true;
      }
      if (mode == '800m' && distanceM >= 800.0) isFinished = true;
      if (mode == '0-100' && currentKmh >= 100.0) isFinished = true;
      if (mode == '100-200' && currentKmh >= 200.0) isFinished = true;
      if (mode == 'Top Speed') {
        if (accelerationMs2 <= 0.05 && currentKmh > 50.0) {
          timeAtConstantSpeed += dt;
          if (timeAtConstantSpeed > 2.0) isFinished = true;
        } else {
          timeAtConstantSpeed = 0.0;
        }
      }

      if (stepCount % 10 == 0 || isFinished) {
        timeSeries.add({
          'time': double.parse(timeS.toStringAsFixed(3)),
          'distance': double.parse(distanceM.toStringAsFixed(2)),
          'speed_kmh': double.parse(currentKmh.toStringAsFixed(1)),
          'rpm': engineRpm.round(),
          'gear': currentGearIndex + 1,
          'slipPct': isShifting ? 0 : s1.slipPct.round(),
        });
      }
    }

    final double? time100To200 =
        (timeTo100 != null && timeTo200 != null) ? timeTo200 - timeTo100 : null;
    final double finalElapsed = switch (mode) {
      '400m' => time400m ?? timeS,
      '1/4mile' => quarterMileTime ?? timeS,
      '0-100' => timeTo100 ?? timeS,
      '100-200' => timeTo200 ?? timeS,
      _ => timeS,
    };
    final double finalSpeedKmh = switch (mode) {
      '400m' => speed400mKmh ?? (speedMs * 3.6),
      '1/4mile' => quarterMileSpeedKmh ?? (speedMs * 3.6),
      _ => speedMs * 3.6,
    };

    return {
      'elapsed_time_s': double.parse(finalElapsed.toStringAsFixed(3)),
      'speed_at_end_kmh': double.parse(finalSpeedKmh.toStringAsFixed(1)),
      'timeTo100':
          timeTo100 != null ? double.parse(timeTo100.toStringAsFixed(3)) : null,
      'time100To200': time100To200 != null
          ? double.parse(time100To200.toStringAsFixed(3))
          : null,
      'time400m':
          time400m != null ? double.parse(time400m.toStringAsFixed(3)) : null,
      'speed400mKmh': speed400mKmh != null
          ? double.parse(speed400mKmh.toStringAsFixed(1))
          : null,
      'quarterMileTime': quarterMileTime != null
          ? double.parse(quarterMileTime.toStringAsFixed(3))
          : null,
      'quarterMileSpeedKmh': quarterMileSpeedKmh != null
          ? double.parse(quarterMileSpeedKmh.toStringAsFixed(1))
          : null,
      'split_60ft_s': double.parse(split60ft.toStringAsFixed(3)),
      'split_330ft_s': double.parse(split330ft.toStringAsFixed(3)),
      'total_slip_time_s': double.parse(slipTimeTotal.toStringAsFixed(3)),
      'gear_shifts': gearShifts,
      'slip_events': slipEvents,
      'time_series': timeSeries,
      'mode_target_met': isFinished,
    };
  }
}
