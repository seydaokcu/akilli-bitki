import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_models.dart';
import '../services/care_calendar.dart';
import '../services/plant_provider.dart';
import '../ui/leafy/takvim_view.dart';
import 'helpers.dart';
import 'treatment_page.dart';

/// Bu haftanın (Pzt…Paz) gün yüzleri; ana sayfadaki takvim şeridi için.
List<(DateTime, GunYuzu)> haftaYuzleri(List<Plant> plants, {DateTime? now}) {
  now ??= DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final pzt = today.subtract(Duration(days: today.weekday - 1));
  final aylar = <DateTime, Map<int, GunOzeti>>{};
  final bekleyen = calendarFor(plants, DateTime(today.year, today.month), now: now).where((e) => e.day == today && !e.done).length;
  return [
    for (var i = 0; i < 7; i++)
      () {
        final g = DateTime(pzt.year, pzt.month, pzt.day + i);
        if (g.isAfter(today)) return (g, GunYuzu.bos);
        final ay = aylar.putIfAbsent(DateTime(g.year, g.month), () => ayOzeti(plants, DateTime(g.year, g.month), now: now));
        return (g, takvimYuzu(ay[g.day], bugun: g == today, bekleyen: bekleyen));
      }(),
  ];
}

/// Yapılan bakım türlerinden yüz: birden çok tür elma, tek türse türün yüzü.
GunYuzu _tur(Set<String> k) {
  if (k.length >= 2) return GunYuzu.elma;
  return switch (k.first) {
    'water' => GunYuzu.mavi,
    'fertilize' => GunYuzu.papatya,
    'prune' || 'repot' => GunYuzu.bulut,
    'photo' => GunYuzu.gunes,
    'note' => GunYuzu.yaprak,
    _ => GunYuzu.elma,
  };
}

/// Bir günün yüzü: yapılmayan görev kızgın, geç yapılan uykulu, yapılan bakım türüne göre, iş yoksa sakin.
GunYuzu takvimYuzu(GunOzeti? o, {required bool bugun, required int bekleyen}) {
  if (o == null || !o.bitkiVar) return GunYuzu.bos;
  if (bugun) {
    if (bekleyen > 0) return o.yapilan.isEmpty ? GunYuzu.gulen : _tur(o.yapilan);
    if (o.yapilan.isNotEmpty) return GunYuzu.elma;
    return o.tedavi ? GunYuzu.pembe : GunYuzu.sakin;
  }
  if (o.geciken.isNotEmpty || o.ozelKacan.isNotEmpty) return GunYuzu.kizgin;
  if (o.gec) return GunYuzu.uykulu;
  if (o.yapilan.isNotEmpty) return _tur(o.yapilan);
  return o.tedavi ? GunYuzu.pembe : GunYuzu.sakin;
}

String _ilkAd(String ad) => ad.trim().split(' ').first;

/// Görevin adı: "Monstera'yı sula", "Pothos'un yapraklarını sil", "Kaktüs: Yapraklarını nemlendir".
String gorevAdi(String bitki, String tur, [String metin = '']) {
  final a = _ilkAd(bitki);
  return switch (tur) {
    'water' => '${accusative(a)} sula',
    'fertilize' => '${accusative(a)} gübrele',
    'prune' => '${accusative(a)} buda',
    'repot' => '${genitive(a)} saksısını değiştir',
    'leaf' => '${genitive(a)} yapraklarını sil',
    'check' => '$bitki tedavi kontrolü',
    _ => '$a: $metin',
  };
}

String _gunEtiketi(DateTime g) => '${g.day} ${DateFormat('MMMM', 'tr').format(g)}';

