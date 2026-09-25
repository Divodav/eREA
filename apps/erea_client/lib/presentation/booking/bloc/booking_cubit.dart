import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:erea_models/erea_models.dart';
import 'booking_state.dart';

class BookingCubit extends Cubit<BookingFlowState> {
  BookingCubit() : super(const BookingFlowInitial());

  Future<void> initialize(String providerId, String serviceId) async {
    emit(const BookingFlowLoading());
    try {
      final results = await Future.wait([
        _fetchProvider(providerId),
        _fetchService(serviceId),
      ]);
      emit(BookingFlowActive(
        draft: BookingDraft(
          provider: results[0] as ProviderEntity,
          service: results[1] as ServiceEntity,
        ),
        currentStep: BookingStep.service,
      ));
    } catch (e) {
      emit(BookingFlowError(e.toString()));
    }
  }

  void selectService(ServiceEntity service) {
    _update((s) => s.copyWith(draft: s.draft.copyWith(service: service)));
  }

  void selectMode(String mode) {
    _update((s) => s.copyWith(
          draft: s.draft.copyWith(
            mode: mode,
            travelFee: mode == 'at_home' ? 2.0 : 0.0,
          ),
        ));
  }

  Future<void> selectDate(DateTime date) async {
    _update((s) => s.copyWith(
          draft: s.draft.copyWith(date: date, timeSlot: null),
          availableSlots: [],
        ));
    final slots = await _fetchAvailableSlots(date);
    _update((s) => s.copyWith(availableSlots: slots));
  }

  void selectTimeSlot(String slot) {
    _update((s) => s.copyWith(draft: s.draft.copyWith(timeSlot: slot)));
  }

  void setClientAddress(String address) {
    _update((s) => s.copyWith(draft: s.draft.copyWith(clientAddress: address)));
  }

  void goToNextStep() {
    final current = state;
    if (current is! BookingFlowActive) return;
    const steps = BookingStep.values;
    final idx = steps.indexOf(current.currentStep);
    if (idx < steps.length - 1) {
      var nextStep = steps[idx + 1];
      // Sauter l'adresse si mode = chez prestataire
      if (nextStep == BookingStep.address &&
          current.draft.mode == 'at_provider') {
        nextStep = BookingStep.summary;
      }
      emit(current.copyWith(currentStep: nextStep));
    }
  }

  void goToPreviousStep() {
    final current = state;
    if (current is! BookingFlowActive) return;
    const steps = BookingStep.values;
    final idx = steps.indexOf(current.currentStep);
    if (idx > 0) {
      emit(current.copyWith(currentStep: steps[idx - 1]));
    }
  }

  Future<void> confirmBooking() async {
    final current = state;
    if (current is! BookingFlowActive) return;
    emit(current.copyWith(isSubmitting: true));
    try {
      // TODO: POST /bookings via Supabase
      // TODO: Initier paiement Flexpaie via Edge Function
      await Future.delayed(const Duration(seconds: 2));
      final bookingId = 'REA-${DateTime.now().millisecondsSinceEpoch}';
      emit(BookingFlowConfirmed(bookingId));
    } catch (e) {
      emit(current.copyWith(isSubmitting: false));
    }
  }

  void _update(BookingFlowActive Function(BookingFlowActive) fn) {
    final current = state;
    if (current is BookingFlowActive) emit(fn(current));
  }

  // --- Mock data ---
  Future<ProviderEntity> _fetchProvider(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return ProviderEntity(
      id: id,
      firstName: 'Kevin',
      lastName: 'Barber',
      rating: 4.8,
      reviewCount: 142,
      isVerified: true,
      offersHomeService: true,
      categoryIds: ['1'],
    );
  }

  Future<ServiceEntity> _fetchService(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return ServiceEntity(
      id: id,
      providerId: 'p1',
      categoryId: '1',
      name: 'Coupe homme',
      price: 10,
      durationMinutes: 30,
      availableAtHome: true,
    );
  }

  Future<List<String>> _fetchAvailableSlots(DateTime date) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      '09:00',
      '09:30',
      '10:00',
      '10:30',
      '11:00',
      '14:00',
      '14:30',
      '15:00',
      '15:30',
      '16:00',
      '17:00',
    ];
  }
}
