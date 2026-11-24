import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/plant_provider.dart';
import '../ui/leafy/diger_view.dart';
import 'helpers.dart';

/// Bitki günlüğü fotoğrafları (eskiden yeniye), zaman atlamalı oynatma.
class JournalPage extends StatelessWidget {
  const JournalPage({super.key, required this.plantId, this.initialNewestFirst = 0});
  final String plantId;

  /// Detaydaki şeritte (yeniden eskiye) dokunulan fotoğrafın sırası.
  final int initialNewestFirst;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final p = provider.plants.where((x) => x.id == plantId).firstOrNull;
    if (p == null) return const Scaffold(backgroundColor: Color(0xFF0F1A15));
    final events = [for (final e in p.careLog.where((e) => e.type == 'photo' && e.photo != null && File(e.photo!).existsSync())) e]..sort((a, b) => a.date.compareTo(b.date));
    if (events.isEmpty) return const Scaffold(backgroundColor: Color(0xFF0F1A15));
    final first = events.first.date;
    final f = DateFormat('d MMMM y', 'tr');
    return GunlukView(
      plant: p.name,
      initial: (events.length - 1 - initialNewestFirst).clamp(0, events.length - 1),
      photos: [
        for (final e in events)
          (File(e.photo!), f.format(e.date), e.date.difference(first).inDays == 0 ? 'İlk fotoğraf' : 'İlk fotoğraftan ${e.date.difference(first).inDays} gün sonra'),
      ],
      onBack: () => Navigator.pop(context),
      onDelete: (i) async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Fotoğrafı sil'),
            content: const Text('Bu fotoğraf günlükten kaldırılsın mı?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
        await context.read<PlantProvider>().removeCare(p.id, events[i]);
        if (context.mounted) {
          toast(context, 'Fotoğraf silindi');
          if (events.length == 1) Navigator.pop(context);
        }
      },
    );
  }
}
