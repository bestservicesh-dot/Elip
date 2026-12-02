import '../core/config/editor_info.dart';
import 'wallet.dart';

/// Paramètres globaux pilotés par l'admin / éditeur.
class PlatformSettings {
  PlatformSettings({
    this.companyRate = 3,
    this.memberRate = 1.5,
    this.referralRate = 0.05,
    this.commissionRate = 0.5,
    this.minWithdrawal = 5000,
    this.withdrawalFee = 200,
    this.minRecharge = 5000,
    this.physicalDailyRate = 100,
    this.loyaltyBonus = 500,
    this.loyaltyDays = 30,
    this.maxViewsPerProof = 1000,
    this.maxSubmissionsPerDay = 6,
    this.minViewsPerProof = 10,
    this.announcement = "Nouvelles affiches disponibles aujourd'hui : diffusez et gagnez plus !",
    this.announcementEnabled = true,
    this.maintenance = false,
    this.autoValidateProofs = false,
    this.watermarkEnabled = true,
    this.antiFraudEnabled = true,
    this.otpChannel = 'SMS + WhatsApp',
    this.supportWhatsApp = EditorInfo.editorPhone,
    this.supportEmail = EditorInfo.editorEmail,
    List<String>? countries,
    List<PaymentNetwork>? activeNetworks,
  })  : countries = countries ??
            const [
              'Bénin',
              'Togo',
              "Côte d'Ivoire",
              'Burkina Faso',
              'Niger',
              'Sénégal',
              'Mali',
              'Guinée',
            ],
        activeNetworks = activeNetworks ??
            const [
              PaymentNetwork.mtn,
              PaymentNetwork.moov,
              PaymentNetwork.celtis,
              PaymentNetwork.wave,
              PaymentNetwork.card,
            ];

  /// Tarif facturé à l'entreprise (FCFA / vue).
  double companyRate;

  /// Tarif payé au membre (FCFA / vue).
  double memberRate;

  /// Part reversée au parrain (0.05 = 5 %).
  double referralRate;

  /// Commission éditeur (0.5 = 50 % du différentiel).
  double commissionRate;

  double minWithdrawal;
  double withdrawalFee;
  double minRecharge;
  double physicalDailyRate;
  double loyaltyBonus;
  int loyaltyDays;
  int maxViewsPerProof;
  int maxSubmissionsPerDay;
  int minViewsPerProof;
  String announcement;
  bool announcementEnabled;
  bool maintenance;
  bool autoValidateProofs;
  bool watermarkEnabled;
  bool antiFraudEnabled;
  String otpChannel;
  String supportWhatsApp;
  String supportEmail;
  List<String> countries;
  List<PaymentNetwork> activeNetworks;

  double get marginPerView => companyRate - memberRate;
}
