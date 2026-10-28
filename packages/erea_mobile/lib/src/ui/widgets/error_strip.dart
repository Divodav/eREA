import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_ui/erea_ui.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../helpers.dart';

class ErrorStrip extends StatelessWidget {
  const ErrorStrip({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) => state.error == null
        ? const SizedBox.shrink()
        : Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: ReaColors.errorLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ReaColors.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.wifi_off, color: ReaColors.error, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    state.error!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: ReaColors.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => app(context).refresh(),
                  style: TextButton.styleFrom(
                    foregroundColor: ReaColors.error,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    tr('Réessayer'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => app(context).dismissError(),
                  icon: const Icon(Icons.close, size: 18, color: ReaColors.error),
                  tooltip: tr('Fermer'),
                ),
              ],
            ),
          ),
  );
}
