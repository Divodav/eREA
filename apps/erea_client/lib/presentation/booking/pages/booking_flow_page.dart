import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/rea_button.dart';
import '../../../core/widgets/rea_text_field.dart';
import '../../../core/router/app_router.dart';
import '../bloc/booking_cubit.dart';
import '../bloc/booking_state.dart';

class BookingFlowPage extends StatelessWidget {
  final String providerId;
  final String serviceId;
  const BookingFlowPage({
    super.key,
    required this.providerId,
    required this.serviceId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BookingCubit()..initialize(providerId, serviceId),
      child: const _BookingFlowView(),
    );
  }
}

// ── VUE PRINCIPALE ────────────────────────────────────────────────────────────

class _BookingFlowView extends StatelessWidget {
  const _BookingFlowView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingCubit, BookingFlowState>(
      listener: (context, state) {
        if (state is BookingFlowConfirmed) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => _BookingConfirmedPage(bookingId: state.bookingId),
            ),
          );
        }
        if (state is BookingFlowError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: ReaColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is BookingFlowLoading) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(color: ReaColors.yellow)),
          );
        }
        if (state is! BookingFlowActive) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return Scaffold(
          backgroundColor: ReaColors.grey,
          appBar: AppBar(
            title: Text(_stepTitle(state.currentStep)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: () {
                if (state.currentStep == BookingStep.service) {
                  context.pop();
                } else {
                  context.read<BookingCubit>().goToPreviousStep();
                }
              },
            ),
          ),
          body: Column(
            children: [
              _StepIndicator(currentStep: state.currentStep),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildStepContent(context, state),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(state: state),
        );
      },
    );
  }

  String _stepTitle(BookingStep step) {
    switch (step) {
      case BookingStep.service:
        return 'Choisir le service';
      case BookingStep.mode:
        return 'Mode de prestation';
      case BookingStep.date:
        return 'Choisir la date';
      case BookingStep.time:
        return 'Choisir l\'heure';
      case BookingStep.address:
        return 'Adresse';
      case BookingStep.summary:
        return 'Récapitulatif';
    }
  }

  Widget _buildStepContent(BuildContext context, BookingFlowActive state) {
    switch (state.currentStep) {
      case BookingStep.service:
        return _ServiceStep(state: state);
      case BookingStep.mode:
        return _ModeStep(state: state);
      case BookingStep.date:
        return _DateStep(state: state);
      case BookingStep.time:
        return _TimeStep(state: state);
      case BookingStep.address:
        return _AddressStep(state: state);
      case BookingStep.summary:
        return _SummaryStep(state: state);
    }
  }
}

// ── STEPPER ───────────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  final BookingStep currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    const steps = BookingStep.values;
    final currentIdx = steps.indexOf(currentStep);
    return Container(
      color: ReaColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final stepIdx = i ~/ 2;
            return Expanded(
              child: Container(
                height: 2,
                color: stepIdx < currentIdx
                    ? ReaColors.yellow
                    : const Color(0xFFE5E7EB),
              ),
            );
          }
          final stepIdx = i ~/ 2;
          final isDone = stepIdx < currentIdx;
          final isActive = stepIdx == currentIdx;
          return Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isDone
                  ? ReaColors.yellow
                  : isActive
                      ? ReaColors.black
                      : const Color(0xFFE5E7EB),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: isDone
                  ? const Icon(Icons.check_rounded,
                      color: ReaColors.black, size: 14)
                  : Text('${stepIdx + 1}',
                      style: ReaTextStyles.caption.copyWith(
                        color: isActive
                            ? ReaColors.white
                            : const Color(0xFF9CA3AF),
                        fontWeight: FontWeight.w700,
                      )),
            ),
          );
        }),
      ),
    );
  }
}

// ── ÉTAPE 1 — SERVICE ─────────────────────────────────────────────────────────

class _ServiceStep extends StatelessWidget {
  final BookingFlowActive state;
  const _ServiceStep({required this.state});

  @override
  Widget build(BuildContext context) {
    final service = state.draft.service;
    if (service == null) {
      return const Center(
          child: CircularProgressIndicator(color: ReaColors.yellow));
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: ReaColors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Service sélectionné', style: ReaTextStyles.h4),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ReaColors.grey,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ReaColors.yellow, width: 2),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: ReaColors.yellow, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service.name, style: ReaTextStyles.labelLarge),
                      Text(service.formattedDuration,
                          style: ReaTextStyles.bodySmall),
                    ],
                  ),
                ),
                Text('${service.price.toStringAsFixed(0)} \$',
                    style: ReaTextStyles.h4),
              ],
            ),
          ),
          if (state.draft.provider != null) ...[
            const SizedBox(height: 12),
            Text(
              'Prestataire : ${state.draft.provider!.fullName}',
              style: ReaTextStyles.bodySmall
                  .copyWith(color: const Color(0xFF6B7280)),
            ),
          ],
        ],
      ),
    );
  }
}

