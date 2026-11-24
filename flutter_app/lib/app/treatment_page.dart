import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/plant_models.dart';
import '../services/plant_provider.dart';
import '../services/treatment_logic.dart';
import '../ui/leafy/akis_view.dart' show TedaviFoto, TedaviView;
import 'analysis_pages.dart' show CropPage, DiseaseFlowPage;
import 'chat_page.dart';
import '../utils/tr_suffix.dart';
import 'helpers.dart';

/// Tedavi takibi: ilk teşhis fotoğrafı ile son kontrol fotoğrafını karşılaştırır.
class TreatmentPage extends StatelessWidget {
  const TreatmentPage({super.key, required this.plantId});
  final String plantId;

  static String _disease(String name) {
    final parts = name.split(' - ');
    return parts.length == 2 ? parts[1] : name;
  }

  Future<void> _check(BuildContext context) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Fotoğraf çek'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null || !context.mounted) return;
    final f = await pickPhoto(context, src, screenTitle: 'Tedavi kontrolü');
    if (f == null || !context.mounted) return;
    final chosen = await Navigator.push<File>(context, MaterialPageRoute(builder: (_) => CropPage(file: f)));
    if (chosen == null || !context.mounted) return;
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => DiseaseFlowPage(file: chosen, controlPlantId: plantId)));
    if (ok == true && context.mounted) toast(context, 'Kontrol kaydedildi');
  }

  Future<void> _finish(BuildContext context, Plant p, TreatmentSummary? s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tedaviyi bitir'),
        content: Text(s?.verdict == TreatmentVerdict.healed ? '${p.name} iyileşmiş görünüyor. Takibi tamamlayalım mı?' : '${p.name} için takibi sonlandırmak istiyor musun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Bitir')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<PlantProvider>().endTreatment(p.id, s?.hasCheck ?? false ? s!.outcomeKey : 'stopped');
    if (context.mounted) toast(context, 'Tedavi takibi tamamlandı');
  }

  Future<void> _menu(BuildContext context, Plant p, TreatmentSummary? s) async {
    final v = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.flag_outlined), title: const Text('Tedaviyi bitir'), onTap: () => Navigator.pop(ctx, 1)),
          ListTile(leading: const Icon(Icons.close), title: const Text('Vazgeç'), onTap: () => Navigator.pop(ctx, 0)),
        ]),
      ),
    );
    if (v == 1 && context.mounted) _finish(context, p, s);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final p = provider.plants.where((x) => x.id == plantId).firstOrNull;
    final t = p?.treatment;
    if (p == null || t == null) return const Scaffold(backgroundColor: Colors.white);
    final s = summarizeTreatment(p);
    final fmt = DateFormat('d MMM', 'tr');
    final key = photoKeyFor(p.name, p.latinName);

    File? fileOf(DiseaseRecord r) => r.imagePath != null && File(r.imagePath!).existsSync() ? File(r.imagePath!) : null;
    TedaviFoto shot(TreatmentPoint pt, String label) => TedaviFoto(etiket: '$label · ${fmt.format(pt.record.date)}', skor: pt.score, file: fileOf(pt.record), asset: fileOf(pt.record) == null ? 'assets/images/${key == 'aloe' ? 'aloe_lekeli' : (key ?? 'pothos')}.png' : null);

    final disease = _disease(t.diseaseName);
    final day = t.dayIndex.clamp(1, t.days);
    final checked = <int>{
      if (s != null)
        for (final pt in s.points.skip(1)) (pt.record.date.difference(DateTime(t.start.year, t.start.month, t.start.day)).inDays + 1).clamp(1, t.days),
    };
    final verdict = s == null ? 0 : s.verdict.index;
    String text;
    if (s == null || !s.hasCheck) {
      text = 'İlk fotoğrafta ${disease.toLowerCase()} olasılığı %${(s?.first.score ?? 0).round()}. 3. ve 7. gün yaprağın yeni fotoğrafını çek; değişimi birlikte ölçelim.';
    } else {
      final a = s.first.score.round(), b = s.last.score.round();
      text = switch (s.verdict) {
        TreatmentVerdict.healed => 'Son fotoğrafta ${disease.toLowerCase()} izi neredeyse yok (%$a → %$b). Bakıma aynı şekilde devam et.',
        TreatmentVerdict.improved => 'Modele göre lekenin olasılığı %${fromNum(a)} %${toNum(b)} düştü. Tedavi işe yarıyor.',
        TreatmentVerdict.worse => 'Olasılık %${fromNum(a)} %${toNum(b)} çıktı. Bakımı gözden geçir ya da Çiko\'ya danış.',
        _ => 'Olasılık %$a → %$b; belirgin bir değişim yok. Birkaç gün sonra tekrar kontrol et.',
      };
    }
    final ended = !t.active;
    const outcomes = {'healed': 'iyileşti', 'improved': 'iyileşerek bitti', 'unchanged': 'değişmeden bitti', 'worse': 'kötüleşerek bitti', 'stopped': 'durduruldu'};

    return TedaviView(
      plant: p.name,
      disease: disease,
      day: day,
      days: t.days,
      checkedDays: checked,
      before: s != null ? shot(s.first, 'Başlangıç') : TedaviFoto(etiket: 'Başlangıç', skor: 0, asset: 'assets/images/${key ?? 'pothos'}.png'),
      after: s != null && s.hasCheck ? shot(s.last, 'Son kontrol') : null,
      verdict: verdict,
      verdictText: text,
      care: s?.first.record.treatment ?? '',
      active: !ended,
      endedLabel: ended ? '${outcomes[t.outcome] ?? 'bitti'} · ${t.endedAt != null ? fmt.format(t.endedAt!) : ''}' : null,
      onBack: () => Navigator.pop(context),
      onMenu: ended ? null : () => _menu(context, p, s),
      onCheck: () => _check(context),
      onFinish: () => _finish(context, p, s),
      onAsk: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilizChatPage(
            plantId: p.id,
            photo: s != null ? fileOf(s.last.record) : null,
            diagnosis: FilizDiagnosis(
              name: disease,
              confidence: s?.last.score,
              date: s?.last.record.date,
              description: s?.first.record.description,
              treatment: s?.first.record.treatment,
            ),
          ),
        ),
      ),
    );
  }
}
