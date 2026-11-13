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

  const RemoteList({
    super.key,
    required this.load,
    required this.item,
    this.empty = 'Aucun élément pour le moment.',
    this.fallback = const [],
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
        return Info(
          'Chargement impossible',
          friendlyError(snapshot.error!),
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
      final rows = snapshot.data ?? widget.fallback;
      if (rows.isEmpty) {
        return RefreshIndicator(
          color: ReaColors.black,
          backgroundColor: ReaColors.yellow,
          onRefresh: () async {
            reload();
            await future;
          },
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Center(
                  child: Info(
                    'Aucun résultat',
                    widget.empty,
                    action: ActionButton(
                      'Actualiser',
                      onPressed: reload,
                      secondary: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return RefreshIndicator(
        color: ReaColors.black,
        backgroundColor: ReaColors.yellow,
        onRefresh: () async {
          reload();
          await future;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => widget.item(context, rows[i]),
        ),
      );
    },
  );
}
