import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/api_config.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/household_service.dart';
import '../services/plant_provider.dart';
import '../services/weather_service.dart';
import '../ui/leafy/diger_view.dart';
import '../ui/ak/profile_screen.dart';
import 'analysis_pages.dart' show editServerUrl, AnalysisHistory;
import 'calendar_page.dart';
import 'chat_page.dart';
import 'helpers.dart';
import 'plants_pages.dart';
import 'report_page.dart';

/// 5. sekme · Profil ve ayarlar.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, required this.goTab});
  final GoTab goTab;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _notifications = true;
  String? _city;
  Household? _home;

  Future<void> _loadHome() async {
    try {
      final h = await HouseholdService.current();
      if (mounted) setState(() => _home = h);
    } catch (_) {}
  }

  Future<String?> _ask(String title, String label, {String hint = '', TextCapitalization caps = TextCapitalization.sentences}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, textCapitalization: caps, decoration: InputDecoration(labelText: label, hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Tamam')),
        ],
      ),
    );
  }

  /// Aile paylaşımı: ev kur, davet koduyla katıl ya da evden ayrıl.
  Future<void> _household() async {
    final provider = context.read<PlantProvider>();
    final home = _home;
    if (home == null) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Wrap(children: [
            const ListTile(title: Text('Aile paylaşımı', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)), subtitle: Text('Bitkileri ev arkadaşın ya da ailenle birlikte yönet; kimin suladığı görünür.')),
            ListTile(leading: const Icon(Icons.add_home_outlined), title: const Text('Ev oluştur'), subtitle: const Text('Bitkilerin eve taşınır, davet kodu alırsın'), onTap: () => Navigator.pop(ctx, 'create')),
            ListTile(leading: const Icon(Icons.vpn_key_outlined), title: const Text('Davet koduyla katıl'), onTap: () => Navigator.pop(ctx, 'join')),
          ]),
        ),
      );
      if (choice == null || !mounted) return;
      try {
        if (choice == 'create') {
          final name = await _ask('Ev oluştur', 'Evin adı', hint: 'Örn. Kılıç ailesi');
          if (name == null || name.isEmpty) return;
          final h = await HouseholdService.create(name);
          await provider.reloadSource();
          if (!mounted) return;
          setState(() => _home = h);
          await _showCode(h);
        } else {
          final code = await _ask('Davet koduyla katıl', 'Davet kodu', hint: '6 karakter', caps: TextCapitalization.characters);
          if (code == null || code.isEmpty) return;
          final h = await HouseholdService.join(code);
          if (!mounted) return;
          if (h == null) {
            toast(context, 'Bu kodla bir ev bulunamadı', error: true);
            return;
          }
          await provider.reloadSource();
          if (!mounted) return;
          setState(() => _home = h);
          toast(context, '${h.name} evine katıldın');
        }
      } catch (e) {
        if (mounted) toast(context, 'İşlem yapılamadı: güvenlik kuralları yayınlandı mı?', error: true);
      }
      return;
    }
    final leave = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(title: Text(home.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)), subtitle: Text('${home.members.length} üye · ${home.members.values.join(', ')}')),
          ListTile(
            leading: const Icon(Icons.vpn_key_outlined),
            title: Text('Davet kodu: ${home.code}', style: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 2)),
            subtitle: const Text('Kopyalamak için dokun'),
            onTap: () {
              Clipboard.setData(ClipboardData(text: home.code));
              Navigator.pop(ctx);
              toast(context, 'Davet kodu kopyalandı');
            },
          ),
          ListTile(leading: const Icon(Icons.logout, color: Color(0xFFC2410C)), title: const Text('Evden ayrıl'), subtitle: const Text('Kendi bitkilerine dönersin'), onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (leave != true || !mounted) return;
    try {
      await HouseholdService.leave();
      await provider.reloadSource();
      if (!mounted) return;
      setState(() => _home = null);
      toast(context, 'Evden ayrıldın');
    } catch (_) {
      if (mounted) toast(context, 'Ayrılırken hata oluştu', error: true);
    }
  }

  Future<void> _showCode(Household h) => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${h.name} hazır'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Ailene bu kodu ver; profillerinden "Davet koduyla katıl" desinler.'),
            const SizedBox(height: 16),
            SelectableText(h.code, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 6)),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: h.code));
                Navigator.pop(ctx);
              },
              child: const Text('Kopyala'),
            ),
          ],
        ),
      );

  @override
  void initState() {
    super.initState();
    WeatherService.savedCity().then((c) {
      if (mounted) setState(() => _city = c);
    });
    _loadHome();
  }

  /// Su tüketimi hesabında kullanılan pompa debisi (ml/sn).
  Future<void> _editPump() async {
    final c = TextEditingController(text: PlantProvider.pumpMlPerSecond.round().toString());
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pompa debisi'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: c, autofocus: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ml / saniye', hintText: '25')),
          const SizedBox(height: 10),
          const Text('Ölçmek için: pompayı 10 saniye bir ölçü kabına çalıştır, çıkan suyu 10\'a böl.', style: TextStyle(fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    final n = double.tryParse(v?.replaceAll(',', '.') ?? '');
    if (n == null || n <= 0 || n > 500) return;
    PlantProvider.pumpMlPerSecond = n;
    (await SharedPreferences.getInstance()).setDouble('pompa_debi', n);
    if (mounted) setState(() {});
  }

  /// Hava durumu için şehir arama (Open-Meteo, konum izni istemez).
  Future<void> _pickCity() async {
    final q = TextEditingController(text: _city ?? '');
    final query = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hava durumu şehri'),
        content: TextField(controller: q, autofocus: true, decoration: const InputDecoration(labelText: 'Şehir', hintText: 'Örn. İstanbul')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, q.text.trim()), child: const Text('Ara')),
        ],
      ),
    );
    if (query == null || query.isEmpty || !mounted) return;
    List<CityResult> results;
    try {
      results = await WeatherService.searchCity(query);
    } catch (_) {
      if (mounted) toast(context, 'Şehir aranamadı, internet bağlantını kontrol et', error: true);
      return;
    }
    if (!mounted) return;
    if (results.isEmpty) {
      toast(context, '"$query" bulunamadı', error: true);
      return;
    }
    final c = await showModalBottomSheet<CityResult>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [for (final r in results) ListTile(title: Text(r.name), subtitle: Text(r.region), onTap: () => Navigator.pop(ctx, r))]),
      ),
    );
    if (c == null) return;
    await WeatherService.setCity(c);
    if (!mounted) return;
    setState(() => _city = c.name);
    toast(context, WeatherService.cached != null ? '${c.name}: şu an ${WeatherService.cached!.current.round()}°' : '${c.name} kaydedildi');
  }

  void _about() => showAboutDialog(
        context: context,
        applicationName: 'Akıllı Bitki',
        applicationVersion: '1.0',
        children: const [
          Text('İllüstrasyonlar: Storyset (freepik) · Arayüz fikirleri: Figma Community "App onboarding screen UI design for Plants App" ve "Plantum". Bitki fotoğrafları uygulama içi örneklerdir.'),
        ],
      );

  static final _gizlilikUrl = Uri.parse(
      'https://docs.google.com/document/d/e/2PACX-1vSHjXPL_NA4pWJegBBtRQd7M_lgLTukOfLf8P01_W988XkIN4yWD91FLrh0wjR2e8Z91OdC1A4aNDH-/pub');

  Future<void> _gizlilik() async {
    final ok = await launchUrl(_gizlilikUrl, mode: LaunchMode.inAppWebView);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gizlilik politikası açılamadı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final plants = context.watch<PlantProvider>().plants;
    final now = DateTime.now();
    final watered = plants.where((p) => p.lastWatered != null && p.lastWatered!.month == now.month && p.lastWatered!.year == now.year).length;
    return ProfilView(
      name: (user?.displayName?.trim().isNotEmpty ?? false) ? user!.displayName! : (user?.email?.split('@').first ?? 'Bitki sever'),
      email: user?.email ?? '',
      stats: [
        ('${plants.length}', 'bitki'),
        ('$watered', 'sulama · ${DateFormat('MMMM', 'tr').format(now)}'),
        ('${AnalysisHistory.recent.length + (AnalysisHistory.lastDisease != null ? 1 : 0)}', 'analiz'),
      ],
      rows: [
        ProfileRow('Bildirimler', sub: 'Sulama hatırlatmaları', toggle: _notifications, onTap: () => setState(() => _notifications = !_notifications)),
        ProfileRow('Aile paylaşımı', sub: _home == null ? 'Bitkileri ailenle birlikte yönet' : '${_home!.name} · ${_home!.members.length} üye', onTap: _household),
        ProfileRow('Haftalık rapor', sub: 'Son 7 günün bakımı ve sağlık puanları', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeeklyReportPage()))),
        ProfileRow('Takvim', sub: 'Sulama ve bakım görevlerin', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage()))),
        ProfileRow('Hava durumu', sub: _city == null ? 'Şehir seç · balkon ve bahçe uyarıları' : '$_city${WeatherService.cached != null ? ' · ${WeatherService.cached!.current.round()}°' : ''}', onTap: _pickCity),
        ProfileRow('Yapay zekâ sunucusu', sub: ApiConfig.baseUrl.replaceFirst(RegExp(r'^https?://'), ''), onTap: () => editServerUrl(context, onSaved: () => setState(() {}))),
        ProfileRow('Pompa debisi', sub: '${PlantProvider.pumpMlPerSecond.round()} ml/sn · su tüketimi hesabı için', onTap: _editPump),
        ProfileRow('Çiko asistan', sub: 'Bitki bakımı soruların için', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FilizChatPage()))),
        ProfileRow('Gizlilik ve KVKK', sub: 'Gizlilik politikası', onTap: _gizlilik),
        ProfileRow('Hakkında', sub: 'Sürüm 1.0 · atıflar', onTap: _about),
        ProfileRow('Hesabı sil', sub: 'Hesabını ve tüm verilerini kalıcı olarak sil', onTap: () => confirmDeleteAccount(context)),
      ],
      onSignOut: () => confirmSignOut(context),
      onNav: widget.goTab,
    );
  }
}
