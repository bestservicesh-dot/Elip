import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/tiles.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final MemberProfile? member = data.currentMember;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    if (member == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final List<MemberProfile> filleuls = data.myReferrals;
    final double referralGains = data.myTransactions
        .where((WalletTransaction t) => t.type == WalletTxType.referral)
        .fold<double>(0, (double sum, WalletTransaction t) => sum + t.amount);

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Parrainage',
            subtitle: 'Invitez vos amis, gagnez 5 % de leurs gains à vie',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                AppCard(
                  gradient: AppColors.orangeGradient,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 24),
                          const SizedBox(width: 8),
                          const Text(
                            'Votre code de parrainage',
                            style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: member.referralCode));
                              showSnack(context, 'Code copié : ${member.referralCode}', success: true);
                            },
                            icon: const Icon(Icons.copy_rounded, color: Colors.white, size: 18),
                          ),
                        ],
                      ),
                      Text(
                        member.referralCode,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Partagez ce code : vous recevez ${(data.settings.referralRate * 100).round()} % des gains de chaque filleul.',
                        style: TextStyle(color: alpha(Colors.white, 0.9), fontSize: 10.5, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 42,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(
                                    text: 'Rejoins EliP avec mon code ${member.referralCode} et gagne de l’argent en diffusant des affiches !',
                                  ));
                                  showSnack(context, 'Message d’invitation copié', success: true);
                                },
                                icon: const Icon(Icons.share_rounded, size: 15),
                                label: const Text('Partager', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.orangeDark,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _stat(isDark, 'Filleuls', '${member.referrals}', Icons.people_alt_rounded, AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _stat(isDark, 'Bonus gagnés', Fmt.moneyShort(referralGains), Icons.savings_rounded, AppColors.orange),
                    ),
                  ],
                ),
                SectionHeader(title: 'Mes filleuls (${filleuls.length})'),
                if (filleuls.isEmpty)
                  const EmptyState(
                    icon: Icons.person_add_alt_rounded,
                    title: 'Aucun filleul pour le moment',
                    subtitle: 'Partagez votre code pour commencer à gagner des bonus.',
                  )
                else
                  ...filleuls.map(
                    (MemberProfile m) => MemberTile(
                      member: m,
                      subtitle: 'Gains du mois : ${Fmt.moneyShort(m.monthEarnings)} • ${m.city}',
                      trailing: Text(
                        '+${Fmt.moneyShort(m.monthEarnings * data.settings.referralRate)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.success),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                InfoBanner(
                  message: 'Le bonus est crédité automatiquement sur votre portefeuille à chaque preuve validée de votre filleul.',
                  color: AppColors.primary,
                  icon: Icons.info_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(bool isDark, String label, String value, IconData icon, Color color) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
