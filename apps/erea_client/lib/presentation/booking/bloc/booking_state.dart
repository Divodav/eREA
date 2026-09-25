import 'package:equatable/equatable.dart';
import '../../../domain/entities/service_entity.dart';
import '../../../domain/entities/provider_entity.dart';

enum BookingStep { service, mode, date, time, address, summary }

class BookingDraft extends Equatable {
  final ProviderEntity? provider;
  final ServiceEntity? service;
  final String? mode; // at_provider | at_home
  final DateTime? date;
  final String? timeSlot;
  final String? clientAddress;
  final double travelFee;

  const BookingDraft({
    this.provider,
    this.service,
    this.mode,
    this.date,
    this.timeSlot,
    this.clientAddress,
    this.travelFee = 0.0,
  });

  BookingDraft copyWith({
    ProviderEntity? provider,
    ServiceEntity? service,
    String? mode,
    DateTime? date,
    String? timeSlot,
    String? clientAddress,
    double? travelFee,
  }) =>
      BookingDraft(
        provider: provider ?? this.provider,
        service: service ?? this.service,
        mode: mode ?? this.mode,
        date: date ?? this.date,
        timeSlot: timeSlot ?? this.timeSlot,
        clientAddress: clientAddress ?? this.clientAddress,
        travelFee: travelFee ?? this.travelFee,
      );

  double get totalAmount => (service?.price ?? 0) + travelFee;

  bool get canProceedFromService => service != null;
  bool get canProceedFromMode => mode != null;
  bool get canProceedFromDate => date != null;
  bool get canProceedFromTime => timeSlot != null;
  bool get canProceedFromAddress =>
      mode == 'at_provider' ||
      (clientAddress != null && clientAddress!.isNotEmpty);

  @override
  List<Object?> get props =>
      [provider, service, mode, date, timeSlot, clientAddress, travelFee];
}

abstract class BookingFlowState extends Equatable {
  const BookingFlowState();
  @override
  List<Object?> get props => [];
}

class BookingFlowInitial extends BookingFlowState {
  const BookingFlowInitial();
}

class BookingFlowLoading extends BookingFlowState {
  const BookingFlowLoading();
}

class BookingFlowActive extends BookingFlowState {
  final BookingStep currentStep;
  final BookingDraft draft;
  final List<String> availableSlots;
  final bool isSubmitting;

  const BookingFlowActive({
    this.currentStep = BookingStep.service,
    this.draft = const BookingDraft(),
    this.availableSlots = const [],
    this.isSubmitting = false,
  });

  BookingFlowActive copyWith({
    BookingStep? currentStep,
    BookingDraft? draft,
    List<String>? availableSlots,
    bool? isSubmitting,
  }) =>
      BookingFlowActive(
        currentStep: currentStep ?? this.currentStep,
        draft: draft ?? this.draft,
        availableSlots: availableSlots ?? this.availableSlots,
        isSubmitting: isSubmitting ?? this.isSubmitting,
      );

  @override
  List<Object?> get props =>
      [currentStep, draft, availableSlots, isSubmitting];
}

class BookingFlowConfirmed extends BookingFlowState {
  final String bookingId;
  const BookingFlowConfirmed(this.bookingId);
  @override
  List<Object?> get props => [bookingId];
}

class BookingFlowError extends BookingFlowState {
  final String message;
  const BookingFlowError(this.message);
  @override
  List<Object?> get props => [message];
}