// ── ÉTAPE 2 — MODE ────────────────────────────────────────────────────────────

class _ModeStep extends StatelessWidget {
  final BookingFlowActive state;
  const _ModeStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ModeCard(
          icon: Icons.store_rounded,
          title: 'Chez le prestataire',
          subtitle: 'Je me déplace au salon',
          value: 'at_provider',
          selectedValue: state.draft.mode,
          fee: 0,
          onTap: () => context.read<BookingCubit>().selectMode('at_provider'),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          icon: Icons.home_rounded,
          title: 'À domicile',
          subtitle: 'Le prestataire se déplace chez moi',
          value: 'at_home',
          selectedValue: state.draft.mode,
          fee: 2.0,
          onTap: () => context.read<BookingCubit>().selectMode('at_home'),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String? selectedValue;
  final double fee;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.selectedValue,
    required this.fee,
    required this.onTap,
  });

  bool get isSelected => selectedValue == value;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ReaColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? ReaColors.yellow : const Color(0xFFE5E7EB),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: ReaColors.yellow.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? ReaColors.yellow.withValues(alpha: 0.15)
                    : ReaColors.grey,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  color: isSelected ? ReaColors.black : const Color(0xFF6B7280),
                  size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ReaTextStyles.labelLarge),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: ReaTextStyles.bodySmall
                          .copyWith(color: const Color(0xFF6B7280))),
                  if (fee > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Frais de déplacement : +${fee.toStringAsFixed(0)} \$',
                      style: ReaTextStyles.caption
                          .copyWith(color: const Color(0xFF9CA3AF)),
                    ),
                  ],
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded,
                  color: ReaColors.yellow, size: 24),
          ],
        ),
      ),
    );
  }
}

// ── ÉTAPE 3 — DATE ────────────────────────────────────────────────────────────

