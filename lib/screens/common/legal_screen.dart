import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';

class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key});

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  static const List<Map<String, String>> _sections = [
    {
      'title': 'Objet de la plateforme',
      'body':
          'EliP met en relation les entreprises souhaitant diffuser leurs affiches et les membres disposant d’un support de diffusion (véhicule, moto, mur, maison, boutique ou réseaux sociaux). EliP agit en qualité d’éditeur et de tiers de confiance pour la mesure des vues et le paiement des gains.'
    },
    {
      'title': 'Conditions financières',
      'body':
          'Les tarifs en vigueur sont affichés dans l’application : facturation entreprise de 3 FCFA par vue validée, rémunération du membre de 1,5 FCFA par vue validée et 100 FCFA par jour pour une affiche physique justifiée par trois preuves. Le quota minimal de retrait et les frais sont modifiables par l’administrateur et affichés avant toute demande.'
    },
    {
      'title': 'Obligations du membre',
      'body':
          'Le membre s’engage à diffuser les affiches de manière loyale, à ne pas utiliser de vues artificielles ou de captures modifiées, et à fournir des preuves authentiques datées du jour. Tout manquement entraîne l’annulation des gains concernés et peut conduire au blocage du compte.'
    },
    {
      'title': 'Obligations de l’entreprise',
      'body':
          'L’entreprise garantit détenir les droits sur les visuels fournis et s’engage à maintenir un solde publicitaire suffisant. Les affiches contraires à la loi, trompeuses ou discriminatoires sont refusées par l’éditeur sans remboursement des frais de traitement.'
    },
    {
      'title': 'Paiement des gains',
      'body':
          'Les retraits sont traités du lundi au samedi, sous 24 h ouvrées, via MTN MoMo, Moov Money, Celtis, Wave ou carte bancaire. Un reçu PDF est généré automatiquement pour chaque opération.'
    },
    {
      'title': 'Modification des conditions',
      'body':
          'EliP peut modifier les présentes conditions à tout moment. Les membres sont informés par notification dans l’application au moins 7 jours avant l’entrée en vigueur des changements tarifaires.'
    },
  ];

  static const List<Map<String, String>> _privacy = [
    {
      'title': 'Données collectées',
      'body':
          'Nom, prénom, numéro de téléphone, ville, photo de pièce d’identité, selfie de vérification, captures d’écran de preuve et coordonnées de paiement. Ces données sont strictement nécessaires à la fourniture du service et à la lutte contre la fraude.'
    },
    {
      'title': 'Utilisation',
      'body':
          'Vos données servent à vérifier votre identité (KYC), calculer vos gains, effectuer vos paiements et vous notifier les nouvelles affiches. Aucune donnée n’est vendue à des tiers.'
    },
    {
      'title': 'Conservation & sécurité',
      'body':
          'Les pièces d’identité sont chiffrées (AES-256) et conservées le temps de la relation contractuelle. Les preuves sont supprimées 90 jours après validation. L’accès aux données est restreint aux administrateurs habilités.'
    },
    {
      'title': 'Vos droits',
      'body':
          'Vous pouvez demander l’accès, la rectification ou la suppression de vos données en écrivant à contact@bestservicesandhouse.site. La suppression du compte entraîne la perte des gains non retirés après 30 jours. Le responsable du traitement est BSH — Best Services and House, éditeur de la plateforme EliP.'
    },
    {
      'title': 'Cookies & traceurs',
      'body':
          'L’application mobile n’utilise pas de cookies publicitaires. Des identifiants techniques anonymes permettent uniquement de mesurer la performance des campagnes.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppDataProvider data = context.watch<AppDataProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conditions & confidentialité'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: TabBar(
            controller: _tabs,
            labelColor: AppColors.primary,
            unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'CGU'),
              Tab(text: 'Confidentialité'),
              Tab(text: 'À propos'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _list(_sections, isDark, 'Conditions générales d’utilisation — v1.0 (2026)'),
          _list(_privacy, isDark, 'Politique de confidentialité — v1.0 (2026)'),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Image.asset('assets/images/logo.png', height: 90),
                    const SizedBox(height: 10),
                    const Text(
                      'EliP — Gagnez en Publiant',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Plateforme publicitaire reliant entreprises, membres diffuseurs et éditeur.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 10),
                    _aboutRow(isDark, 'Version', '${EditorInfo.appVersion} (build 2)'),
                    _aboutRow(isDark, 'Éditeur', EditorInfo.editorFullName),
                    _aboutRow(isDark, 'Téléphone', EditorInfo.editorPhone),
                    _aboutRow(isDark, 'E-mail éditeur', EditorInfo.editorEmail),
                    _aboutRow(isDark, 'Site web', EditorInfo.editorWebsite),
                    _aboutRow(isDark, 'Support', data.settings.supportEmail),
                    _aboutRow(isDark, 'WhatsApp support', data.settings.supportWhatsApp),
                    _aboutRow(isDark, 'Tarif entreprise', '${data.settings.companyRate.toStringAsFixed(0)} FCFA / vue'),
                    _aboutRow(isDark, 'Tarif membre', '${data.settings.memberRate.toStringAsFixed(1)} FCFA / vue'),
                    _aboutRow(isDark, 'Retrait minimum', '${data.settings.minWithdrawal.toStringAsFixed(0)} FCFA'),
                    _aboutRow(isDark, 'Pays couverts', data.settings.countries.take(4).join(', ')),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InfoBanner(
                message:
                    'Application éditée par ${EditorInfo.editorFullName} (${EditorInfo.editorCity}, ${EditorInfo.editorCountry}). '
                    'Contact : ${EditorInfo.editorPhone} · ${EditorInfo.editorEmail} · ${EditorInfo.editorWebsite}. '
                    'Développée avec Flutter — données de démonstration incluses.',
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _aboutRow(bool isDark, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<Map<String, String>> items, bool isDark, String header) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          header,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.orange),
        ),
        const SizedBox(height: 10),
        ...items.map(
          (Map<String, String> s) => AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s['title'] ?? '',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  s['body'] ?? '',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.55,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
