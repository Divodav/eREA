import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../repository.dart';

class OrderState extends Equatable {
  final Json? order, location, contact, salon;
  final List<Json> events;
  final String? error;

  const OrderState({
    this.order,
    this.location,
    this.contact,
    this.salon,
    this.events = const [],
    this.error,
  });

  @override
  List<Object?> get props => [order, location, contact, salon, events, error];
}

class OrderController extends Cubit<OrderState> {
  final EreaRepository repository;
  final String id;
  Timer? timer;
  bool loading = false;

  OrderController(this.repository, this.id) : super(const OrderState()) {
    unawaited(load());
    timer = Timer.periodic(const Duration(seconds: 6), (_) => load());
  }

  Future<void> load() async {
    if (loading || isClosed) return;
    loading = true;
    try {
      var o = (await repository.rows(
        'orders',
        field: 'id',
        value: id,
        limit: 1,
      )).first;
      if (o['status'] == 'pending') {
        o = Json.from(
          await repository.rpc('refresh_order', {'p_order': id}) as Map,
        );
      }
      final location = (await repository.rows(
        'order_locations',
        field: 'order_id',
        value: id,
        limit: 1,
      )).firstOrNull;
      final contact =
          ['accepted', 'in_progress', 'completed'].contains(o['status'])
          ? Json.from(
              await repository.rpc('order_contact', {'p_order': id}) as Map,
            )
          : null;
      final salon = o['salon_id'] == null
          ? null
          : (await repository.rows(
              'salons',
              field: 'id',
              value: o['salon_id'],
              limit: 1,
            )).firstOrNull;
      final events = await repository.rows(
        'order_events',
        field: 'order_id',
        value: id,
      );
      if (!isClosed) {
        emit(
          OrderState(
            order: o,
            location: location,
            contact: contact,
            salon: salon,
            events: events,
          ),
        );
      }
    } catch (e) {
      if (!isClosed) {
        emit(
          OrderState(
            order: state.order,
            location: state.location,
            contact: state.contact,
            salon: state.salon,
            events: state.events,
            error: friendlyError(e),
          ),
        );
      }
    } finally {
      loading = false;
    }
  }

  @override
  Future<void> close() async {
    timer?.cancel();
    return super.close();
  }
}
