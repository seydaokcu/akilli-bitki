import 'dart:typed_data';

import 'package:flutter/material.dart';
// Plant model
class Plant {
  final String id;
  String name;
  String? imagePath;
  String location; // ev, balkon, bahçe
  String? latinName;
  DateTime addedDate;
  DateTime? lastWatered;
  DateTime? lastFertilized;
  String? fertilizerType;
  List<DiseaseRecord> diseaseHistory;
  WateringPlan? wateringPlan;
  double? currentMoisture;
  List<MoistureReading> moistureHistory;
  String? targetMoisture;
  bool iotEnabled;
  int? sensorIndex; // 0 or 1 for IoT sensors
  TreatmentTrack? treatment; // süren ya da son tedavi takibi
  List<CareEvent> careLog; // bakım günlüğü: sulama, gübre, saksı, budama
  List<OzelGorev> ozelGorevler; // kullanıcının takvime eklediği görevler

  Plant({
    required this.id,
    required this.name,
    this.imagePath,
    required this.location,
    this.latinName,
    required this.addedDate,
    this.lastWatered,
    this.lastFertilized,
    this.fertilizerType,
    List<DiseaseRecord>? diseaseHistory,
    this.wateringPlan,
    this.currentMoisture,
    List<MoistureReading>? moistureHistory,
    this.targetMoisture,
    this.iotEnabled = false,
    this.sensorIndex,
    this.treatment,
    List<CareEvent>? careLog,
    List<OzelGorev>? ozelGorevler,
  })  : diseaseHistory = diseaseHistory ?? [],
        moistureHistory = moistureHistory ?? [],
        careLog = careLog ?? [],
        ozelGorevler = ozelGorevler ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imagePath': imagePath,
        'location': location,
        'latinName': latinName,
        'addedDate': addedDate.toIso8601String(),
        'lastWatered': lastWatered?.toIso8601String(),
        'lastFertilized': lastFertilized?.toIso8601String(),
        'fertilizerType': fertilizerType,
        'iotEnabled': iotEnabled,
        'sensorIndex': sensorIndex,
        'currentMoisture': currentMoisture,
        'targetMoisture': targetMoisture,
        if (wateringPlan != null) 'wateringPlan': wateringPlan!.toJson(),
        // Saatlik örneklenen son 7 günlük ölçüm (en fazla 168) belgede tutulur
        'moistureHistory': moistureHistory
            .skip(moistureHistory.length > 168 ? moistureHistory.length - 168 : 0)
            .map((r) => r.toJson())
            .toList(),
        // Son 20 hastalık analizi (tedavi takibi için)
        'diseaseHistory': diseaseHistory
            .skip(diseaseHistory.length > 20 ? diseaseHistory.length - 20 : 0)
            .map((r) => r.toJson())
            .toList(),
        if (treatment != null) 'treatment': treatment!.toJson(),
        // Son 200 bakım kaydı
        'careLog': careLog.skip(careLog.length > 200 ? careLog.length - 200 : 0).map((e) => e.toJson()).toList(),
        if (ozelGorevler.isNotEmpty) 'ozelGorevler': ozelGorevler.map((g) => g.toJson()).toList(),
      };

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
        id: json['id'],
        name: json['name'],
        imagePath: json['imagePath'],
        location: json['location'] ?? 'ev',
        latinName: json['latinName'],
        addedDate: DateTime.parse(json['addedDate']),
        lastWatered: json['lastWatered'] != null
            ? DateTime.parse(json['lastWatered'])
            : null,
        lastFertilized: json['lastFertilized'] != null
            ? DateTime.parse(json['lastFertilized'])
            : null,
        fertilizerType: json['fertilizerType'],
        iotEnabled: json['iotEnabled'] ?? false,
        sensorIndex: json['sensorIndex'],
        currentMoisture: json['currentMoisture']?.toDouble(),
        targetMoisture: json['targetMoisture'],
        wateringPlan: json['wateringPlan'] is Map ? WateringPlan.fromJson(Map<String, dynamic>.from(json['wateringPlan'])) : null,
        moistureHistory: (json['moistureHistory'] as List<dynamic>? ?? [])
            .map((e) => MoistureReading.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        diseaseHistory: (json['diseaseHistory'] as List<dynamic>? ?? [])
            .map((e) => DiseaseRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        treatment: json['treatment'] is Map ? TreatmentTrack.fromJson(Map<String, dynamic>.from(json['treatment'])) : null,
        careLog: (json['careLog'] as List<dynamic>? ?? []).map((e) => CareEvent.fromJson(Map<String, dynamic>.from(e))).toList(),
        ozelGorevler: (json['ozelGorevler'] as List<dynamic>? ?? []).map((e) => OzelGorev.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}

class DiseaseRecord {
  final String id;
  final DateTime date;
  final String diseaseName;
  final String description;
  final String treatment;
  final String? imagePath;

  /// Modelin güveni (0-100) ve ham sınıf adı (ör. Aloe_LeafSpot).
  final double? confidence;
  final String? rawClass;

  /// Tedavi takibindeki kontrol fotoğrafında ilk teşhis sınıfının olasılığı (0-100).
  final double? trackedScore;

  DiseaseRecord({
    required this.id,
    required this.date,
    required this.diseaseName,
    required this.description,
    required this.treatment,
    this.imagePath,
    this.confidence,
    this.rawClass,
    this.trackedScore,
  });

  bool get healthy => (rawClass ?? diseaseName).toLowerCase().contains('healthy') || diseaseName.contains('Sağlıklı');

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'diseaseName': diseaseName,
        'description': description,
        'treatment': treatment,
        if (imagePath != null) 'imagePath': imagePath,
        if (confidence != null) 'confidence': confidence,
        if (rawClass != null) 'rawClass': rawClass,
        if (trackedScore != null) 'trackedScore': trackedScore,
      };

  factory DiseaseRecord.fromJson(Map<String, dynamic> j) => DiseaseRecord(
        id: j['id']?.toString() ?? '',
        date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now(),
        diseaseName: j['diseaseName']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        treatment: j['treatment']?.toString() ?? '',
        imagePath: j['imagePath'] as String?,
        confidence: (j['confidence'] as num?)?.toDouble(),
        rawClass: j['rawClass'] as String?,
        trackedScore: (j['trackedScore'] as num?)?.toDouble(),
      );
}

/// Bakım günlüğü kaydı.
class CareEvent {
  /// water | fertilize | repot | prune | note
  final String type;
  final DateTime date;
  final String? note;

  /// Sulama: pompa süresi (sn) ve tahmini su (ml); otomatik/manuel/elle.
  final int? seconds;
  final int? ml;
  final String? source; // manual | auto | hand

  /// Günlük fotoğrafının yolu (type: photo).
  final String? photo;

  /// Kaydı yapan kişi (ortak evde "Erdem suladı").
  final String? by;

  /// Kullanıcı görevinden geldiyse görevin kimliği ve görevin düştüğü gün (geç yapılınca tarihten önce olur).
  final String? gorevId;
  final DateTime? gorevGunu;

  CareEvent({required this.type, required this.date, this.note, this.seconds, this.ml, this.source, this.photo, this.by, this.gorevId, this.gorevGunu});

  Map<String, dynamic> toJson() => {
        'type': type,
        'date': date.toIso8601String(),
        if (note != null) 'note': note,
        if (seconds != null) 'seconds': seconds,
        if (ml != null) 'ml': ml,
        if (source != null) 'source': source,
        if (photo != null) 'photo': photo,
        if (by != null) 'by': by,
        if (gorevId != null) 'gorevId': gorevId,
        if (gorevGunu != null) 'gorevGunu': gorevGunu!.toIso8601String(),
      };

  factory CareEvent.fromJson(Map<String, dynamic> j) => CareEvent(
        type: j['type']?.toString() ?? 'note',
        date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now(),
        note: j['note'] as String?,
        seconds: (j['seconds'] as num?)?.toInt(),
        ml: (j['ml'] as num?)?.toInt(),
        source: j['source'] as String?,
        photo: j['photo'] as String?,
        by: j['by'] as String?,
        gorevId: j['gorevId'] as String?,
        gorevGunu: DateTime.tryParse(j['gorevGunu']?.toString() ?? ''),
      );
}

/// Kullanıcının takvime eklediği görev ("Monstera'nın yapraklarını sil · her hafta").
class OzelGorev {
  OzelGorev({required this.id, required this.tur, required this.baslangic, this.metin = '', this.tekrar = 'bir'});

  final String id;

  /// water | fertilize | prune | repot | leaf | other
  final String tur;

  /// "Diğer" görevin metni.
  final String metin;

  /// İlk günü.
  final DateTime baslangic;

  /// bir | hafta | ay
  final String tekrar;

  /// Görev yapılınca bakım günlüğüne yazılacak tür (yaprak silme ve diğer, not olarak).
  String get kayitTuru => const {'water', 'fertilize', 'prune', 'repot'}.contains(tur) ? tur : 'note';

  Map<String, dynamic> toJson() => {'id': id, 'tur': tur, 'metin': metin, 'baslangic': baslangic.toIso8601String(), 'tekrar': tekrar};

  factory OzelGorev.fromJson(Map<String, dynamic> j) => OzelGorev(
        id: j['id']?.toString() ?? '',
        tur: j['tur']?.toString() ?? 'other',
        metin: j['metin']?.toString() ?? '',
        baslangic: DateTime.tryParse(j['baslangic']?.toString() ?? '') ?? DateTime.now(),
        tekrar: j['tekrar']?.toString() ?? 'bir',
      );
}

/// Bir hastalık teşhisinden sonra başlayan tedavi takibi (varsayılan 7 gün).
/// Kontrol fotoğrafları [Plant.diseaseHistory] içinde, [startRecordId]'den sonra gelen kayıtlardır.
class TreatmentTrack {
  final String diseaseName;
  final String? rawClass;
  final DateTime start;
  final int days;
  final String startRecordId;
  bool active;
  DateTime? endedAt;

  /// healed | improved | unchanged | worse | stopped
  String? outcome;

  TreatmentTrack({
    required this.diseaseName,
    required this.start,
    required this.startRecordId,
    this.rawClass,
    this.days = 7,
    this.active = true,
    this.endedAt,
    this.outcome,
  });

  int get dayIndex => DateTime.now().difference(start).inDays + 1;

  Map<String, dynamic> toJson() => {
        'diseaseName': diseaseName,
        if (rawClass != null) 'rawClass': rawClass,
        'start': start.toIso8601String(),
        'days': days,
        'startRecordId': startRecordId,
        'active': active,
        if (endedAt != null) 'endedAt': endedAt!.toIso8601String(),
        if (outcome != null) 'outcome': outcome,
      };

  factory TreatmentTrack.fromJson(Map<String, dynamic> j) => TreatmentTrack(
        diseaseName: j['diseaseName']?.toString() ?? '',
        rawClass: j['rawClass'] as String?,
        start: DateTime.tryParse(j['start']?.toString() ?? '') ?? DateTime.now(),
        days: (j['days'] as num?)?.toInt() ?? 7,
        startRecordId: j['startRecordId']?.toString() ?? '',
        active: j['active'] ?? true,
        endedAt: DateTime.tryParse(j['endedAt']?.toString() ?? ''),
        outcome: j['outcome'] as String?,
      );
}

class WateringPlan {
  final int intervalDays;
  final TimeOfDay preferredTime;
  bool notificationsEnabled;

  WateringPlan({
    required this.intervalDays,
    required this.preferredTime,
    this.notificationsEnabled = true,
  });

  Map<String, dynamic> toJson() => {
        'intervalDays': intervalDays,
        'hour': preferredTime.hour,
        'minute': preferredTime.minute,
        'notificationsEnabled': notificationsEnabled,
      };

  factory WateringPlan.fromJson(Map<String, dynamic> json) => WateringPlan(
        intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 3,
        preferredTime: TimeOfDay(hour: (json['hour'] as num?)?.toInt() ?? 9, minute: (json['minute'] as num?)?.toInt() ?? 0),
        notificationsEnabled: json['notificationsEnabled'] ?? true,
      );
}

class MoistureReading {
  final DateTime time;
  final double moisture;

  MoistureReading({required this.time, required this.moisture});

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'moisture': moisture,
      };

  factory MoistureReading.fromJson(Map<String, dynamic> json) => MoistureReading(
        time: DateTime.parse(json['time']),
        moisture: (json['moisture'] as num).toDouble(),
      );
}

