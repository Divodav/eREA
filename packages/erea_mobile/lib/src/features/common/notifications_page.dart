import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../order_page.dart';
import '../../pro_pages.dart';
import '../../ui.dart';
import '../client/pages/estimate_map_page.dart';
import 'profile_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _hairline = ReaColors.hairline;
  static const _accentInk = ReaColors.accentInk;

  bool unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocSelector<
      AppController,
      AppState,
      ({List<Json> notifications, bool loaded})
    >(
      selector: (state) => (
        notifications: state.notifications,
        loaded: state.notificationsLoaded,
      ),
      builder: (context, data) {
        final notifications = data.notifications;
        final unread = notifications.where(notificationUnread).length;
        final visible = notifications
            .where((n) => !unreadOnly || notificationUnread(n))
            .toList();

        return Screen(
          'Notifications',
          action: !data.loaded || unread == 0
              ? null
              : TextButton.icon(
                  onPressed: () => app(context).perform(
                    () =>
                        app(context).repository.rpc('mark_notifications_read'),
                  ),
                  icon: const Icon(Icons.done_all_rounded, size: 17),
                  label: Text(tr('Tout lire')),
                  style: TextButton.styleFrom(
                    foregroundColor: isDark
                        ? ReaColors.yellow
                        : ReaColors.black,
                  ),
                ),
          child: !data.loaded
              ? const ReaSkeletonList()
              // En-tête et filtres défilent avec la liste : en grand texte
              // sur petit écran, la liste garde toujours de la place.
              : NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tr(
                                          unread == 0
                                              ? 'Tout est à jour'
                                              : '$unread ${unread > 1 ? "notifications non lues" : "notification non lue"}',
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'Montserrat',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                          color: isDark
                                              ? ReaColors.white
                                              : ReaColors.black,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tr('Vos commandes et alertes eREA.'),
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          color: isDark
                                              ? ReaColors.darkTextMuted
                                              : ReaColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                            child: Row(
                              children: [
                                _filter(
                                  'Toutes',
                                  !unreadOnly,
                                  isDark,
                                  () => setState(() => unreadOnly = false),
                                ),
                                const SizedBox(width: 8),
                                _filter(
                                  'Non lues',
                                  unreadOnly,
                                  isDark,
                                  () => setState(() => unreadOnly = true),
                                  badge: unread == 0 ? null : '$unread',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  body: visible.isEmpty
                      ? _EmptyNotifications(
                          isDark: isDark,
                          unreadOnly: unreadOnly,
                          onShowAll: () => setState(() => unreadOnly = false),
                          onRefresh: () =>
                              app(context).refresh(forceWait: true),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              app(context).refresh(forceWait: true),
                          child: _notificationList(context, visible, isDark),
                        ),
                ),
        );
      },
    );
  }

  Widget _notificationList(
    BuildContext context,
    List<Json> notifications,
    bool isDark,
  ) {
    final children = <({String? header, Json? notification})>[];
    String? lastGroup;
    for (final n in notifications) {
      final group = _group(n['created_at']);
      if (group != lastGroup) {
        children.add((header: group, notification: null));
        lastGroup = group;
      }
      children.add((header: null, notification: n));
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      itemCount: children.length,
      itemBuilder: (context, index) {
        final entry = children[index];
        final header = entry.header;
        if (header != null) return _GroupHeader(label: header);
        final notification = entry.notification!;
        final card = _NotificationCard(
          notification: notification,
          isDark: isDark,
          onTap: () => _onTap(context, notification),
        );
        if (!notificationUnread(notification)) return card;
        // Glisser vers la gauche marque comme lue, sans ouvrir la cible.
        return Dismissible(
          key: ValueKey('notif-read-${notification['id']}'),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            HapticFeedback.selectionClick();
            await app(context).perform(
              () => app(context).repository.rpc('mark_notifications_read', {
                'p_id': '${notification['id']}',
              }),
            );
            return false;
          },
          background: Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: isDark ? 0.18 : 0.35),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.done_all_rounded,
                  size: 20,
                  color: isDark ? ReaColors.yellow : ReaColors.black,
                ),
                const SizedBox(width: 6),
                Text(
                  tr('Marquer comme lue'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.yellow : ReaColors.black,
                  ),
                ),
              ],
            ),
          ),
          child: card,
        );
      },
    );
  }

  Future<void> _onTap(BuildContext context, Json notification) async {
    if (notificationUnread(notification)) {
      await app(context).perform(
        () => app(context).repository
            .rpc('mark_notifications_read', {'p_id': '${notification['id']}'}),
      );
    }
    if (!context.mounted) return;
    final opened = await openNotificationTarget(
      context,
      type: '${notification['target'] ?? ''}',
      id: '${notification['target_id'] ?? ''}',
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Cette notification n’est plus accessible.')),
        ),
      );
    }
  }

  String _group(dynamic rawDate) {
    final date = DateTime.tryParse('$rawDate')
        ?.toUtc()
        .add(const Duration(hours: 1));
    if (date == null) return 'PLUS TÔT';
    final now = DateTime.now().toUtc().add(const Duration(hours: 1));
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final difference = today.difference(day).inDays;
    if (difference <= 0) return 'AUJOURD’HUI';
    if (difference == 1) return 'HIER';
    return 'PLUS TÔT';
  }

  Widget _filter(
    String label,
    bool active,
    bool isDark,
    VoidCallback onTap, {
    String? badge,
  }) {
    return Material(
      color: active
          ? ReaColors.yellow
          : (isDark ? ReaColors.darkCard : Colors.white),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? ReaColors.yellow
                  : (isDark
                        ? ReaColors.darkBorder
                        : _NotificationsPageState._hairline),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr(label),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active
                      ? ReaColors.black
                      : (isDark ? ReaColors.darkTextSoft : ReaColors.textMuted),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? ReaColors.black
                        : ReaColors.yellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? Colors.white
                          : _NotificationsPageState._accentInk,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a supported in-app notification or verified external link target.
Future<bool> openNotificationTarget(
  BuildContext context, {
  required String type,
  required String id,
}) async {
  final controller = app(context);
  final pro = controller.product == Product.pro;
  switch (type) {
    case 'order':
      if (id.isEmpty || id == 'null') return false;
      if (pro) {
        open(context, OrderPage(id));
        return true;
      }
      final orders = await controller.repository.rows(
        'orders',
        field: 'id',
        value: id,
        limit: 1,
      );
      if (!context.mounted || orders.isEmpty) return false;
      final order = orders.first;
      open(
        context,
        EstimateMapPage(
          service: '${order['service_type'] ?? 'coiffure_homme'}',
          travel: '${order['travel_option'] ?? 'pro_moves'}',
          currency: '${order['currency'] ?? 'CDF'}',
          orderId: id,
        ),
      );
      return true;
    case 'dispute':
      if (id.isEmpty || id == 'null') return false;
      final disputes = await controller.repository.rows(
        'disputes',
        field: 'id',
        value: id,
        limit: 1,
      );
      if (!context.mounted || disputes.isEmpty) return false;
      return openNotificationTarget(
        context,
        type: 'order',
        id: '${disputes.first['order_id'] ?? ''}',
      );
    case 'profile':
      open(context, const ProfilePage());
      return true;
    case 'reviews':
      if (!pro) return false;
      open(context, const ReviewsPage());
      return true;
    case 'kyc':
      if (!pro) return false;
      open(context, const KycPage());
      return true;
    default:
      return false;
  }
}

class _GroupHeader extends StatelessWidget {
  final String label;

  const _GroupHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 12, 3, 7),
      child: Text(
        tr(label),
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: Theme.of(context).brightness == Brightness.dark
              ? ReaColors.textSubtle
              : ReaColors.textSubtle,
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final Json notification;
  final bool isDark;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = notificationUnread(notification);
    final title = safeCurrencyMessage(
      notification['title'] ?? tr('Notification'),
    );
    final body = safeCurrencyMessage(notification['body'] ?? '');
    final target = '${notification['target'] ?? ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: unread
            ? (isDark ? const Color(0xFF2A2412) : const Color(0xFFFFFAE5))
            : (isDark ? ReaColors.darkCard : Colors.white),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: unread
                    ? ReaColors.yellow.withValues(alpha: 0.48)
                    : (isDark
                          ? ReaColors.darkBorder
                          : _NotificationsPageState._hairline),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(
                      alpha: unread ? 0.2 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    _icon(target),
                    size: 19,
                    color: isDark
                        ? ReaColors.yellow
                        : _NotificationsPageState._accentInk,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 14,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                height: 1.25,
                                color: isDark
                                    ? ReaColors.white
                                    : ReaColors.black,
                              ),
                            ),
                          ),
                          if (unread)
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(top: 5, left: 6),
                              decoration: const BoxDecoration(
                                color: ReaColors.yellow,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            height: 1.4,
                            color: isDark
                                ? ReaColors.darkTextSoft
                                : const Color(0xFF4B5563),
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      Text(
                        _relativeTime(notification['created_at']),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: isDark
                              ? ReaColors.textSubtle
                              : ReaColors.textSubtle,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _icon(String target) => switch (target) {
    'order' => Icons.receipt_long_outlined,
    'reviews' => Icons.star_outline_rounded,
    'kyc' => Icons.verified_user_outlined,
    'profile' => Icons.person_outline_rounded,
    'offer' => Icons.bolt_rounded,
    'dispute' => Icons.flag_outlined,
    _ => Icons.notifications_none_rounded,
  };

  String _relativeTime(dynamic rawDate) {
    final date = DateTime.tryParse('$rawDate')?.toUtc();
    if (date == null) return '';
    final now = DateTime.now().toUtc();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return tr('À l’instant');
    if (diff.inMinutes < 60) {
      return '${tr('Il y a')} ${diff.inMinutes} min';
    }
    if (diff.inHours < 24) {
      return '${tr('Il y a')} ${diff.inHours} h';
    }
    return displayDate(rawDate);
  }
}

class _EmptyNotifications extends StatelessWidget {
  final bool isDark;
  final bool unreadOnly;
  final VoidCallback onShowAll;
  final Future<void> Function() onRefresh;

  const _EmptyNotifications({
    required this.isDark,
    required this.unreadOnly,
    required this.onShowAll,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                unreadOnly
                    ? Icons.done_all_rounded
                    : Icons.notifications_none_rounded,
                size: 31,
                color: isDark ? ReaColors.yellow : ReaColors.black,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              tr(
                unreadOnly
                    ? 'Aucune notification non lue'
                    : 'Aucune notification pour le moment',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tr(
                unreadOnly ? 'Vous avez lu toutes vos alertes.' : 'Les nouvelles de vos commandes et de votre compte apparaîtront ici.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: unreadOnly
                  ? onShowAll
                  : () {
                      onRefresh();
                    },
              icon: Icon(
                unreadOnly ? Icons.list_alt_rounded : Icons.refresh_rounded,
                size: 17,
              ),
              label: Text(
                tr(unreadOnly ? 'Afficher toutes les alertes' : 'Actualiser'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
