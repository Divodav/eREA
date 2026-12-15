import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_ui/erea_ui.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../helpers.dart';

/// Indicateur discret de connexion. Ne bloque jamais le contenu.
class ConnectionButton extends StatelessWidget {
  const ConnectionButton({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      if (!state.offline) return const SizedBox.shrink();
      return IconButton(
        tooltip: tr('Hors ligne'),
        onPressed: () => _showStatus(context, state),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 21,
              color: Theme.of(context).brightness == Brightness.dark
                  ? ReaColors.yellow
                  : ReaColors.accentInk,
            ),
            Positioned(
              right: -2,
              top: -1,
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: ReaColors.warning,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  void _showStatus(BuildContext context, AppState state) {
    final lastSync = state.lastSyncedAt;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ReaColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.cloud_off_rounded,
                        color: ReaColors.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        tr('Connexion perdue'),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'Les dernières données déjà chargées restent visibles. Les actions qui nécessitent le serveur seront disponibles au retour du réseau.',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.45,
                    color: ReaColors.textSubtle,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lastSync == null
                      ? tr('Dernière mise à jour indisponible.')
                      : '${tr('Dernière mise à jour')} : ${displayDate(lastSync)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: ReaColors.textSubtle,
                  ),
                ),
                const SizedBox(height: 16),
                ReaButton(
                  label: tr('Réessayer'),
                  icon: Icons.refresh_rounded,
                  onPressed: () {
                    final controller = app(context);
                    Navigator.of(sheet).pop();
                    controller.refresh(forceWait: true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