/// Bitki takvimi: her gün bakım durumuna göre bir yüzle gösterilir. Güne dokununca o günün görevleri açılır;
/// bugün tiklenir, geçmişte kaçırılan "Aslında yaptım" ile sonradan işaretlenir, gelecekte planlılar görünür.
/// Kullanıcı "+ Görev ekle" ile kendi görevini (bir kez, her hafta, her ay) ekler. Yapılmayan görev o günü
/// kızdırır ve ertesi güne taşınır; dünden kalan görev varsa Leafy de kızgındır.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.goTab, this.bugunuAc = false});

  /// Alt menüde sekme olarak açıldıysa sekme geçişi (geri düğmesi gizlenir, Leafy menüsü çizilir).
  final void Function(int tab)? goTab;

  /// Açılır açılmaz bugünün görev sayfasını göster (akşam bildirimine dokununca).
  final bool bugunuAc;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _sigdir = true;

  void _shift(int m) => setState(() => _month = DateTime(_month.year, _month.month + m));

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _sigdir = p.getBool('takvim_sigdir') ?? true);
    });
    if (widget.bugunuAc) WidgetsBinding.instance.addPostFrameCallback((_) => _gunAc(DateTime.now()));
  }

  Future<void> _gorunum(bool sigdir) async {
    setState(() => _sigdir = sigdir);
    (await SharedPreferences.getInstance()).setBool('takvim_sigdir', sigdir);
  }

  void _gunAc(DateTime gun) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: kTakvimSayfaRenk,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _GunSayfasi(gun: DateTime(gun.year, gun.month, gun.day)),
    );
  }

  void _menu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kTakvimSayfaRenk,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, yenile) => TakvimMenu(
          sigdir: _sigdir,
          onGorevEkle: () {
            Navigator.pop(ctx);
            gorevFormuAc(context, DateTime.now());
          },
          onYuzler: () {
            Navigator.pop(ctx);
            showModalBottomSheet(context: context, backgroundColor: kTakvimSayfaRenk, showDragHandle: true, isScrollControlled: true, builder: (_) => const TakvimAciklama());
          },
          onGorunum: (v) {
            _gorunum(v);
            yenile(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final plants = provider.plants;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final buAy = _month.year == now.year && _month.month == now.month;
    final gecmisAy = _month.isBefore(DateTime(now.year, now.month));
    final entries = calendarFor(plants, _month);
    final ozet = ayOzeti(plants, _month);
    final bugunkuler = buAy ? entries.where((e) => e.day == today && !e.done).toList() : const <CalEntry>[];

    final yuzler = <int, GunYuzu>{
      for (final MapEntry(key: d, value: o) in ozet.entries) d: takvimYuzu(o, bugun: buAy && d == now.day, bekleyen: bugunkuler.length),
    };
    final noktalar = {for (final e in entries) if (e.kind == 'gorev' && !e.done) e.day.day};

    final bakimGun = ozet.values.where((o) => o.yapilan.isNotEmpty).length;
    // Dünden taşınıp hâlâ yapılmamış görev varsa Leafy kızgın.
    final dun = today.subtract(const Duration(days: 1));
    final tasinanSu = buAy ? [for (final p in plants) if (sulamaGecikti(p, today) && sulamaGecikti(p, dun)) p] : const <Plant>[];
    final tasinanGorev = bugunkuler.where((e) => e.kind == 'gorev' && e.gorevGunu!.isBefore(today)).toList();
    final String balon;
    if (buAy) {
      if (plants.isEmpty) {
        balon = 'Henüz bitkin yok.\nİlk bitkini ekleyelim mi?';
      } else if (tasinanSu.isNotEmpty) {
        // Gecikme haftalık rapordaki gibi hesaplanır (son sulama + plan aralığı), iki ekran aynı sayıyı söylesin.
        final p = tasinanSu.first;
        final aralik = p.wateringPlan?.intervalDays ?? 3;
        final gecikme = p.lastWatered == null ? aralik : now.difference(p.lastWatered!).inDays - aralik;
        balon = gecikme > 1
            ? '${_ilkAd(p.name)} sulaması $gecikme gün gecikti!\nHemen sulayalım mı?'
            : '${accusative(_ilkAd(p.name))} dün sulamadın!\nHemen sulayalım mı?';
      } else if (tasinanGorev.isNotEmpty) {
        final e = tasinanGorev.first;
        balon = '${gorevAdi(e.plant, e.gorev!.tur, e.gorev!.metin)}\nunuttun! Hemen yapalım mı?';
      } else if (bugunkuler.isNotEmpty) {
        balon = bakimGun > 0 ? 'Bugün ${bugunkuler.length} görevin var.\nBu ay $bakimGun gün bakım yaptın!' : 'Bugün ${bugunkuler.length} görevin var.\nHadi birlikte yapalım!';
      } else if (bakimGun > 0) {
        balon = 'Harika gidiyorsun!\nBu ay $bakimGun gün bakım yaptın!';
      } else {
        balon = 'Bitkilerin keyifli.\nBugün yapılacak iş yok!';
      }
    } else if (gecmisAy) {
      final kacan = ozet.values.where((o) => o.geciken.isNotEmpty || o.ozelKacan.isNotEmpty).length;
      if (bakimGun == 0) {
        balon = 'Bu ay bakım kaydı yok.\nBu ay birlikte yapalım!';
      } else if (kacan == 0) {
        balon = 'Harika bir aydı!\n$bakimGun gün bakım yaptın!';
      } else {
        balon = 'Bu ay $bakimGun gün bakım yaptın.\n$kacan gün görev kaçtı.';
      }
    } else {
      balon = 'Bu ay ${entries.length} bakım planlı.\nZamanı gelince hatırlatırım!';
    }

    return TakvimView(
      ayEtiketi: DateFormat('yyyy.MM').format(_month),
      ilkGun: DateTime(_month.year, _month.month, 1).weekday,
      gunSayisi: DateTime(_month.year, _month.month + 1, 0).day,
      yuzler: yuzler,
      bugun: buAy ? now.day : 0,
      gecmisAy: gecmisAy,
      balon: balon,
      leafyKizgin: tasinanSu.isNotEmpty || tasinanGorev.isNotEmpty,
      sigdir: _sigdir,
      noktalar: noktalar,
      onNav: widget.goTab,
      onBack: widget.goTab == null ? () => Navigator.pop(context) : null,
      onMenu: _menu,
      onPrev: () => _shift(-1),
      onNext: () => _shift(1),
      onGun: (d) => _gunAc(DateTime(_month.year, _month.month, d)),
    );
  }
}

/// Görev ekleme formunu [gun] için alt sayfada açar.
void gorevFormuAc(BuildContext context, DateTime gun) {
  final provider = context.read<PlantProvider>();
  final plants = provider.plants;
  if (plants.isEmpty) {
    toast(context, 'Görev eklemek için önce bir bitki ekle');
    return;
  }
  final g = DateTime(gun.year, gun.month, gun.day);
  final now = DateTime.now();
  final bugun = g == DateTime(now.year, now.month, now.day);
  showModalBottomSheet(
    context: context,
    backgroundColor: kTakvimSayfaRenk,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => TakvimGorevFormu(
      gunEtiketi: bugun ? 'Bugün · ${_gunEtiketi(g)}' : capitalize(DateFormat('d MMMM EEEE', 'tr').format(g)),
      bitkiler: [for (final p in plants) (p.id, p.name)],
      adlandir: (id, tur, metin) => gorevAdi(plants.firstWhere((p) => p.id == id).name, tur, metin),
      onEkle: (id, tur, metin, tekrar) {
        final o = OzelGorev(id: DateTime.now().microsecondsSinceEpoch.toString(), tur: tur, metin: metin, baslangic: g, tekrar: tekrar);
        provider.gorevEkle(id, o);
        Navigator.pop(ctx);
        final ad = gorevAdi(plants.firstWhere((p) => p.id == id).name, tur, metin);
        toast(context, 'Eklendi: $ad${const {'hafta': ' · her hafta', 'ay': ' · her ay'}[tekrar] ?? ''}');
      },
    ),
  );
}

/// Bir günün görev listesi; sağlayıcıyı izler, tiklenince yüz ve liste hemen güncellenir.
class _GunSayfasi extends StatelessWidget {
  const _GunSayfasi({required this.gun});
  final DateTime gun;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final plants = provider.plants;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final ay = DateTime(gun.year, gun.month);
    final entries = calendarFor(plants, ay).where((e) => e.day == gun).toList();
    final o = ayOzeti(plants, ay)[gun.day];
    final bugun = gun == today, gecmis = gun.isBefore(today);
    final bekleyen = bugun ? entries.where((e) => !e.done).length : 0;
    final dun = gun.subtract(const Duration(days: 1));
    final oglen = gun.add(const Duration(hours: 12));
    Plant? bitki(String ad) => plants.where((p) => p.name == ad).firstOrNull;

    String alt(CalEntry e) {
      if (!bugun) return e.gorev != null ? 'Senin görevin${_tekrarAd(e.gorev!)}' : 'Planlı';
      if (e.gorev != null) {
        return e.gorevGunu!.isBefore(today) ? '${_gunEtiketi(e.gorevGunu!)} gününden taşındı' : 'Senin görevin${_tekrarAd(e.gorev!)}';
      }
      final p = bitki(e.plant);
      return e.kind == 'water' && p != null && sulamaGecikti(p, dun) ? 'Dünden taşındı' : 'Bugün';
    }

    void tikle(CalEntry e) {
      final p = bitki(e.plant);
      if (p == null) return;
      if (e.gorev != null) {
        provider.gorevYap(p.id, e.gorev!, e.gorevGunu!);
        return;
      }
      switch (e.kind) {
        case 'water':
          provider.waterPlant(p.id);
        case 'fertilize':
          provider.fertilizePlant(p.id, p.fertilizerType ?? 'Sıvı gübre');
        default:
          Navigator.push(context, MaterialPageRoute(builder: (_) => TreatmentPage(plantId: p.id)));
      }
    }

    final isler = <TakvimIs>[
      for (final e in entries.where((e) => e.done))
        TakvimIs(baslik: '${e.plant} · ${e.label}', alt: 'Yapıldı', durum: IsDurumu.yapildi, tur: e.kind),
      if (gecmis) ...[
        for (final p in o?.geciken ?? const <Plant>[])
          TakvimIs(
            baslik: gorevAdi(p.name, 'water'),
            alt: 'Yapılmadı · ertesi güne taşındı',
            durum: IsDurumu.kacirildi,
            onTik: () => provider.waterPlant(p.id, at: oglen),
          ),
        for (final (p, g) in o?.ozelKacan ?? const <(Plant, OzelGorev)>[])
          if (gorevKaydi(p, g, gun) case final k?)
            TakvimIs(baslik: gorevAdi(p.name, g.tur, g.metin), alt: '${_gunEtiketi(k.date)} günü geç yapıldı', durum: IsDurumu.yapildi, tur: g.tur)
          else
            TakvimIs(
              baslik: gorevAdi(p.name, g.tur, g.metin),
              alt: 'Yapılmadı · ertesi güne taşındı',
              durum: IsDurumu.kacirildi,
              tur: g.tur,
              onTik: () => provider.gorevYap(p.id, g, gun, at: oglen),
            ),
      ] else
        for (final e in entries.where((e) => !e.done))
          TakvimIs(
            baslik: e.gorev != null ? gorevAdi(e.plant, e.gorev!.tur, e.gorev!.metin) : gorevAdi(e.plant, e.kind),
            alt: alt(e),
            durum: bugun ? IsDurumu.bekliyor : IsDurumu.planli,
            tur: e.gorev?.tur ?? e.kind,
            onTik: () => tikle(e),
            onSil: !bugun && e.gorev != null ? () => _sil(context, provider, bitki(e.plant), e.gorev!) : null,
          ),
    ];

    final kacti = gecmis && (o != null && (o.geciken.isNotEmpty || o.ozelKacan.any((x) => gorevKaydi(x.$1, x.$2, gun) == null)));
    return TakvimGunSayfasi(
      baslik: bugun ? 'Bugün · ${_gunEtiketi(gun)}' : capitalize(DateFormat('d MMMM EEEE', 'tr').format(gun)),
      yuz: gun.isAfter(today) ? GunYuzu.bos : takvimYuzu(o, bugun: bugun, bekleyen: bekleyen),
      isler: isler,
      onEkle: gecmis ? null : () => gorevFormuAc(context, gun),
      ipucu: bugun && bekleyen > 0
          ? 'Yapılmayan görevler ertesi güne taşınır, akşam saat 20.00 olunca hatırlatırım.'
          : (kacti ? 'Yaptıysan işaretle, o gün artık kızgın olmaz.' : null),
    );
  }

  static String _tekrarAd(OzelGorev g) => const {'hafta': ' · her hafta', 'ay': ' · her ay'}[g.tekrar] ?? '';

  static Future<void> _sil(BuildContext context, PlantProvider provider, Plant? p, OzelGorev g) async {
    if (p == null) return;
    final tekrarli = g.tekrar != 'bir';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Görev silinsin mi?'),
        content: Text(tekrarli ? '"${gorevAdi(p.name, g.tur, g.metin)}" bütün tekrarlarıyla silinecek. Yapılmış kayıtlar günlükte kalır.' : '"${gorevAdi(p.name, g.tur, g.metin)}" silinecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok == true) await provider.gorevSil(p.id, g.id);
  }
}
