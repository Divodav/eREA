import 'dart:async';
import 'package:flutter/material.dart';

import '../../../ui.dart';

class SalonPage extends StatefulWidget {
  const SalonPage({super.key});
  @override
  State<SalonPage> createState() => _SalonPageState();
}

class _SalonPageState extends State<SalonPage> {
  bool enabled = false, share = false, loading = true;
  final name = TextEditingController(),
      address = TextEditingController(),
      lat = TextEditingController(),
      lng = TextEditingController();
  final photos = <String>[];
  final hours = {
    for (final d in ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'])
      d: <String, dynamic>{
        'open': d != 'Dim',
        'start': '09:00',
        'end': '18:00',
      },
  };
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final result = await app(context).perform(
      () => app(context).repository
          .rows('salons', field: 'pro_id', value: app(context).repository.uid),
    );
    if (mounted)
      setState(() {
        loading = false;
        final s = result?.firstOrNull;
        if (s != null) {
          enabled = s['is_active'] == true;
          name.text = s['name'];
          address.text = s['address'];
          lat.text = '${s['lat']}';
          lng.text = '${s['lng']}';
          share = s['share_opening'] == true;
          photos.addAll((s['photos'] as List).cast<String>());
          for (final entry in (s['hours'] as Map).entries) {
            if (hours.containsKey(entry.key))
              hours[entry.key] = Map<String, dynamic>.from(entry.value as Map);
          }
        }
      });
  }

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    lat.dispose();
    lng.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    'Mon salon et horaires',
    child: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              SwitchListTile(
                value: enabled,
                onChanged: (v) => setState(() => enabled = v),
                title: Text(tr('J’ai un salon fixe')),
              ),
              if (enabled) ...[
                Field('Nom du salon', name),
                Field('Adresse du salon', address),
                EreaMap(
                  lat: double.tryParse(lat.text),
                  lng: double.tryParse(lng.text),
                  onTap: (p) => setState(() {
                    lat.text = '${p.latitude}';
                    lng.text = '${p.longitude}';
                  }),
                ),
                const SizedBox(height: 16),
                ActionButton(
                  'Utiliser ma position',
                  secondary: true,
                  onPressed: () async {
                    final p = await app(context)
                        .perform(() => app(context).position());
                    if (p != null && mounted)
                      setState(() {
                        lat.text = '${p.latitude}';
                        lng.text = '${p.longitude}';
                      });
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Field(
                        'Latitude',
                        lat,
                        keyboard: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Field(
                        'Longitude',
                        lng,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: photos.length >= 5
                      ? null
                      : () async {
                          final p = await app(context).perform(
                            () => app(context).repository.upload('salons'),
                          );
                          if (p != null && mounted)
                            setState(() => photos.add(p));
                        },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    '${tr('Ajouter une photo')} (${photos.length}/5)',
                  ),
                ),
                ...hours.entries.map(
                  (e) => Column(
                    children: [
                      SwitchListTile(
                        value: e.value['open'] == true,
                        title: Text(tr(e.key)),
                        onChanged: (v) => setState(() => e.value['open'] = v),
                      ),
                      if (e.value['open'] == true)
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () => time(e.key, 'start'),
                                child: Text('${e.value['start']}'),
                              ),
                            ),
                            Expanded(
                              child: TextButton(
                                onPressed: () => time(e.key, 'end'),
                                child: Text('${e.value['end']}'),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  value: share,
                  onChanged: (v) => setState(() => share = v),
                  title: Text(tr('Partager mes horaires d’ouverture')),
                ),
              ],
            ],
          ),
    bottom: ActionButton(
      enabled ? 'Enregistrer le salon' : 'Continuer sans salon',
      onPressed: () async {
        final ok = await app(context).perform(() async {
          await app(context).repository.rpc('save_salon', {
            'p_salon': enabled
                ? {
                    'name': name.text,
                    'address': address.text,
                    'lat': double.parse(lat.text.replaceAll(',', '.')),
                    'lng': double.parse(lng.text.replaceAll(',', '.')),
                    'photos': photos,
                    'hours': hours,
                    'share_opening': share,
                  }
                : null,
          });
          return true;
        });
        if (ok == true && context.mounted) back(context);
      },
    ),
  );
  Future<void> time(String day, String field) async {
    final v = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (v != null && mounted)
      setState(
        () => hours[day]![field] =
            '${v.hour.toString().padLeft(2, '0')}:${v.minute.toString().padLeft(2, '0')}',
      );
  }
}
