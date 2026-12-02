/// Moyens de paiement / réseaux supportés par EliP.
enum PaymentNetwork { mtn, moov, celtis, wave, card }

extension PaymentNetworkX on PaymentNetwork {
  String get label => switch (this) {
        PaymentNetwork.mtn => 'MTN MoMo',
        PaymentNetwork.moov => 'Moov Money',
        PaymentNetwork.celtis => 'Celtis',
        PaymentNetwork.wave => 'Wave',
        PaymentNetwork.card => 'Carte bancaire',
      };

  String get shortLabel => switch (this) {
        PaymentNetwork.mtn => 'MTN',
        PaymentNetwork.moov => 'Moov',
        PaymentNetwork.celtis => 'Celtis',
        PaymentNetwork.wave => 'Wave',
        PaymentNetwork.card => 'Carte',
      };

  /// Clé utilisée pour les préférences / la base de données.
  String get key => name;

  bool get isCard => this == PaymentNetwork.card;

  static PaymentNetwork fromKey(String? value) {
    return PaymentNetwork.values.firstWhere(
      (PaymentNetwork n) => n.name == value,
      orElse: () => PaymentNetwork.mtn,
    );
  }
}

enum WalletTxType { gain, referral, bonus, withdrawal, recharge, campaign, adjustment }

extension WalletTxTypeX on WalletTxType {
  String get label => switch (this) {
        WalletTxType.gain => 'Gain de preuve',
        WalletTxType.referral => 'Bonus parrainage',
        WalletTxType.bonus => 'Bonus fidélité',
        WalletTxType.withdrawal => 'Retrait',
        WalletTxType.recharge => 'Recharge',
        WalletTxType.campaign => 'Campagne',
        WalletTxType.adjustment => 'Ajustement',
      };
}

enum WithdrawalStatus { pending, paid, rejected }

extension WithdrawalStatusX on WithdrawalStatus {
  String get label => switch (this) {
        WithdrawalStatus.pending => 'En attente',
        WithdrawalStatus.paid => 'Payé',
        WithdrawalStatus.rejected => 'Rejeté',
      };
}

enum TxStatus { pending, completed, failed }

/// Mouvement du portefeuille (membre ou entreprise).
class WalletTransaction {
  WalletTransaction({
    required this.id,
    required this.label,
    required this.amount,
    required this.type,
    required this.date,
    this.status = TxStatus.completed,
    this.reference = '',
    this.method,
    this.owner = '',
  });

  final String id;
  final String label;
  final double amount;
  final WalletTxType type;
  final DateTime date;
  TxStatus status;
  final String reference;
  final PaymentNetwork? method;

  /// Identifiant du propriétaire du mouvement (membre ou entreprise).
  final String owner;

  bool get isCredit =>
      type == WalletTxType.gain ||
      type == WalletTxType.referral ||
      type == WalletTxType.bonus ||
      type == WalletTxType.recharge ||
      type == WalletTxType.adjustment;
}

/// Demande de retrait d'un membre.
class Withdrawal {
  Withdrawal({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.network,
    required this.account,
    required this.amount,
    required this.fee,
    required this.requestedAt,
    this.status = WithdrawalStatus.pending,
    this.processedAt,
    this.note = '',
  });

  final String id;
  final String memberId;
  final String memberName;
  final PaymentNetwork network;
  final String account;
  final double amount;
  final double fee;
  DateTime? processedAt;
  WithdrawalStatus status;
  String note;

  double get netAmount => amount - fee;
  DateTime requestedAt;
}
