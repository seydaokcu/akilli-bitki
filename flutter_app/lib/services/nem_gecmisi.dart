import 'package:shared_preferences/shared_preferences.dart';

/// Toprak nemi geçmişi: kart geçmiş tutmadığı için uygulama, açık olduğu sürece
/// gelen ölçümlerden 10 dakikada bir örnek alır ve son 24 saati telefonda saklar.
/// "Son 24 saatlik nem değişimi" grafiği bu veriyi çizer.
class NemOrnek {
  const NemOrnek(this.zaman, this.bitki1, this.bitki2);
  final DateTime zaman;
  final double? bitki1, bitki2;
}

class NemGecmisi {
  NemGecmisi._();

  static const _anahtar = 'nem_gecmisi_v1';
  static const aralik = Duration(minutes: 10);
  static const sure = Duration(hours: 24);

  static List<NemOrnek>? _bellek;

  static Future<List<NemOrnek>> oku() async {
    if (_bellek != null) return _temizle(_bellek!);
    final p = await SharedPreferences.getInstance();
    final ham = p.getStringList(_anahtar) ?? const [];
    _bellek = [
      for (final s in ham)
        if (_coz(s) case final o?) o,
    ];
    return _temizle(_bellek!);
  }

  /// Son örnekten bu yana [aralik] geçtiyse yeni ölçümü kaydeder.
  /// Kaydettiyse true döner (grafik yenilensin diye).
  static Future<bool> ekle(double? bitki1, double? bitki2) async {
    if (bitki1 == null && bitki2 == null) return false;
    final liste = await oku();
    final simdi = DateTime.now();
    if (liste.isNotEmpty && simdi.difference(liste.last.zaman) < aralik) return false;
    liste.add(NemOrnek(simdi, bitki1, bitki2));
    _bellek = _temizle(liste);
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_anahtar, [for (final o in _bellek!) _yaz(o)]);
    return true;
  }

  static List<NemOrnek> _temizle(List<NemOrnek> l) {
    final sinir = DateTime.now().subtract(sure);
    l.removeWhere((o) => o.zaman.isBefore(sinir));
    return l;
  }

  static String _yaz(NemOrnek o) => '${o.zaman.millisecondsSinceEpoch},${o.bitki1?.toStringAsFixed(1) ?? ''},${o.bitki2?.toStringAsFixed(1) ?? ''}';

  static NemOrnek? _coz(String s) {
    final p = s.split(',');
    if (p.length != 3) return null;
    final ms = int.tryParse(p[0]);
    if (ms == null) return null;
    return NemOrnek(DateTime.fromMillisecondsSinceEpoch(ms), double.tryParse(p[1]), double.tryParse(p[2]));
  }
}