class _DateStep extends StatelessWidget {
  final BookingFlowActive state;
  const _DateStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: ReaColors.white, borderRadius: BorderRadius.circular(16)),
      child: TableCalendar(
        firstDay: DateTime.now(),
        lastDay: DateTime.now().add(const Duration(days: 60)),
        focusedDay: state.draft.date ?? DateTime.now(),
        selectedDayPredicate: (day) =>
            state.draft.date != null &&
            day.year == state.draft.date!.year &&
            day.month == state.draft.date!.month &&
            day.day == state.draft.date!.day,
        onDaySelected: (selected, _) =>
            context.read<BookingCubit>().selectDate(selected),
        calendarStyle: CalendarStyle(
          selectedDecoration: const BoxDecoration(
              color: ReaColors.yellow, shape: BoxShape.circle),
          selectedTextStyle:
              ReaTextStyles.bodySmall.copyWith(color: ReaColors.black),
          todayDecoration: BoxDecoration(
            color: ReaColors.black.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          todayTextStyle:
              ReaTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700),
        ),
        headerStyle: const HeaderStyle(
          titleTextStyle: ReaTextStyles.labelLarge,
          formatButtonVisible: false,
          leftChevronIcon: Icon(Icons.chevron_left_rounded),
          rightChevronIcon: Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

// ── ÉTAPE 4 — HEURE ───────────────────────────────────────────────────────────

class _TimeStep extends StatelessWidget {
  final BookingFlowActive state;
  const _TimeStep({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.availableSlots.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: ReaColors.yellow));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Créneaux disponibles', style: ReaTextStyles.h4),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2,
          ),
          itemCount: state.availableSlots.length,
          itemBuilder: (context, i) {
            final slot = state.availableSlots[i];
            final isSelected = state.draft.timeSlot == slot;
            return GestureDetector(
              onTap: () => context.read<BookingCubit>().selectTimeSlot(slot),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isSelected ? ReaColors.black : ReaColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        isSelected ? ReaColors.black : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Center(
                  child: Text(slot,
                      style: ReaTextStyles.bodySmall.copyWith(
                        color: isSelected ? ReaColors.white : ReaColors.black,
                        fontWeight: FontWeight.w600,
                      )),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ── ÉTAPE 5 — ADRESSE ─────────────────────────────────────────────────────────

class _AddressStep extends StatelessWidget {
  final BookingFlowActive state;
  const _AddressStep({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Votre adresse', style: ReaTextStyles.h4),
        const SizedBox(height: 8),
        Text(
          'Le prestataire se déplacera à cette adresse.',
          style:
              ReaTextStyles.bodySmall.copyWith(color: const Color(0xFF6B7280)),
        ),
        const SizedBox(height: 20),
        ReaTextField(
          label: 'Adresse complète',
          hint: 'Ex : 12 Avenue Kasa-Vubu, Kinshasa',
          keyboardType: TextInputType.streetAddress,
          onChanged: (v) => context.read<BookingCubit>().setClientAddress(v),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ReaColors.yellow.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: ReaColors.black, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Vérifiez que vous êtes bien dans la zone de déplacement du prestataire.',
                  style: ReaTextStyles.caption.copyWith(color: ReaColors.black),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── ÉTAPE 6 — RÉSUMÉ ──────────────────────────────────────────────────────────

class _SummaryStep extends StatelessWidget {
  final BookingFlowActive state;
  const _SummaryStep({required this.state});

  @override
  Widget build(BuildContext context) {
    final draft = state.draft;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: ReaColors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Récapitulatif', style: ReaTextStyles.h4),
          const SizedBox(height: 20),
          _SummaryRow('Service', draft.service?.name ?? '-'),
          _SummaryRow('Prestataire', draft.provider?.fullName ?? '-'),
          _SummaryRow(
            'Mode',
            draft.mode == 'at_home' ? 'À domicile' : 'Chez le prestataire',
          ),
          if (draft.date != null)
            _SummaryRow(
              'Date',
              '${draft.date!.day}/${draft.date!.month}/${draft.date!.year}',
            ),
          if (draft.timeSlot != null) _SummaryRow('Heure', draft.timeSlot!),
          if (draft.clientAddress != null && draft.clientAddress!.isNotEmpty)
            _SummaryRow('Adresse', draft.clientAddress!),
          const Divider(height: 32),
          _SummaryRow(
            'Prestation',
            '${draft.service?.price.toStringAsFixed(0) ?? "0"} \$',
          ),
          if (draft.travelFee > 0)
            _SummaryRow(
              'Frais déplacement',
              '+${draft.travelFee.toStringAsFixed(0)} \$',
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ReaColors.yellow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: ReaTextStyles.h4),
                Text('${draft.totalAmount.toStringAsFixed(0)} \$',
                    style: ReaTextStyles.h3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: ReaTextStyles.bodySmall
                    .copyWith(color: const Color(0xFF9CA3AF))),
          ),
          Expanded(
            child: Text(value,
                style: ReaTextStyles.bodySmall
                    .copyWith(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

// ── BOUTON BAS ────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final BookingFlowActive state;
  const _BottomBar({required this.state});

  bool get _canProceed {
    switch (state.currentStep) {
      case BookingStep.service:
        return state.draft.canProceedFromService;
      case BookingStep.mode:
        return state.draft.canProceedFromMode;
      case BookingStep.date:
        return state.draft.canProceedFromDate;
      case BookingStep.time:
        return state.draft.canProceedFromTime;
      case BookingStep.address:
        return state.draft.canProceedFromAddress;
      case BookingStep.summary:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSummary = state.currentStep == BookingStep.summary;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: const BoxDecoration(
        color: ReaColors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: ReaButton(
        text: isSummary ? 'Confirmer et payer' : 'Continuer',
        isLoading: state.isSubmitting,
        onPressed: _canProceed
            ? () {
                if (isSummary) {
                  context.read<BookingCubit>().confirmBooking();
                } else {
                  context.read<BookingCubit>().goToNextStep();
                }
              }
            : null,
      ),
    );
  }
}

// ── PAGE CONFIRMATION ─────────────────────────────────────────────────────────

class _BookingConfirmedPage extends StatelessWidget {
  final String bookingId;
  const _BookingConfirmedPage({required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                    color: ReaColors.yellow, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded,
                    size: 56, color: ReaColors.black),
              ),
              const SizedBox(height: 32),
              const Text('Réservation confirmée !',
                  style: ReaTextStyles.h2, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'Votre réservation a été enregistrée.\nLe prestataire a été notifié.',
                style: ReaTextStyles.bodyMedium
                    .copyWith(color: const Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('Réf : $bookingId', style: ReaTextStyles.caption),
              const SizedBox(height: 40),
              ReaButton(
                text: 'Voir mes réservations',
                onPressed: () => context.go(AppRoutes.bookings),
              ),
              const SizedBox(height: 12),
              ReaButton(
                text: 'Retour à l\'accueil',
                style: ReaButtonStyle.secondary,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
