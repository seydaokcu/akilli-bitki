import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/plant_provider.dart';
import '../ui/ak/profile_screen.dart' show PlantListItem;
import '../ui/leafy/bitki_view.dart';
import 'helpers.dart';
import 'insights.dart';
import 'plants_pages.dart';

/// Ana sayfadaki "Tümü": bütün bitkiler, arama ile.
class PlantListPage extends StatefulWidget {
  const PlantListPage({super.key, required this.goTab});
  final GoTab goTab;

  @override
  State<PlantListPage> createState() => _PlantListPageState();
}

class _PlantListPageState extends State<PlantListPage> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final needing = plantsToWater(provider);
    final q = _query.text.trim().toLowerCase();
    final plants = provider.plants.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || (p.latinName ?? '').toLowerCase().contains(q)).toList();
    return BitkiListeView(
      query: _query,
      onBack: () => Navigator.pop(context),
      onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage())),
      items: [
        for (final p in plants)
          () {
            final st = plantState(p, needing);
            final key = photoKeyFor(p.name, p.latinName);
            return PlantListItem(
              name: p.name,
              sub: '${capitalize(p.location.isEmpty ? 'ev' : p.location)} · sağlık ${plantHealth(provider, p).score}${p.iotEnabled && p.currentMoisture != null ? ' · nem %${p.currentMoisture!.round()}' : ''}',
              status: const ['İyi', 'Bugün', 'Sulanmalı'][st],
              state: st,
              photo: st == 2 && key == 'aloe' ? 'aloe_susuz' : key,
              file: key == null && p.imagePath != null && File(p.imagePath!).existsSync() ? File(p.imagePath!) : null,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plantId: p.id, goTab: widget.goTab))),
              nem: p.iotEnabled ? p.currentMoisture : null,
              esik: p.iotEnabled ? thresholdFor(provider, p) : null,
            );
          }(),
      ],
    );
  }
}
