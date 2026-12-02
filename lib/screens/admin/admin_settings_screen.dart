import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/editor_info.dart';
import '../../core/config/env.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/ui.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../providers/app_state_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import 'admin_finance_screen.dart';
import 'poster_publish_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late final TextEditingController _announcement;
  late final TextEditingController _whatsapp;
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    final AppDataProvider data = context.read<AppDataProvider>();
    _announcement = TextEditingController(text: data.settings.announcement);
    _whatsapp = TextEditingController(text: data.settings.supportWhatsApp);
    _email = TextEditingController(text: data.settings.supportEmail);
  }

  @override
  void dispose() {
    _announcement.dispose();
    _whatsapp.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final AppStateProvider state = context.watch<AppStateProvider>();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Paramètres')),
        actions: [
          IconButton(
            onPressed: () async {
              final bool ok = await showConfirmDialog(
                context,
                title: context.tr('Déconnexion'),
                message: 'Quitter l’espace administrateur ?',
                confirmLabel: 'Se déconnecter',
                danger: true,
              );
              if (ok) await data.logout();
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            gradient: AppColors.brandGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Console administrateur',
                      style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Paramètres globaux, tarification, anti-fraude et publication des affiches.',
                  style: TextStyle(color: alpha(Colors.white, 0.85), fontSize: 10.5, height: 1.4),
                ),
              ],
            ),
          ),
          SectionHeader(title: 'Gestion'),
          Row(
            children: [
              Expanded(
                child: _tile(
                  isDark,
                  Icons.account_balance_wallet_rounded,
                  context.tr('Finances'),
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdminFinanceScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  isDark,
                  Icons.publish_rounded,
                  'Publication du jour',
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const PosterPublishScreen()),
                  ),
                ),
              ),
            ],
          ),
          SectionHeader(title: context.tr('Bannière d’annonce')),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                AppTextField(
                  label: 'Message affiché aux membres',
                  controller: _announcement,
                  icon: Icons.campaign_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Afficher la bannière', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  value: data.settings.announcementEnabled,
                  onChanged: (bool v) {
                    data.settings.announcementEnabled = v;
                    data.saveSettings();
                  },
                ),
              ],
            ),
          ),
          SectionHeader(title: context.tr('Système anti-fraude')),
          AppCard(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                SwitchListTile(
                  dense: true,
                  title: const Text('Filigrane unique par membre', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Code ELIP-MEMBRE-AFFICHE injecté dans chaque téléchargement', style: TextStyle(fontSize: 10)),
                  value: data.settings.watermarkEnabled,
                  onChanged: (bool v) {
                    data.settings.watermarkEnabled = v;
                    data.saveSettings();
                  },
                ),
                SwitchListTile(
                  dense: true,
                  title: const Text('Détection des doublons', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Empreinte des captures + limite journalière', style: TextStyle(fontSize: 10)),
                  value: data.settings.antiFraudEnabled,
                  onChanged: (bool v) {
                    data.settings.antiFraudEnabled = v;
                    data.saveSettings();
                  },
                ),
                SwitchListTile(
                  dense: true,
                  title: const Text('Validation automatique', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Crédite immédiatement les preuves numériques', style: TextStyle(fontSize: 10)),
                  value: data.settings.autoValidateProofs,
                  onChanged: (bool v) {
                    data.settings.autoValidateProofs = v;
                    data.saveSettings();
                  },
                ),
                SwitchListTile(
                  dense: true,
                  title: const Text('Mode maintenance', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Suspend temporairement les soumissions', style: TextStyle(fontSize: 10)),
                  value: data.settings.maintenance,
                  onChanged: (bool v) {
                    data.settings.maintenance = v;
                    data.saveSettings();
                  },
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: InfoBanner(
                    message:
                        'Limites : ${data.settings.maxSubmissionsPerDay} soumissions / jour • ${data.settings.maxViewsPerProof} vues max / preuve • min ${data.settings.minViewsPerProof} vues.',
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: context.tr('Méthodes de paiement actives')),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PaymentNetwork.values.map((PaymentNetwork n) {
                final bool active = data.settings.activeNetworks.contains(n);
                return GestureDetector(
                  onTap: () {
                    if (active) {
                      if (data.settings.activeNetworks.length <= 1) {
                        showSnack(context, 'Au moins une méthode doit rester active', error: true);
                        return;
                      }
                      data.settings.activeNetworks.remove(n);
                    } else {
                      data.settings.activeNetworks.add(n);
                    }
                    data.saveSettings();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : (isDark ? AppColors.darkCard : const Color(0xFFF2F5FC)),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          active ? Icons.check_circle_rounded : Icons.circle_outlined,
                          size: 14,
                          color: active ? Colors.white : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          n.shortLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: active ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SectionHeader(title: 'Pays supportés'),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: data.settings.countries
                  .map(
                    (String c) => Chip(
                      label: Text(c, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                      backgroundColor: alpha(AppColors.primary, 0.10),
                      labelStyle: const TextStyle(color: AppColors.primary),
                      side: BorderSide.none,
                    ),
                  )
                  .toList(),
            ),
          ),
          SectionHeader(title: 'Support & notifications'),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                AppTextField(label: 'WhatsApp support', controller: _whatsapp, icon: Icons.chat_rounded),
                const SizedBox(height: 12),
                AppTextField(label: 'Email support', controller: _email, icon: Icons.alternate_email_rounded),
                const SizedBox(height: 12),
                AppDropdown<String>(
                  label: 'Canal OTP',
                  value: data.settings.otpChannel,
                  items: const ['SMS', 'WhatsApp', 'SMS + WhatsApp'],
                  icon: Icons.sms_rounded,
                  onChanged: (String v) {
                    data.settings.otpChannel = v;
                    data.saveSettings();
                  },
                ),
              ],
            ),
          ),
          SectionHeader(title: 'Application'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.translate_rounded, color: AppColors.primary),
                  title: const Text('Langue', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _langChip(state, 'FR', 'fr'),
                      const SizedBox(width: 6),
                      _langChip(state, 'EN', 'en'),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                  title: Text(context.tr('Thème sombre'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  trailing: Switch(value: state.isDark, onChanged: (_) => state.toggleTheme()),
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.restart_alt_rounded, color: AppColors.primary),
                  title: const Text('Réinitialiser les données démo', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () async {
                    final bool ok = await showConfirmDialog(
                      context,
                      title: 'Réinitialiser ?',
                      message: 'Les données de démonstration seront restaurées.',
                      confirmLabel: 'Réinitialiser',
                      danger: true,
                    );
                    if (ok) data.resetDemoData();
                  },
                ),
              ],
            ),
          ),
          SectionHeader(title: 'Backend & synchronisation'),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: alpha(data.isRemoteMode ? AppColors.success : AppColors.warning, 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        data.isRemoteMode ? Icons.cloud_done_rounded : Icons.storage_rounded,
                        size: 19,
                        color: data.isRemoteMode ? AppColors.success : AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            data.backendLabel,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            data.syncStatusLine,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  data.isRemoteMode
                      ? 'Auth, base Postgres, Storage et Realtime Supabase sont actifs. Les écritures hors connexion sont rejouées automatiquement.'
                      : 'Aucune clé Supabase détectée : l’application fonctionne en mode démonstration local. '
                          'Lancez « flutter run --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=… » pour activer le backend réel.',
                  style: const TextStyle(fontSize: 10, height: 1.45, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                if (data.isRemoteMode) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    '${data.pendingSyncs} opération(s) en attente · bucket ${Env.bucketProofs}, ${Env.bucketPosters}, ${Env.bucketAvatars}, ${Env.bucketKyc}',
                    style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: 'Forcer la synchronisation',
                    icon: Icons.sync_rounded,
                    height: 44,
                    fontSize: 12,
                    variant: ButtonVariant.ghost,
                    onPressed: () async {
                      final int done = await data.backend.flush();
                      await data.pullRemoteData();
                      if (!context.mounted) return;
                      showSnack(
                        context,
                        done == 0 ? 'Aucune écriture en attente' : '$done écriture(s) synchronisée(s)',
                        success: true,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Enregistrer',
            icon: Icons.save_rounded,
            onPressed: () {
              data.settings.announcement = _announcement.text;
              data.settings.supportWhatsApp = _whatsapp.text;
              data.settings.supportEmail = _email.text;
              data.saveSettings();
              showSnack(context, 'Paramètres enregistrés', success: true);
            },
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'EliP Admin v${EditorInfo.appVersion} • ${EditorInfo.editorName} (${EditorInfo.editorPhone}) · 2026',
              style: TextStyle(fontSize: 9.5, color: alpha(AppColors.textSecondary, 0.8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(bool isDark, IconData icon, String label, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(color: alpha(AppColors.primary, 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _langChip(AppStateProvider state, String label, String code) {
    final bool selected = state.languageCode == code;
    return GestureDetector(
      onTap: () => state.setLocale(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : alpha(AppColors.textSecondary, 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
