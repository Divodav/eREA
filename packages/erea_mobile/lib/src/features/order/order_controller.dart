import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  Timer? _locationTimer;
  Timer? _refreshDebounce;
  bool _locationLoading = false;
  RealtimeChannel? _channel;
  bool loading = false;
  bool _refreshAfterLoad = false;

  OrderController(this.repository, this.id) : super(const OrderState()) {
    _channel = repository.db
        .channel('order-view:$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: id,
          ),
          callback: (_) => _scheduleRealtimeLoad(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'order_locations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'order_id',
            value: id,
          ),
          // Positions : appliquées telles quelles, sans recharger la commande
          // (une mise à jour toutes les 2-3 s pendant le trajet).
          callback: _applyLocationChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'order_events',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'order_id',
            value: id,
          ),
          callback: (_) => _scheduleRealtimeLoad(),
        )
        .subscribe();
    unawaited(load());
    timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(load()),
    );
    // Filet de sécurité si le temps réel décroche : positions seules.
    _locationTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => unawaited(refreshLocation()),
    );
  }

  bool get _tracking =>
      ['accepted', 'in_progress'].contains(state.order?['status']);

  void _applyLocationChange(PostgresChangePayload payload) {
    final row = payload.newRecord;
    if (isClosed || row.isEmpty || '${row['order_id']}' != id) return;
    _emitLocation(Json.from({...?state.location, ...row}));
  }

  /// Relit uniquement la ligne de positions de la commande.
  Future<void> refreshLocation() async {
    if (!_tracking || _locationLoading || loading || isClosed) return;
    _locationLoading = true;
    try {
      final rows = await repository.rows(
        'order_locations',
        field: 'order_id',
        value: id,
        limit: 1,
      );
      final row = rows.firstOrNull;
      if (row != null) _emitLocation(row);
    } catch (_) {
      // Le prochain relevé ou rechargement complet réessaie.
    } finally {
      _locationLoading = false;
    }
  }

  void _emitLocation(Json location) {
    if (isClosed) return;
    emit(
      OrderState(
        order: state.order,
        location: location,
        contact: state.contact,
        salon: state.salon,
        events: state.events,
        error: state.error,
      ),
    );
  }

  void _scheduleRealtimeLoad() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 250), () {
      if (loading) {
        _refreshAfterLoad = true;
      } else {
        unawaited(load());
      }
    });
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
      final details = await Future.wait<dynamic>([
        repository.rows(
          'order_locations',
          field: 'order_id',
          value: id,
          limit: 1,
        ),
        if (['accepted', 'in_progress', 'completed'].contains(o['status']))
          repository.rpc('order_contact', {'p_order': id})
        else
          Future<dynamic>.value(null),
        if (o['salon_id'] != null)
          repository.rows('salons', field: 'id', value: o['salon_id'], limit: 1)
        else
          Future.value(<Json>[]),
        repository.rows('order_events', field: 'order_id', value: id),
      ]);
      final location = (details[0] as List<Json>).firstOrNull;
      final contact = details[1] == null ? null : Json.from(details[1] as Map);
      final salon = (details[2] as List<Json>).firstOrNull;
      final events = List<Json>.from(details[3] as List);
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
      if (_refreshAfterLoad && !isClosed) {
        _refreshAfterLoad = false;
        unawaited(load());
      }
    }
  }

  @override
  Future<void> close() async {
    timer?.cancel();
    _locationTimer?.cancel();
    _refreshDebounce?.cancel();
    final channel = _channel;
    _channel = null;
    if (channel != null) await repository.db.removeChannel(channel);
    return super.close();
  }
}
