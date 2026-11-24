import 'package:flutter/material.dart';

import '../services/yerel_cihaz_service.dart';
import 'esp_durum_page.dart';

/// Yerel ağ testi: ESP32 kartı FastAPI sunucusuna (esp_server) WebSocket ile bağlıdır.
/// Kimlik ve eşleşme kodu girilir; "LED Blink" sunucu üzerinden karta komut gönderir.
class EspYerelTestPage extends StatefulWidget {
  const EspYerelTestPage({super.key});

  @override
  State<EspYerelTestPage> createState() => _EspYerelTestPageState();
}

class _EspYerelTestPageState extends State<EspYerelTestPage> {
  final _sunucu = TextEditingController(text: YerelCihazService.sunucu);
  final _kimlik = TextEditingController(text: YerelCihazService.kimlik ?? '');
  final _kod = TextEditingController(text: YerelCihazService.kod ?? '');

  bool _mesgul = false;
  bool _eslesti = YerelCihazService.kayitli;
  String? _mesaj;
  bool _hata = false;

  Future<void> _calistir(Future<String?> Function() is_, String basari) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _mesgul = true;
      _mesaj = null;
    });
    await YerelCihazService.kaydet(sunucuAdresi: _sunucu.text);
    final h = await is_();
    if (!mounted) return;
    setState(() {
      _mesgul = false;
      _mesaj = h ?? basari;
      _hata = h != null;
    });
  }

  Future<void> _eslestir() async {
    if (_kimlik.text.trim().isEmpty || _kod.text.trim().isEmpty) {
      return setState(() {
        _mesaj = 'Cihaz kimliği ve eşleşme kodunu gir.';
        _hata = true;
      });
    }
    await _calistir(() => YerelCihazService.eslestir(_kimlik.text, _kod.text), 'Eşleşme başarılı.');
    if (!mounted || _hata) return;
    setState(() => _eslesti = true);
    // Eşleşme tamam: canlı ölçüm ekranına geç.
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const EspDurumPage()));
  }

  Future<void> _blink() => _calistir(() => YerelCihazService.blink(), 'Kart LED’i 5 kez yakıp söndürdü ✓');

  @override
  void dispose() {
    _sunucu.dispose();
    _kimlik.dispose();
    _kod.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const yesil = Color(0xFF2E7D32);
    void degisti(String _) => setState(() => _eslesti = false);
    return Scaffold(
      appBar: AppBar(title: const Text('ESP32 (yerel ağ)')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Serial Monitor’deki "MOBIL UYGULAMAYA GIRILECEK" bölümündeki kimliği ve kodu gir. '
            'Kart her yeniden başladığında yeni bir eşleşme kodu üretir.',
            style: TextStyle(fontSize: 14.5, height: 1.4),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _sunucu,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Sunucu adresi',
              hintText: 'Boş bırak: ana sunucu (ngrok)',
              helperText: 'Boş = ana sunucu üzerinden · Yerel: 192.168.137.1:8000',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _kimlik,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            onChanged: degisti,
            decoration: const InputDecoration(labelText: 'Cihaz kimliği', hintText: '68094759B118', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _kod,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            onChanged: degisti,
            decoration: const InputDecoration(labelText: 'Eşleşme kodu', hintText: '52772UC', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _mesgul ? null : _eslestir,
            icon: const Icon(Icons.link),
            label: const Text('Eşleştir'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _mesgul || !_eslesti ? null : _blink,
            icon: const Icon(Icons.lightbulb),
            label: const Text('LED Blink'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), backgroundColor: yesil),
          ),
          const SizedBox(height: 20),
          if (_mesgul) const Center(child: CircularProgressIndicator()),
          if (_mesaj != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _hata ? const Color(0xFFFDECEA) : const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_mesaj!, style: TextStyle(color: _hata ? const Color(0xFFB3261E) : yesil, fontSize: 14.5)),
            ),
        ],
      ),
    );
  }
}
