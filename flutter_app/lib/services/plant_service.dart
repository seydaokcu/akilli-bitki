import 'dart:convert';


import '../database/plant_database.dart';
import '../models/plant_models.dart';
import 'api_config.dart';
import 'yukleme.dart';

class PlantService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<PlantRecognitionResult> recognizePlant(String imagePath) async {
    final response = await Yukleme.fotografGonder('/predict', imagePath);

    if (response.statusCode != 200) {
      throw Exception(response.body);
    }

    final json = jsonDecode(response.body);

    final latinName = json["class"];

    return PlantDatabase.getPlant(latinName);
  }

  /// Tanıma + güven yüzdesi + diğer olasılıklar.
  static Future<RecognitionOutcome> recognize(String imagePath) async {
    final response = await Yukleme.fotografGonder('/predict', imagePath);
    if (response.statusCode != 200) {
      throw Exception('Sunucu hatası: ${response.statusCode}');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final top5 = (json['top5'] as List<dynamic>? ?? []);
    final adaylar = [for (final t in top5) (PlantDatabase.getPlant(t['class'] as String), (t['confidence'] as num).toDouble())];
    return RecognitionOutcome(
      adaylar: adaylar,
      plant: PlantDatabase.getPlant(json['class'] as String),
      confidence: (json['confidence'] as num).toDouble(),
      alternatives: [
        for (final t in top5.skip(1))
          () {
            final p = PlantDatabase.getPlant(t['class'] as String);
            return (p.plantName, p.latinName, (t['confidence'] as num).toDouble());
          }(),
      ],
    );
  }
}
