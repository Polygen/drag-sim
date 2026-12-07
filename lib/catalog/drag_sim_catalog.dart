import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/drag_sim_models.dart';

/// Loads bundled vehicle, engine, transmission, tire compound, and modification
/// JSON catalogs for the `drag_sim` physics engine.
class DragSimCatalog {
  List<DragSimVehicle>? _vehicles;
  List<DragSimEngine>? _engines;
  List<DragSimTransmission>? _transmissions;
  List<DragSimTireCompound>? _tires;
  List<DragSimModification>? _modifications;

  Future<List<DragSimVehicle>> getVehicles() async {
    if (_vehicles != null) return _vehicles!;
    final raw = await rootBundle.loadString('assets/data/vehicles.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _vehicles = list
        .map((e) => DragSimVehicle.fromJson(e as Map<String, dynamic>))
        .toList();
    return _vehicles!;
  }

  Future<List<DragSimEngine>> getEngines() async {
    if (_engines != null) return _engines!;
    final raw = await rootBundle.loadString('assets/data/engines.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _engines = list
        .map((e) => DragSimEngine.fromJson(e as Map<String, dynamic>))
        .toList();
    return _engines!;
  }

  Future<List<DragSimTransmission>> getTransmissions() async {
    if (_transmissions != null) return _transmissions!;
    final raw = await rootBundle.loadString('assets/data/transmissions.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _transmissions = list
        .map((e) => DragSimTransmission.fromJson(e as Map<String, dynamic>))
        .toList();
    return _transmissions!;
  }

  Future<List<DragSimTireCompound>> getTireCompounds() async {
    if (_tires != null) return _tires!;
    final raw = await rootBundle.loadString('assets/data/tire_compounds.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _tires = list
        .map((e) => DragSimTireCompound.fromJson(e as Map<String, dynamic>))
        .toList();
    return _tires!;
  }

  Future<List<DragSimModification>> getModifications() async {
    if (_modifications != null) return _modifications!;
    final raw = await rootBundle.loadString('assets/data/modifications.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _modifications = list
        .map((e) => DragSimModification.fromJson(e as Map<String, dynamic>))
        .toList();
    return _modifications!;
  }
}
