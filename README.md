# Polygen `drag_sim` — Audited RK4 Drag & Acceleration Physics Engine (Flutter / Dart)

A standalone, reusable Flutter & Dart longitudinal vehicle dynamics package audited against the original `Polygen/drag-sim` web simulator, upgraded with 4th-order Runge-Kutta (RK4) integration, exact SI power-torque consistency, Newton-consistent weight transfer, and a bundled 52-vehicle / 49-engine / 16-transmission / 4-tire-compound engineering catalog.

## Directory Structure

```text
lib/
  drag_sim.dart                 # Public package barrel export
  physics/
    simulation_engine.dart      # Audited RK4 longitudinal drag physics engine
  models/
    drag_sim_models.dart        # Vehicle, Engine, Transmission, Tire, Modification models
  catalog/
    drag_sim_catalog.dart       # Async JSON catalog loader
  ui/
    drag_result_card.dart       # Reusable Flutter result summary widget
assets/data/
  vehicles.json                 # 52 vehicles
  engines.json                  # 49 engines with RPM torque curves
  transmissions.json            # 16 transmissions (Manual, DCT, Torque Converter, CVT, Robotized)
  tire_compounds.json           # 4 compounds (OEM, UHP, Semi-Slick, Drag Slick)
  modifications.json            # 11 tuning modifications
test/
  drag_sim_physics_test.dart    # Physics invariants & widget verification tests
```

## Physics Model & Equations

1. **Power–Torque SI Consistency**:
   $$P_{\text{kW}} = \frac{T_{\text{Nm}} \cdot \text{RPM}}{9549.2966}, \quad P_{\text{HP}} = \frac{T_{\text{Nm}} \cdot \text{RPM}}{7127.0}$$
2. **Wheel Force & Drivetrain Efficiency**:
   $$F_{\text{wheel}} = \frac{T_{\text{engine}} \cdot r_g \cdot r_f \cdot \eta}{R_{\text{tire}}}$$
3. **Newton-Consistent Dynamic Weight Transfer**:
   $$\Delta W = \frac{m \cdot a \cdot h_{\text{CoG}}}{L}$$
   - **AWD**: $N_{\text{driven}} = m g + F_{\text{down}}$
   - **RWD**: $N_{\text{driven}} = \text{clamp}(W_{\text{rear}} + \Delta W + 0.5 F_{\text{down}}, 0, m g + F_{\text{down}})$
   - **FWD**: $N_{\text{driven}} = \text{clamp}(W_{\text{front}} - \Delta W + 0.5 F_{\text{down}}, 0, m g + F_{\text{down}})$
4. **Aerodynamic Drag, Rolling Resistance & ISA Air Density**:
   $$F_d = \frac{1}{2}\rho(h, T) C_d A v^2, \quad F_r = C_{rr} m g$$
5. **Rotational Inertia & Gear-Shift Coasting**:
   $$m_{\text{eff}} = m \left(1.04 + 0.0015 (r_g r_f)^2\right)$$
   During gear shifts, engine drive torque drops to zero and the vehicle decelerates realistically under $-(F_d + F_r)/m_{\text{shift}}$.
6. **4th-Order Runge-Kutta (RK4) Integration**:
   Integrates $(x, v)$ at $\Delta t = 0.002\text{ s}$ with linear sub-step crossing interpolation for `0–100 km/h`, `100–200 km/h`, `60 ft (18.288 m)`, `330 ft (100.584 m)`, `400 m`, and exact `1/4 mile (402.336 m)`.

## Usage

```dart
import 'package:drag_sim/drag_sim.dart';

final result = DragSimPhysics.simulate({
  'weightKg': 1490,
  'weightDistFrontPct': 53,
  'drivetrain': 'RWD',
  'wheelbaseM': 2.55,
  'dragCoefficient': 0.31,
  'frontalAreaM2': 1.98,
  'tireRadiusM': DragSimPhysics.parseTireRadiusM('255/40 R17'),
  'torqueCurve': DragSimPhysics.buildParametricTorqueCurve(
    peakHp: 320,
    peakTorqueNm: 440,
    redlineRpm: 7000,
    aspiration: 'Turbo',
  ),
  'redlineRpm': 7000,
  'gearRatios': [3.827, 2.360, 1.685, 1.312, 1.000, 0.793],
  'finalDriveRatio': 3.266,
  'shiftTimeMs': 180,
  'efficiencyPct': 90,
  'mu': 1.25,
  'raceMode': '400m',
});
```

## Testing

```bash
flutter pub get
flutter test
```