// Disease Analysis Result
class DiseaseAnalysisResult {
  final String diseaseName;
  final String description;
  final String cause;
  final String treatment;
  final List<String> preventionTips;
  final double confidence;

  /// Model ayrıntıları (yüzde, 0-100). Sunucu göndermezse boş/null.
  final String rawClass;
  final double? resnetConfidence;
  final double? efficientnetConfidence;
  final List<(String, double)> top5;

  /// Grad-CAM++ ısı haritası (JPEG): modelin karar verirken baktığı bölgeler. Sunucu göndermezse null.
  final Uint8List? isiHaritasi;

  DiseaseAnalysisResult({
    required this.diseaseName,
    required this.description,
    required this.cause,
    required this.treatment,
    required this.preventionTips,
    required this.confidence,
    this.rawClass = '',
    this.resnetConfidence,
    this.efficientnetConfidence,
    this.top5 = const [],
    this.isiHaritasi,
  });
}

/// Bitki tanıma sonucu + model güveni ve diğer olasılıklar.
class RecognitionOutcome {
  RecognitionOutcome({required this.plant, required this.confidence, required this.alternatives, this.adaylar = const []});
  final PlantRecognitionResult plant;
  final double confidence; // 0-100
  final List<(String, String, double)> alternatives; // Türkçe ad, Latince ad, yüzde

