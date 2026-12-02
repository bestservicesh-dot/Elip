import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/editor_info.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ui.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/gradient_header.dart';
import 'support_chat_screen.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const List<List<String>> _faq = [
    [
      'Comment gagner de l’argent avec EliP ?',
      'Téléchargez une affiche dans l’onglet Affiches, publiez-la sur votre statut WhatsApp, Facebook, Instagram, TikTok ou Telegram, puis soumettez une capture d’écran montrant le nombre de vues. Vous gagnez 1,5 FCFA par vue validée.'
    ],
    [
      'Quand mon gain est-il crédité ?',
      'Dès que l’équipe EliP valide votre preuve (24 h maximum). Le montant apparaît immédiatement dans votre portefeuille et dans votre historique.'
    ],
    [
      'Comment fonctionne l’affiche physique ?',
      'Vous retirez l’affiche au siège EliP, vous la collez sur votre véhicule, moto, mur ou boutique, puis vous envoyez 3 photos dans la journée : matin (07h–10h), midi (12h–14h) et soir (17h–20h). 3 preuves validées = 100 FCFA. Si une preuve manque, la journée n’est pas payée.'
    ],
    [
      'Quel est le montant minimum de retrait ?',
      'Le quota est fixé par l’administrateur (5 000 FCFA par défaut). Les frais de retrait sont de 200 FCFA par opération, tous réseaux confondus.'
    ],
    [
      'Pourquoi ma preuve a-t-elle été rejetée ?',
      'Motifs fréquents : capture déjà utilisée (doublon), affiche absente ou illisible, nombre de vues non visible, capture recadrée ou datée d’un autre jour.'
    ],
    [
      'Comment fonctionne le parrainage ?',
      'Partagez votre code ELIP-XXXX : vous recevez 5 % des gains de chaque filleul, crédités automatiquement à chaque validation de preuve.'
    ],
    [
      'Mes données sont-elles protégées ?',
      'Oui. Les pièces d’identité sont chiffrées, les preuves sont conservées 90 jours puis supprimées et aucun numéro n’est partagé avec des tiers.'
    ],
  ];

  Future<void> _openWhatsApp(String number) async {
    final Uri uri = Uri.parse('https://wa.me/${number.replaceAll(RegExp(r'[^0-9]'), '')}');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) showSnack(context, 'Numéro WhatsApp : $number', success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Centre d’aide & support',
            subtitle: 'Réponse en moins de 2 h (7j/7)',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                PrimaryButton(
                  label: 'Chat en direct avec le support',
                  icon: Icons.support_agent_rounded,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SupportChatScreen()),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'WhatsApp',
                        icon: Icons.chat_rounded,
                        variant: ButtonVariant.orange,
                        height: 46,
                        fontSize: 12.5,
                        onPressed: () => _openWhatsApp(data.settings.supportWhatsApp),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Signaler',
                        icon: Icons.flag_rounded,
                        variant: ButtonVariant.ghost,
                        height: 46,
                        fontSize: 12.5,
                        onPressed: () async {
                          final String? motif = await showTextInputSheet(
                            context,
                            title: 'Signaler un problème',
                            hint: 'Décrivez le problème rencontré',
                            confirmLabel: 'Envoyer',
                          );
                          if (motif != null && motif.isNotEmpty && context.mounted) {
                            showSnack(context, 'Signalement transmis au support EliP', success: true);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                SectionHeader(title: 'Questions fréquentes'),
                ..._faq.map(
                  (List<String> item) => AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 10),
                      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                      shape: const Border(),
                      collapsedShape: const Border(),
                      iconColor: AppColors.primary,
                      collapsedIconColor: AppColors.textSecondary,
                      title: Text(
                        item[0],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        ),
                      ),
                      children: [
                        Text(
                          item[1],
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.5,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SectionHeader(title: 'Nous contacter'),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _contact(context, Icons.phone_rounded, 'Téléphone / WhatsApp', EditorInfo.editorPhone),
                      const Divider(height: 16),
                      _contact(context, Icons.alternate_email_rounded, 'Email support', EditorInfo.editorEmail),
                      const Divider(height: 16),
                      _contact(context, Icons.language_rounded, 'Site web', EditorInfo.editorWebsite),
                      const Divider(height: 16),
                      _contact(context, Icons.place_rounded, 'Éditeur / siège', '${EditorInfo.editorFullName} — ${EditorInfo.editorAddress}'),
                      const Divider(height: 16),
                      _contact(context, Icons.schedule_rounded, 'Horaires', EditorInfo.supportHours),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contact(BuildContext context, IconData icon, String label, String value) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 10),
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
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
