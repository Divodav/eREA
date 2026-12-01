import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';

import '../../controller.dart';
import '../../domain.dart';
import 'action_button.dart';
import 'info_view.dart';

class RemoteList extends StatefulWidget {
  final Future<List<Json>> Function() load;
  final Widget Function(BuildContext, Json) item;
  final String empty;
  final List<Json> fallback;
  final List<Json> Function(List<Json>)? transform;
  final Widget? emptyChild;

  const RemoteList({
    super.key,
    required this.load,
    required this.item,
    this.empty = 'Aucun élément pour le moment.',
    this.fallback = const [],
    this.transform,
    this.emptyChild,
  });

  @override
  State<RemoteList> createState() => _RemoteListState();
}

class _RemoteListState extends State<RemoteList> {
  late Future<List<Json>> future;
  List<Json>? _previousRows;

  @override
  void initState() {
    super.initState();
    _previousRows = widget.fallback.isEmpty ? null : widget.fallback;
    future = widget.load();
  }

  void reload() {
    _previousRows ??= widget.fallback.isEmpty ? null : widget.fallback;
    setState(() => future = widget.load());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: future,
    initialData: _previousRows,
    builder: (context, snapshot) {
      final cached = _previousRows ?? widget.fallback;

      Future<void> refresh() async {
        reload();
        try {
          await future;
        } catch (_) {
          // The stale list and retry notice stay visible.
        }
      }

      Widget rowsView(List<Json> rows, {Object? error}) => RefreshIndicator(
        onRefresh: refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: rows.length + (error == null ? 0 : 1),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (error != null && index == 0) {
              return _StaleListNotice(
                offline: isConnectivityError(error),
                onRetry: reload,
              );
            }
            final rowIndex = index - (error == null ? 0 : 1);
            return widget.item(context, rows[rowIndex]);
          },
        ),
      );

      if (snapshot.connectionState != ConnectionState.done) {
        final rows = widget.transform?.call(cached) ?? cached;
        if (rows.isEmpty) return const ReaSkeletonList();
        return Column(
          children: [
            const LinearProgressIndicator(minHeight: 2),
            Expanded(child: rowsView(rows)),
          ],
        );
      }

      if (snapshot.hasError) {
        final rows = widget.transform?.call(cached) ?? cached;
        if (rows.isEmpty) {
          final offline = isConnectivityError(snapshot.error!);
          return Info(
            offline ? 'Pas de connexion' : 'Impossible d’afficher',
            offline
                ? 'Vérifiez votre réseau puis réessayez.'
                : friendlyError(snapshot.error!),
            icon: offline
                ? Icons.cloud_off_rounded
                : Icons.info_outline_rounded,
            action: ActionButton('Réessayer', onPressed: reload),
          );
        }
        return rowsView(rows, error: snapshot.error);
      }

      final result = snapshot.data ?? widget.fallback;
      _previousRows = result;
      final rows = widget.transform?.call(result) ?? result;
      if (rows.isEmpty) {
        if (widget.emptyChild != null) return widget.emptyChild!;
        return Info(
          'Aucun résultat',
          widget.empty,
          action: ActionButton(
            'Actualiser',
            onPressed: reload,
            secondary: true,
          ),
        );
      }
      return rowsView(rows);
    },
  );
}

class _StaleListNotice extends StatelessWidget {
  final bool offline;
  final VoidCallback onRetry;

  const _StaleListNotice({required this.offline, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: ReaColors.warningLight,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ReaColors.warning.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        Icon(
          offline ? Icons.cloud_off_outlined : Icons.sync_problem_outlined,
          color: const Color(0xFF92400E),
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              offline
                  ? 'Connexion perdue. Les données affichées peuvent être anciennes.'
                  : 'Actualisation impossible. Les données affichées peuvent être anciennes.',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: Color(0xFF78350F),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF78350F),
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text('Réessayer'),
        ),
      ],
    ),
  );
}