  /// İlk 5 tahminin tamamı (ilki dahil), "Emin olamadım" ekranında seçim için.
  final List<(PlantRecognitionResult, double)> adaylar;

  /// Kullanıcı [i]. adayı seçti: o bitki sonuç olur, diğerleri olasılık olarak kalır.
  RecognitionOutcome secimle(int i) {
    final secilen = adaylar[i];
    return RecognitionOutcome(
      plant: secilen.$1,
      confidence: secilen.$2,
      alternatives: [for (var j = 0; j < adaylar.length; j++) if (j != i) (adaylar[j].$1.plantName, adaylar[j].$1.latinName, adaylar[j].$2)],
      adaylar: adaylar,
    );
  }
}

// Plant Recognition Result
class PlantRecognitionResult {
  final String plantName;
  final String latinName;
  final String growingConditions;
  final String sunRequirement;
  final String wateringFrequency;
  final String soilType;
  final String averageHeight;
  final String generalInfo;
  final List<String> otherFeatures;

  PlantRecognitionResult({
    required this.plantName,
    required this.latinName,
    required this.growingConditions,
    required this.sunRequirement,
    required this.wateringFrequency,
    required this.soilType,
    required this.averageHeight,
    required this.generalInfo,
    required this.otherFeatures,
  });
}

// IoT Sensor Data
class IoTSensorData {
  final int sensorId;
  final double moisture;
  final DateTime timestamp;
  final bool isWatering;
  final double threshold;

  IoTSensorData({
    required this.sensorId,
    required this.moisture,
    required this.timestamp,
    this.isWatering = false,
    this.threshold = 40.0,
  });

  bool get needsWatering => moisture < threshold;
}
