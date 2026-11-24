import 'package:home_widget/home_widget.dart';

/// Android ana ekran widget'ını günceller (PlantWidgetProvider): Leafy, bugünkü durum ve haftanın takvim yüzleri.
/// Aynı içerik tekrar yazılmaz.
class WidgetService {
  static String? _last;

  /// [hafta]: "Pzt|12|gulen|0;…" (gün kısaltması, gün, takvim yüzü, bugün mü); [bekleyen] su bekleyen var mı.
  static Future<void> update({required String title, required String line1, required String line2, String hafta = '', bool bekleyen = false}) async {
    final key = '$title|$line1|$line2|$hafta|$bekleyen';
    if (key == _last) return;
    _last = key;
    try {
      await HomeWidget.saveWidgetData<String>('baslik', title);
      await HomeWidget.saveWidgetData<String>('satir1', line1);
      await HomeWidget.saveWidgetData<String>('satir2', line2);
      await HomeWidget.saveWidgetData<String>('hafta', hafta);
      await HomeWidget.saveWidgetData<String>('bekleyen', bekleyen ? '1' : '0');
      await HomeWidget.updateWidget(androidName: 'PlantWidgetProvider');
    } catch (_) {
      _last = null;
    }
  }
}
