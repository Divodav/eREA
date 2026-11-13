import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import 'order_chat_page.dart';

/// Onglet Messages — liste des commandes avec historique de messages.
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  /// Map orderId → dernier message
  Map<String, Map<String, dynamic>> _lastMessages = {};
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    if (Supabase.instance.client.auth.currentUser != null) {
      _loadLastMessages();
      _subscribeRealtime();
    }
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadLastMessages() async {
    try {
      final orders = app(context).state.orders;
      if (orders.isEmpty) return;
      final db = Supabase.instance.client;
      if (db.auth.currentUser == null) return;

      final ids = orders.map((o) => o['id'].toString()).toList();
      final rows = await db
          .from('order_messages')
          .select('id, order_id, sender_id, body, created_at')
          .inFilter('order_id', ids)
          .order('created_at', ascending: false)
          .limit(1)
          .then((r) => List<Map<String, dynamic>>.from(r as List));

      if (!mounted) return;
      final map = <String, Map<String, dynamic>>{};
      for (final row in rows) {
        final oid = row['order_id'].toString();
        if (!map.containsKey(oid)) map[oid] = row;
      }
      setState(() => _lastMessages = map);
    } catch (_) {}
  }

  void _subscribeRealtime() {
    final db = Supabase.instance.client;
    _channel = db.channel('messages_page_rt')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'order_messages',
        callback: (payload) {
          final row = payload.newRecord;
          final oid = row['order_id']?.toString() ?? '';
          if (mounted && oid.isNotEmpty) {
            setState(() => _lastMessages[oid] = row);
          }
        },
      )
      ..subscribe();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AppController, AppState>(
      builder: (context, state) {
        final orders = state.orders;

        if (orders.isEmpty) {
          return _EmptyMessages(isDark: isDark);
        }

        return RefreshIndicator(
          onRefresh: () async {
            await app(context).refresh(forceWait: true);
            await _loadLastMessages();
          },
          color: ReaColors.yellow,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final order = orders[idx];
              final oid = order['id'].toString();
              final last = _lastMessages[oid];

              return _OrderMessageTile(
                order: order,
                lastMessage: last,
                isDark: isDark,
                onTap: () => open(context, OrderChatPage(orderId: oid)),
              );
            },
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Tuile commande avec dernier message
// ─────────────────────────────────────────────────────────────────
class _OrderMessageTile extends StatelessWidget {
  final Json order;
  final Map<String, dynamic>? lastMessage;
  final bool isDark;
  final VoidCallback onTap;

  const _OrderMessageTile({
    required this.order,
    required this.lastMessage,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final svcName = serviceName(order['service_type']?.toString() ?? '');
    final statusLabel = statusName(order['status']?.toString() ?? '');
    final proName = order['pro_display_name']?.toString() ??
        order['pro_name']?.toString() ??
        tr('Prestataire');
    final lastBody = lastMessage?['body']?.toString();
    final lastDate = lastMessage?['created_at'] != null
        ? displayDate(lastMessage!['created_at'])
        : displayDate(order['created_at']);

    final isActive = ['pending', 'quoted', 'accepted', 'in_progress']
        .contains(order['status']?.toString());

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E22) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar / icône service
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _serviceIcon(order['service_type']?.toString()),
                color: ReaColors.yellow,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          proName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                      ),
                      Text(
                        lastDate,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? const Color(0xFF6B7280)
                              : ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    svcName,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : ReaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (lastBody != null)
                    Text(
                      lastBody,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFFD4D4D8)
                            : const Color(0xFF374151),
                      ),
                    )
                  else
                    Text(
                      tr('Démarrez la conversation...'),
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? const Color(0xFF6B7280)
                            : ReaColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isActive
                        ? ReaColors.success.withValues(alpha: 0.12)
                        : ReaColors.yellow.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tr(statusLabel),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isActive ? ReaColors.success : ReaColors.yellow,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _serviceIcon(String? type) {
    switch (type) {
      case 'coiffure_homme':
        return Icons.content_cut;
      case 'nails':
        return Icons.back_hand_outlined;
      case 'makeup':
        return Icons.brush_outlined;
      default:
        return Icons.spa_outlined;
    }
  }
}

// ─────────────────────────────────────────────────────────────────
// État vide
// ─────────────────────────────────────────────────────────────────
class _EmptyMessages extends StatelessWidget {
  final bool isDark;
  const _EmptyMessages({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 36,
                color: ReaColors.yellow,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              tr('Aucune conversation'),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Vos échanges avec vos prestataires apparaitront ici après votre première réservation.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
