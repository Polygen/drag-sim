import 'package:drag_sim/drag_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DragSimPhysics RK4 Audit', () {
    Map<String, dynamic> supraConfig({
      double altitudeM = 0,
      double temperatureC = 20,
      double shiftTimeMs = 180,
      String drivetrain = 'RWD',
      double mu = 1.25,
    }) {
      return {
        'weightKg': 1490,
        'weightDistFrontPct': 53,
        'drivetrain': drivetrain,
        'wheelbaseM': 2.55,
        'cogHeightM': 0.48,
        'dragCoefficient': 0.31,
        'frontalAreaM2': 1.98,
        'rollingResistanceCoefficient': 0.012,
        'tireRadiusM': DragSimPhysics.parseTireRadiusM('255/40 R17'),
        'torqueCurve': DragSimPhysics.buildParametricTorqueCurve(
          peakHp: 320,
          peakTorqueNm: 440,
          redlineRpm: 7000,
          aspiration: 'Turbo',
        ),
        'redlineRpm': 7000,
        'idleRpm': 800,
        'aspiration': 'Turbo',
        'gearRatios': <double>[3.827, 2.360, 1.685, 1.312, 1.000, 0.793],
        'finalDriveRatio': 3.266,
        'shiftTimeMs': shiftTimeMs,
        'efficiencyPct': 90,
        'mu': mu,
        'tractionFactor': 1.0,
        'driverStyle': 'balanced',
        'altitudeM': altitudeM,
        'temperatureC': temperatureC,
        'raceMode': '400m',
      };
    }

    test('tracks both 400 m and exact 1/4 mile (402.336 m) with quarterMileTime > time400m', () {
      final res = DragSimPhysics.simulate(supraConfig());
      expect(res['mode_target_met'], isTrue);
      final t400 = (res['time400m'] as num).toDouble();
      final tQm = (res['quarterMileTime'] as num).toDouble();
      expect(t400, inInclusiveRange(11.5, 15.0));
      expect(tQm, greaterThan(t400));
      expect(tQm - t400, lessThan(0.15));
      expect((res['split_60ft_s'] as num).toDouble(), inInclusiveRange(1.5, 2.8));
      expect((res['timeTo100'] as num).toDouble(), inInclusiveRange(3.5, 6.5));
    });

    test('Newton-consistent driven normal force never exceeds m*g for AWD', () {
      const m = 1500.0;
      final nAwd = DragSimPhysics.calculateDrivenNormalForce(m, 55, 'AWD', 2000);
      expect(nAwd, closeTo(m * DragSimPhysics.gravity, 1e-6));
      final nRwd = DragSimPhysics.calculateDrivenNormalForce(m, 55, 'RWD', 2000);
      final nFwd = DragSimPhysics.calculateDrivenNormalForce(m, 55, 'FWD', 2000);
      expect(nRwd + nFwd, closeTo(m * DragSimPhysics.gravity, 1e-6));
    });

    test('longer shift time increases elapsed time due to coasting drag deceleration', () {
      final fastShift = DragSimPhysics.simulate(supraConfig(shiftTimeMs: 60));
      final slowShift = DragSimPhysics.simulate(supraConfig(shiftTimeMs: 400));
      expect(
        (slowShift['quarterMileTime'] as num).toDouble(),
        greaterThan((fastShift['quarterMileTime'] as num).toDouble()),
      );
    });

    test('higher altitude and warmer air reduce air density and slow acceleration', () {
      final seaLevelCold = DragSimPhysics.simulate(
        supraConfig(altitudeM: 0, temperatureC: 10),
      );
      final highAltHot = DragSimPhysics.simulate(
        supraConfig(altitudeM: 2000, temperatureC: 35),
      );
      expect(
        (highAltHot['quarterMileTime'] as num).toDouble(),
        greaterThan((seaLevelCold['quarterMileTime'] as num).toDouble()),
      );
    });

    test('parseTireRadiusM computes exact outer radius for 205/45 R17', () {
      final r = DragSimPhysics.parseTireRadiusM('205/45 R17');
      // 17*25.4 + 2*(205*0.45) = 431.8 + 184.5 = 616.3 mm -> radius 0.30815 m
      expect(r, closeTo(0.30815, 0.001));
    });

    testWidgets('DragResultCard renders simulation metrics cleanly', (tester) async {
      final res = DragSimPhysics.simulate(supraConfig());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DragResultCard(vehicleName: 'Toyota Supra A80', result: res),
          ),
        ),
      );
      expect(find.text('Toyota Supra A80'), findsOneWidget);
      expect(find.text('1/4 mi'), findsOneWidget);
    });
  });
}
