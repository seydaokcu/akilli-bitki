import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_models.dart';

/// Kullanıcının bitkilerini Firestore'da tutar: kişisel `users/{uid}/plants`
/// ya da ortak evdeyse `households/{householdId}/plants`.
class PlantRepository {
  PlantRepository(this.uid, {this.householdId});

  final String uid;
  final String? householdId;

  CollectionReference<Map<String, dynamic>> get _plants => householdId != null
      ? FirebaseFirestore.instance.collection('households').doc(householdId).collection('plants')
      : FirebaseFirestore.instance.collection('users').doc(uid).collection('plants');

  Stream<List<Plant>> watchPlants() => _plants
      .orderBy('addedDate')
      .snapshots()
      .map((s) => s.docs.map((d) => Plant.fromJson(d.data())).toList());

  Future<void> save(Plant plant) => _plants.doc(plant.id).set(plant.toJson());

  Future<void> delete(String id) => _plants.doc(id).delete();

  /// Eski sürümde SharedPreferences'ta tutulan bitkileri bir kez Firestore'a
  /// taşır. Aktarım başarılı olursa yerel kopya silinir.
  Future<int> migrateFromSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList('plants');
    if (stored == null || stored.isEmpty) return 0;

    final batch = FirebaseFirestore.instance.batch();
    for (final json in stored) {
      final plant = Plant.fromJson(jsonDecode(json) as Map<String, dynamic>);
      batch.set(_plants.doc(plant.id), plant.toJson(), SetOptions(merge: true));
    }
    await batch.commit();
    await prefs.remove('plants');
    return stored.length;
  }
}
