import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/plant_models.dart';
import 'plant_repository.dart';

class PlantProvider extends ChangeNotifier {
  List<Plant> _plants = [];
  IoTSensorData? _sensor1;
  IoTSensorData? _sensor2;
  bool _isIoTConnected = false;
  bool _isLoading = true;
  String? _error;

  PlantRepository? _repo;
  String? _householdId;

  /// Ortak eve bağlıysa evin kimliği (bitkiler evle paylaşılır).
  String? get householdId => _householdId;

  /// Ev kurulunca/katılınca/ayrılınca bitki kaynağını yeniden bağlar.
  Future<void> reloadSource() => _onAuthChanged(FirebaseAuth.instance.currentUser);

  /// Bakım kaydını kimin yaptığı (ortak evde gösterilir).
  String? get _by {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    final n = (u.displayName ?? '').trim();
    return n.isNotEmpty ? n.split(' ').first : (u.email ?? '').split('@').first;
  }
  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<Plant>>? _plantsSub;

  List<Plant> get plants => _plants;
  IoTSensorData? get sensor1 => _sensor1;
  IoTSensorData? get sensor2 => _sensor2;
  bool get isIoTConnected => _isIoTConnected;
  bool get isLoading => _isLoading;
  String? get error => _error;

  PlantProvider() {
    _initMockIoT();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  // Oturum değişince ilgili kullanıcının bitkilerini dinlemeye başla.
  Future<void> _onAuthChanged(User? user) async {
    await _plantsSub?.cancel();
    _plantsSub = null;
    _repo = null;
    _plants = [];
    _error = null;

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    String? householdId;
    try {
      householdId = (await FirebaseFirestore.instance.collection('users').doc(user.uid).get()).data()?['householdId'] as String?;
    } catch (e) {
      debugPrint('Ev bilgisi okunamadı: $e');
    }
    _householdId = householdId;
    _repo = PlantRepository(user.uid, householdId: householdId);
    try {
      await _repo!.migrateFromSharedPreferences();
    } catch (e) {
      debugPrint('Yerel veri aktarılamadı: $e');
    }

    _plantsSub = _repo!.watchPlants().listen(
      (plants) {
        _plants = plants;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _isLoading = false;
        _error = 'Bitkiler yüklenemedi: $e';
        notifyListeners();
      },
    );
  }

  void _initMockIoT() {
    // Mock IoT verileri (gerçek ESP32 bağlantısı için HTTP endpoint eklenecek)
    _sensor1 = IoTSensorData(
      sensorId: 1,
      moisture: 28.0,
      timestamp: DateTime.now(),
      threshold: 40.0,
    );
    _sensor2 = IoTSensorData(
      sensorId: 2,
      moisture: 55.0,
      timestamp: DateTime.now(),
      threshold: 40.0,
    );
    _isIoTConnected = true;
  }

  Plant? _find(String id) {
    final idx = _plants.indexWhere((p) => p.id == id);
    return idx == -1 ? null : _plants[idx];
  }

  // Firestore yazmaları çevrimdışıyken de hemen yerel önbelleğe düşer;
  // dinleyici listeyi güncellediği için burada ayrıca notifyListeners gerekmez.
  Future<void> addPlant(Plant plant) async => _repo?.save(plant);

  Future<void> updatePlant(Plant plant) async => _repo?.save(plant);

  Future<void> deletePlant(String id) async => _repo?.delete(id);

  /// Sulama kaydı. [seconds]: pompa süresi (ESP32 ile sulandıysa); su miktarı
  /// pompa debisinden tahmin edilir ([pumpMlPerSecond]).
  /// [at]: geçmiş bir güne sonradan işaretleme (takvimde "Aslında suladım").
  Future<void> waterPlant(String id, {int? seconds, String source = 'hand', DateTime? at}) async {
    final plant = _find(id);
    if (plant == null) return;
    final when = at ?? DateTime.now();
    plant.careLog.add(CareEvent(type: 'water', date: when, seconds: seconds, ml: seconds == null ? null : (seconds * pumpMlPerSecond).round(), source: source, by: source == 'auto' ? null : _by));
    if (plant.lastWatered == null || when.isAfter(plant.lastWatered!)) plant.lastWatered = when;
    if (at == null) plant.currentMoisture = 75.0;
    await _repo?.save(plant);
  }

  Future<void> fertilizePlant(String id, String fertilizerType, {DateTime? at}) async {
    final plant = _find(id);
    if (plant == null) return;
    final when = at ?? DateTime.now();
    if (plant.lastFertilized == null || when.isAfter(plant.lastFertilized!)) plant.lastFertilized = when;
    plant.fertilizerType = fertilizerType;
    plant.careLog.add(CareEvent(type: 'fertilize', date: when, note: fertilizerType, by: _by));
    await _repo?.save(plant);
  }

  void updateSensorData(int sensorId, double moisture) {
    if (sensorId == 1) {
      _sensor1 = IoTSensorData(
        sensorId: 1,
        moisture: moisture,
        timestamp: DateTime.now(),
        threshold: _sensor1?.threshold ?? 40.0,
      );
    } else {
      _sensor2 = IoTSensorData(
        sensorId: 2,
        moisture: moisture,
        timestamp: DateTime.now(),
        threshold: _sensor2?.threshold ?? 40.0,
      );
    }

    // IoT bağlı bitkiler için nem güncelle; geçmişe saatte bir örnek yazılır
    // (7 günlük grafik ve akıllı uyarılar bu geçmişten hesaplanır).
    final now = DateTime.now();
    for (final plant in _plants) {
      if (plant.iotEnabled && plant.sensorIndex == sensorId - 1) {
        plant.currentMoisture = moisture;
        final last = plant.moistureHistory.isEmpty ? null : plant.moistureHistory.last.time;
        if (last == null || now.difference(last) >= const Duration(minutes: 60)) {
          plant.moistureHistory.add(MoistureReading(time: now, moisture: moisture));
          if (plant.moistureHistory.length > 168) plant.moistureHistory.removeAt(0);
          _repo?.save(plant);
        }
      }
    }
    notifyListeners();
  }

  /// Bakım kaydı ekler (saksı değiştirme, budama, not).
  Future<void> addCare(String id, CareEvent e) async {
    final plant = _find(id);
    if (plant == null) return;
    plant.careLog.add(e.by == null ? CareEvent(type: e.type, date: e.date, note: e.note, seconds: e.seconds, ml: e.ml, source: e.source, photo: e.photo, by: _by) : e);
    await _repo?.save(plant);
  }

  /// Takvime kullanıcı görevi ekler.
  Future<void> gorevEkle(String id, OzelGorev g) async {
    final plant = _find(id);
    if (plant == null) return;
    plant.ozelGorevler.add(g);
    await _repo?.save(plant);
  }

  /// Kullanıcı görevini (bütün tekrarlarıyla) siler; yapılmış kayıtları günlükte kalır.
  Future<void> gorevSil(String id, String gorevId) async {
    final plant = _find(id);
    if (plant == null) return;
    plant.ozelGorevler.removeWhere((g) => g.id == gorevId);
    await _repo?.save(plant);
  }

  /// Kullanıcı görevinin [gun] tekrarını yapıldı olarak işaretler. [at]: yapıldığı an (geçmiş güne
  /// "Aslında yaptım" denince o günün öğlesi). Sulama ve gübre görevleri son sulama/gübre tarihini de günceller.
  Future<void> gorevYap(String id, OzelGorev g, DateTime gun, {DateTime? at}) async {
    final plant = _find(id);
    if (plant == null) return;
    final when = at ?? DateTime.now();
    plant.careLog.add(CareEvent(type: g.kayitTuru, date: when, note: g.tur == 'other' ? g.metin : null, by: _by, gorevId: g.id, gorevGunu: gun));
    if (g.tur == 'water' && (plant.lastWatered == null || when.isAfter(plant.lastWatered!))) plant.lastWatered = when;
    if (g.tur == 'fertilize' && (plant.lastFertilized == null || when.isAfter(plant.lastFertilized!))) plant.lastFertilized = when;
    await _repo?.save(plant);
  }

  /// Bakım kaydını siler (ör. günlük fotoğrafı).
  Future<void> removeCare(String id, CareEvent e) async {
    final plant = _find(id);
    if (plant == null) return;
    plant.careLog.remove(e);
    await _repo?.save(plant);
  }

  /// Pompanın saniyedeki debisi (ml/sn). Mini 5V dalgıç pompa ≈ 25 ml/sn; profilden değiştirilebilir.
  static double pumpMlPerSecond = 25;

  /// Hastalık analizini bitkiye kaydeder. [startTreatment] ise (hastalık bulunduysa)
  /// 7 günlük tedavi takibi başlar; süren takip varsa kayıt onun kontrolü olur.
  Future<void> addDiseaseRecord(String plantId, DiseaseRecord record, {bool startTreatment = false}) async {
    final plant = _find(plantId);
    if (plant == null) return;
    plant.diseaseHistory.add(record);
    if (startTreatment && !(plant.treatment?.active ?? false)) {
      plant.treatment = TreatmentTrack(
        diseaseName: record.diseaseName,
        rawClass: record.rawClass,
        start: record.date,
        startRecordId: record.id,
      );
    }
    await _repo?.save(plant);
  }

  /// Tedavi takibini bitirir. [outcome]: healed | improved | unchanged | worse | stopped
  Future<void> endTreatment(String plantId, String outcome) async {
    final plant = _find(plantId);
    final t = plant?.treatment;
    if (plant == null || t == null) return;
    t.active = false;
    t.endedAt = DateTime.now();
    t.outcome = outcome;
    await _repo?.save(plant);
  }

  /// Süren tedavi takibi olan bitkiler.
  List<Plant> get plantsInTreatment => _plants.where((p) => p.treatment?.active ?? false).toList();

  List<Plant> get plantsNeedingWater {
    return _plants.where((p) {
      if (p.lastWatered == null) return true;
      final daysSince = DateTime.now().difference(p.lastWatered!).inDays;
      return daysSince >= (p.wateringPlan?.intervalDays ?? 3);
    }).toList();
  }

  @override
  void dispose() {
    _plantsSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
