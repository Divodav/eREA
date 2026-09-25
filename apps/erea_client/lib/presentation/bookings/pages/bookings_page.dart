import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/booking_status_badge.dart';
import 'package:erea_models/erea_models.dart';
import '../../../core/router/app_router.dart';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Mock bookings — TODO: charger depuis Supabase
  List<BookingEntity> get _activeBookings => [
        BookingEntity(
          id: 'b1',
          clientId: 'c1',
          providerId: 'p1',
          serviceId: 's1',
          status: BookingStatus.confirmed,
          scheduledAt: DateTime.now().add(const Duration(days: 1, hours: 3)),
          mode: 'at_home',
          clientAddress: '12 Av. Kasa-Vubu',
          servicePrice: 10,
          travelFee: 2,
          totalAmount: 12,
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        BookingEntity(
          id: 'b2',
          clientId: 'c1',
          providerId: 'p2',
          serviceId: 's2',
          status: BookingStatus.pending,
          scheduledAt: DateTime.now().add(const Duration(days: 3)),
          mode: 'at_provider',
          servicePrice: 15,
          totalAmount: 15,
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ];

  List<BookingEntity> get _pastBookings => [
        BookingEntity(
          id: 'b3',
          clientId: 'c1',
          providerId: 'p1',
          serviceId: 's3',
          status: BookingStatus.done,
          scheduledAt: DateTime.now().subtract(const Duration(days: 5)),
          mode: 'at_provider',
          servicePrice: 10,
          totalAmount: 10,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
        BookingEntity(
          id: 'b4',
          clientId: 'c1',
          providerId: 'p3',
          serviceId: 's4',
          status: BookingStatus.done,
          scheduledAt: DateTime.now().subtract(const Duration(days: 12)),
          mode: 'at_home',
          servicePrice: 20,
          travelFee: 2,
          totalAmount: 22,
          createdAt: DateTime.now().subtract(const Duration(days: 13)),
        ),
      ];

  List<BookingEntity> get _cancelledBookings => [
        BookingEntity(
          id: 'b5',
          clientId: 'c1',
          providerId: 'p2',
          serviceId: 's1',
          status: BookingStatus.cancelledByClient,
          scheduledAt: DateTime.now().subtract(const Duration(days: 2)),
          mode: 'at_provider',
          servicePrice: 10,
          totalAmount: 10,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      appBar: AppBar(
        title: const Text('Mes réservations'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: ReaColors.black,
          unselectedLabelColor: const Color(0xFF9CA3AF),
          indicatorColor: ReaColors.yellow,
          indicatorWeight: 3,
          labelStyle: ReaTextStyles.labelLarge,
          tabs: const [
            Tab(text: 'En cours'),
            Tab(text: 'Passées'),
            Tab(text: 'Annulées'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BookingsList(
              bookings: _activeBookings,
              emptyMessage: 'Aucune réservation en cours'),
          _BookingsList(
              bookings: _pastBookings,
              emptyMessage: 'Aucune prestation passée'),
          _BookingsList(
              bookings: _cancelledBookings,
              emptyMessage: 'Aucune réservation annulée'),
        ],
      ),
    );
  }
}

class _BookingsList extends StatelessWidget {
  final List<BookingEntity> bookings;
  final String emptyMessage;
  const _BookingsList({required this.bookings, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📅', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(emptyMessage,
                style: ReaTextStyles.bodyMedium
                    .copyWith(color: const Color(0xFF9CA3AF))),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => context.go(AppRoutes.search),
              child: const Text('Trouver un prestataire'),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      itemBuilder: (context, i) => _BookingCard(booking: bookings[i]),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingEntity booking;
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final isUpcoming = booking.status == BookingStatus.confirmed ||
        booking.status == BookingStatus.accepted ||
        booking.status == BookingStatus.pending;
    final isDone = booking.status == BookingStatus.done;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReaColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: ReaColors.grey,
                child: Text('KB', style: ReaTextStyles.bodySmall),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kevin Barber', style: ReaTextStyles.labelLarge),
                    Text('Réf : ${booking.id}', style: ReaTextStyles.caption),
                  ],
                ),
              ),
              BookingStatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          // Détails
          Row(
            children: [
              _DetailChip(
                icon: Icons.calendar_today_rounded,
                label:
                    '${booking.scheduledAt.day}/${booking.scheduledAt.month}/${booking.scheduledAt.year}',
              ),
              const SizedBox(width: 8),
              _DetailChip(
                icon: Icons.access_time_rounded,
                label:
                    '${booking.scheduledAt.hour.toString().padLeft(2, '0')}:${booking.scheduledAt.minute.toString().padLeft(2, '0')}',
              ),
              const SizedBox(width: 8),
              _DetailChip(
                icon: booking.mode == 'at_home'
                    ? Icons.home_rounded
                    : Icons.store_rounded,
                label: booking.mode == 'at_home' ? 'Domicile' : 'Sur place',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total : ${booking.totalAmount.toStringAsFixed(0)} \$',
                style: ReaTextStyles.labelLarge,
              ),
              if (isUpcoming)
                OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: Size.zero,
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  child: Text('Annuler',
                      style: ReaTextStyles.bodySmall
                          .copyWith(color: const Color(0xFF6B7280))),
                ),
              if (isDone)
                ElevatedButton(
                  onPressed: () => _showReviewSheet(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ReaColors.yellow,
                    foregroundColor: ReaColors.black,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    minimumSize: Size.zero,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text('Évaluer',
                      style: ReaTextStyles.bodySmall
                          .copyWith(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReviewSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReviewSheet(bookingId: booking.id),
    );
  }
}

class _DetailChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _DetailChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ReaColors.grey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF6B7280)),
          const SizedBox(width: 4),
          Text(label, style: ReaTextStyles.caption),
        ],
      ),
    );
  }
}

// ── PHASE 9 — BOTTOM SHEET ÉVALUATION ────────────────────────────────────────

class _ReviewSheet extends StatefulWidget {
  final String bookingId;
  const _ReviewSheet({required this.bookingId});

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  double _rating = 0;
  final _commentCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) return;
    setState(() => _isSubmitting = true);
    // TODO: POST /reviews via Supabase
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 16,
      ),
      decoration: const BoxDecoration(
        color: ReaColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Évaluer la prestation', style: ReaTextStyles.h3),
          const SizedBox(height: 8),
          Text(
            'Comment s\'est passée votre expérience ?',
            style: ReaTextStyles.bodySmall
                .copyWith(color: const Color(0xFF6B7280)),
          ),
          const SizedBox(height: 24),
          // Étoiles
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = (i + 1).toDouble();
              return GestureDetector(
                onTap: () => setState(() => _rating = star),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    star <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: ReaColors.yellow,
                    size: 40,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Laissez un commentaire (optionnel)',
              hintStyle: ReaTextStyles.bodySmall
                  .copyWith(color: const Color(0xFF9CA3AF)),
              filled: true,
              fillColor: ReaColors.grey,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _rating > 0 && !_isSubmitting ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: ReaColors.yellow,
                foregroundColor: ReaColors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: ReaColors.black),
                    )
                  : const Text('Envoyer mon avis',
                      style: ReaTextStyles.labelLarge),
            ),
          ),
        ],
      ),
    );
  }
}
