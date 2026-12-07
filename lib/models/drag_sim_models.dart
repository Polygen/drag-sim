class DragSimVehicle {
  final String make;
  final String model;
  final String yearRange;
  final String bodyStyle;
  final int curbWeightKg;
  final int weightDistributionFrontPct;
  final String drivetrainStock;
  final int wheelbaseMm;
  final int trackWidthFrontMm;
  final int trackWidthRearMm;
  final int engineBayMaxDisplacementCc;
  final int engineBayMaxWidthMm;
  final int engineBayMaxLengthMm;
  final String stockEngineCode;
  final int stockHp;
  final int stockTorqueNm;
  final String stockTransmission;
  final int chassisRigidityScore;
  final double aeroDragCoefficient;
  final double frontalAreaM2;
  final int fuelTankCapacityL;
  final String notes;
  final int topSpeedKmh;

  DragSimVehicle({
    required this.make,
    required this.model,
    required this.yearRange,
    required this.bodyStyle,
    required this.curbWeightKg,
    required this.weightDistributionFrontPct,
    required this.drivetrainStock,
    required this.wheelbaseMm,
    required this.trackWidthFrontMm,
    required this.trackWidthRearMm,
    required this.engineBayMaxDisplacementCc,
    required this.engineBayMaxWidthMm,
    required this.engineBayMaxLengthMm,
    required this.stockEngineCode,
    required this.stockHp,
    required this.stockTorqueNm,
    required this.stockTransmission,
    required this.chassisRigidityScore,
    required this.aeroDragCoefficient,
    required this.frontalAreaM2,
    required this.fuelTankCapacityL,
    required this.notes,
    required this.topSpeedKmh,
  });

  factory DragSimVehicle.fromJson(Map<String, dynamic> json) {
    return DragSimVehicle(
      make: json['make'] as String? ?? '',
      model: json['model'] as String? ?? '',
      yearRange: json['year_range'] as String? ?? '',
      bodyStyle: json['body_style'] as String? ?? '',
      curbWeightKg: (json['curb_weight_kg'] as num?)?.toInt() ?? 0,
      weightDistributionFrontPct: (json['weight_distribution_front_pct'] as num?)?.toInt() ?? 50,
      drivetrainStock: json['drivetrain_stock'] as String? ?? '',
      wheelbaseMm: (json['wheelbase_mm'] as num?)?.toInt() ?? 0,
      trackWidthFrontMm: (json['track_width_front_mm'] as num?)?.toInt() ?? 0,
      trackWidthRearMm: (json['track_width_rear_mm'] as num?)?.toInt() ?? 0,
      engineBayMaxDisplacementCc: (json['engine_bay_max_displacement_cc'] as num?)?.toInt() ?? 0,
      engineBayMaxWidthMm: (json['engine_bay_max_width_mm'] as num?)?.toInt() ?? 0,
      engineBayMaxLengthMm: (json['engine_bay_max_length_mm'] as num?)?.toInt() ?? 0,
      stockEngineCode: json['stock_engine_code'] as String? ?? '',
      stockHp: (json['stock_hp'] as num?)?.toInt() ?? 0,
      stockTorqueNm: (json['stock_torque_nm'] as num?)?.toInt() ?? 0,
      stockTransmission: json['stock_transmission'] as String? ?? '',
      chassisRigidityScore: (json['chassis_rigidity_score'] as num?)?.toInt() ?? 0,
      aeroDragCoefficient: (json['aero_drag_coefficient'] as num?)?.toDouble() ?? 0.3,
      frontalAreaM2: (json['frontal_area_m2'] as num?)?.toDouble() ?? 2.0,
      fuelTankCapacityL: (json['fuel_tank_capacity_l'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String? ?? '',
      topSpeedKmh: (json['top_speed_kmh'] as num?)?.toInt() ?? 0,
    );
  }
}

class DragSimEngineCurvePoint {
  final int rpm;
  final int value;

  DragSimEngineCurvePoint({required this.rpm, required this.value});

  factory DragSimEngineCurvePoint.fromJson(Map<String, dynamic> json, String valueKey) {
    return DragSimEngineCurvePoint(
      rpm: (json['rpm'] as num?)?.toInt() ?? 0,
      value: (json[valueKey] as num?)?.toInt() ?? 0,
    );
  }
}

class DragSimEngine {
  final String engineCode;
  final String originCar;
  final int displacementCc;
  final int cylinderCount;
  final String configuration;
  final String aspiration;
  final String stockHpAtRpm;
  final String stockTorqueNmAtRpm;
  final int redlineRpm;
  final int idleRpm;
  final int engineWeightKg;
  final int engineWidthMm;
  final int engineLengthMm;
  final int engineHeightMm;
  final String orientation;
  final String fuelTypeRequired;
  final List<DragSimEngineCurvePoint> powerCurveRpmPoints;
  final List<DragSimEngineCurvePoint> torqueCurveRpmPoints;
  final String compressionRatio;
  final double maxBoostBar;
  final String intercoolerType;
  final String coolingType;
  final String oilTypeRecommended;
  final String notes;

  DragSimEngine({
    required this.engineCode,
    required this.originCar,
    required this.displacementCc,
    required this.cylinderCount,
    required this.configuration,
    required this.aspiration,
    required this.stockHpAtRpm,
    required this.stockTorqueNmAtRpm,
    required this.redlineRpm,
    required this.idleRpm,
    required this.engineWeightKg,
    required this.engineWidthMm,
    required this.engineLengthMm,
    required this.engineHeightMm,
    required this.orientation,
    required this.fuelTypeRequired,
    required this.powerCurveRpmPoints,
    required this.torqueCurveRpmPoints,
    required this.compressionRatio,
    required this.maxBoostBar,
    required this.intercoolerType,
    required this.coolingType,
    required this.oilTypeRecommended,
    required this.notes,
  });

  factory DragSimEngine.fromJson(Map<String, dynamic> json) {
    return DragSimEngine(
      engineCode: json['engine_code'] as String? ?? '',
      originCar: json['origin_car'] as String? ?? '',
      displacementCc: (json['displacement_cc'] as num?)?.toInt() ?? 0,
      cylinderCount: (json['cylinder_count'] as num?)?.toInt() ?? 0,
      configuration: json['configuration'] as String? ?? '',
      aspiration: json['aspiration'] as String? ?? '',
      stockHpAtRpm: json['stock_hp_at_rpm'] as String? ?? '',
      stockTorqueNmAtRpm: json['stock_torque_nm_at_rpm'] as String? ?? '',
      redlineRpm: (json['redline_rpm'] as num?)?.toInt() ?? 7000,
      idleRpm: (json['idle_rpm'] as num?)?.toInt() ?? 800,
      engineWeightKg: (json['engine_weight_kg'] as num?)?.toInt() ?? 0,
      engineWidthMm: (json['engine_width_mm'] as num?)?.toInt() ?? 0,
      engineLengthMm: (json['engine_length_mm'] as num?)?.toInt() ?? 0,
      engineHeightMm: (json['engine_height_mm'] as num?)?.toInt() ?? 0,
      orientation: json['orientation'] as String? ?? '',
      fuelTypeRequired: json['fuel_type_required'] as String? ?? '',
      powerCurveRpmPoints: (json['power_curve_rpm_points'] as List?)
              ?.map((e) => DragSimEngineCurvePoint.fromJson(e as Map<String, dynamic>, 'hp'))
              .toList() ??
          [],
      torqueCurveRpmPoints: (json['torque_curve_rpm_points'] as List?)
              ?.map((e) => DragSimEngineCurvePoint.fromJson(e as Map<String, dynamic>, 'nm'))
              .toList() ??
          [],
      compressionRatio: json['compression_ratio'] as String? ?? '',
      maxBoostBar: (json['max_boost_bar'] as num?)?.toDouble() ?? 0.0,
      intercoolerType: json['intercooler_type'] as String? ?? '',
      coolingType: json['cooling_type'] as String? ?? '',
      oilTypeRecommended: json['oil_type_recommended'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
    );
  }
}

class DragSimTransmission {
  final String transmissionCode;
  final String originCar;
  final String type;
  final int gearCount;
  final List<double> gearRatios;
  final double finalDriveRatio;
  final int maxTorqueCapacityNm;
  final int shiftTimeMs;
  final int weightKg;
  final int efficiencyPct;
  final List<String> compatibleEngineCodes;
  final String notes;

  DragSimTransmission({
    required this.transmissionCode,
    required this.originCar,
    required this.type,
    required this.gearCount,
    required this.gearRatios,
    required this.finalDriveRatio,
    required this.maxTorqueCapacityNm,
    required this.shiftTimeMs,
    required this.weightKg,
    required this.efficiencyPct,
    required this.compatibleEngineCodes,
    required this.notes,
  });

  factory DragSimTransmission.fromJson(Map<String, dynamic> json) {
    List<double> parsedGearRatios = [];
    if (json['gear_ratios'] is List) {
      parsedGearRatios = (json['gear_ratios'] as List).map((e) => (e as num).toDouble()).toList();
    } else if (json['gear_ratios'] is Map) {
      final map = json['gear_ratios'] as Map;
      final sortedKeys = map.keys.toList()..sort();
      for (var k in sortedKeys) {
        parsedGearRatios.add((map[k] as num).toDouble());
      }
    }

    return DragSimTransmission(
      transmissionCode: json['transmission_code'] as String? ?? '',
      originCar: json['origin_car'] as String? ?? '',
      type: json['type'] as String? ?? '',
      gearCount: (json['gear_count'] as num?)?.toInt() ?? 0,
      gearRatios: parsedGearRatios,
      finalDriveRatio: (json['final_drive_ratio'] as num?)?.toDouble() ?? 0.0,
      maxTorqueCapacityNm: (json['max_torque_capacity_nm'] as num?)?.toInt() ?? 0,
      shiftTimeMs: (json['shift_time_ms'] as num?)?.toInt() ?? (json['shift_time_ms_estimated'] as num?)?.toInt() ?? 200,
      weightKg: (json['weight_kg'] as num?)?.toInt() ?? 0,
      efficiencyPct: (json['efficiency_pct'] as num?)?.toInt() ?? 0,
      compatibleEngineCodes: (json['compatible_engine_codes'] as List?)?.map((e) => e as String).toList() ?? [],
      notes: json['notes'] as String? ?? '',
    );
  }
}

class DragSimTireCompound {
  final String id;
  final String name;
  final double muPrepDry;
  final double muUnprepDry;
  final double muStreetDry;
  final double muStreetWet;
  final int optimalTempCMin;
  final int optimalTempCMax;
  final int coldPenaltyPct;
  final String description;

  DragSimTireCompound({
    required this.id,
    required this.name,
    required this.muPrepDry,
    required this.muUnprepDry,
    required this.muStreetDry,
    required this.muStreetWet,
    required this.optimalTempCMin,
    required this.optimalTempCMax,
    required this.coldPenaltyPct,
    required this.description,
  });

  factory DragSimTireCompound.fromJson(Map<String, dynamic> json) {
    return DragSimTireCompound(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      muPrepDry: (json['mu_prep_dry'] as num?)?.toDouble() ?? 0.0,
      muUnprepDry: (json['mu_unprep_dry'] as num?)?.toDouble() ?? 0.0,
      muStreetDry: (json['mu_street_dry'] as num?)?.toDouble() ?? 0.0,
      muStreetWet: (json['mu_street_wet'] as num?)?.toDouble() ?? 0.0,
      optimalTempCMin: (json['optimal_temp_c_min'] as num?)?.toInt() ?? 0,
      optimalTempCMax: (json['optimal_temp_c_max'] as num?)?.toInt() ?? 0,
      coldPenaltyPct: (json['cold_penalty_pct'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
    );
  }
}

class DragSimModification {
  final String id;
  final String name;
  final String category;
  final double? hpMultiplier;
  final int? weightChangeKg;
  final int? costEst;
  final String description;
  final double? tractionFactorOverride;
  final double? gearRatioMultiplier;
  final int? shiftTimeOverrideMs;
  final int? cogHeightChangeMm;
  final int? rigidityScoreChange;

  DragSimModification({
    required this.id,
    required this.name,
    required this.category,
    this.hpMultiplier,
    this.weightChangeKg,
    this.costEst,
    required this.description,
    this.tractionFactorOverride,
    this.gearRatioMultiplier,
    this.shiftTimeOverrideMs,
    this.cogHeightChangeMm,
    this.rigidityScoreChange,
  });

  factory DragSimModification.fromJson(Map<String, dynamic> json) {
    return DragSimModification(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? '',
      hpMultiplier: (json['hp_multiplier'] as num?)?.toDouble(),
      weightChangeKg: (json['weight_change_kg'] as num?)?.toInt(),
      costEst: (json['cost_est'] as num?)?.toInt(),
      description: json['description'] as String? ?? '',
      tractionFactorOverride: (json['traction_factor_override'] as num?)?.toDouble(),
      gearRatioMultiplier: (json['gear_ratio_multiplier'] as num?)?.toDouble(),
      shiftTimeOverrideMs: (json['shift_time_override_ms'] as num?)?.toInt(),
      cogHeightChangeMm: (json['cog_height_change_mm'] as num?)?.toInt(),
      rigidityScoreChange: (json['rigidity_score_change'] as num?)?.toInt(),
    );
  }
}
