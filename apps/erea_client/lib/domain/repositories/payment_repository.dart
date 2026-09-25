/// Interface abstraite du service de paiement.
/// Permet de changer de prestataire sans toucher au reste de l'app.
abstract class PaymentRepository {
  /// Initie un paiement et retourne l'URL de paiement Flexpaie
  Future<PaymentInitResult> initPayment({
    required String bookingId,
    required double amount,
    required String currency,
    required String description,
    required String clientEmail,
    required String clientPhone,
  });

  /// Vérifie le statut d'une transaction
  Future<PaymentStatus> checkStatus(String transactionId);

  /// Rembourse une transaction
  Future<bool> refund(String transactionId);
}

class PaymentInitResult {
  final String transactionId;
  final String paymentUrl;
  final String status;

  const PaymentInitResult({
    required this.transactionId,
    required this.paymentUrl,
    required this.status,
  });
}

class PaymentStatus {
  final String transactionId;
  final String status; // pending | completed | failed | refunded
  final double amount;
  final DateTime updatedAt;

  const PaymentStatus({
    required this.transactionId,
    required this.status,
    required this.amount,
    required this.updatedAt,
  });

  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
  bool get isPending => status == 'pending';
}
