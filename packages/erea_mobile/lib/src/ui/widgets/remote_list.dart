import 'package:flutter/material.dart';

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

  @override
  void initState() {
    super.initState();
    future = widget.load();
  }

  void reload() => setState(() {
    future = widget.load();
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasError && widget.fallback.isEmpty) {
        final offline = isConnectivityError(snapshot.error!);
        return Info(
          offline ? 'Pas de connexion' : 'Impossible d’afficher',
          offline
              ? 'Vérifiez votre réseau puis réessayez.'
              : friendlyError(snapshot.error!),
          icon: offline ? Icons.cloud_off_rounded : Icons.info_outline_rounded,
          action: ActionButton('Réessayer', onPressed: reload),
        );
      }
      if (!snapshot.hasData && !snapshot.hasError) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(48),
            child: CircularProgressIndicator(),
          ),
        );
      }
      final baseRows = snapshot.data ?? widget.fallback;
      final rows = widget.transform?.call(baseRows) ?? baseRows;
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
      return RefreshIndicator(
        onRefresh: () async {
          reload();
          await future;
        },
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => widget.item(context, rows[i]),
        ),
      );
    },
  );
}
