import 'package:flutter/material.dart';
import 'package:erea_models/erea_models.dart';
import 'rea_badge.dart';

class BookingStatusBadge extends StatelessWidget {
  final String status;
  const BookingStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return ReaBadge(
      text: _label,
      style: _style,
    );
  }

  String get _label {
    switch (status) {
      case BookingStatus.pending:
        return 'En attente';
      case BookingStatus.accepted:
        return 'Acceptée';
      case BookingStatus.confirmed:
        return 'Confirmée';
      case BookingStatus.inProgress:
        return 'En cours';
      case BookingStatus.done:
        return 'Terminée';
      case BookingStatus.refused:
        return 'Refusée';
      case BookingStatus.cancelledByClient:
        return 'Annulée';
      case BookingStatus.cancelledByProvider:
        return 'Annulée (pro)';
      case BookingStatus.expired:
        return 'Expirée';
      case BookingStatus.disputed:
        return 'En litige';
      case BookingStatus.refunded:
        return 'Remboursée';
      default:
        return status;
    }
  }

  BadgeStyle get _style {
    switch (status) {
      case BookingStatus.pending:
        return BadgeStyle.neutral;
      case BookingStatus.accepted:
      case BookingStatus.confirmed:
        return BadgeStyle.black;
      case BookingStatus.inProgress:
        return BadgeStyle.yellow;
      case BookingStatus.done:
        return BadgeStyle.success;
      case BookingStatus.refused:
      case BookingStatus.cancelledByClient:
      case BookingStatus.cancelledByProvider:
      case BookingStatus.expired:
      case BookingStatus.disputed:
        return BadgeStyle.error;
      case BookingStatus.refunded:
        return BadgeStyle.warning;
      default:
        return BadgeStyle.neutral;
    }
  }
}
