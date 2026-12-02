import 'package:flutter/material.dart';
import '../core/l10n/app_l10n.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';
import '../core/utils/formatters.dart';
import '../models/poster.dart';
import '../models/proof.dart';
import '../models/user.dart';
import '../models/wallet.dart';
import 'app_card.dart';
import 'avatars.dart';
import 'poster_visual.dart';

class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.poster,
    this.onTap,
    this.onDownload,
    this.downloaded = false,
    this.showTypeChip = false,
  });

  final Poster poster;
  final VoidCallback? onTap;
  final VoidCallback? onDownload;
  final bool downloaded;
  final bool showTypeChip;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      radius: 18,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 86,
                child: PosterVisual(poster: poster, height: 86, compact: true, borderRadius: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            poster.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (poster.isFresh)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: alpha(AppColors.success, 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'NEW',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '👁 ${Fmt.views(poster.views)} vues • ${Fmt.decimal(1.5)}F / vue',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        text: '${context.tr('Gain estimé')} : ',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                        ),
                        children: [
                          TextSpan(
                            text: Fmt.moneyShort(poster.estimatedGain),
                            style: const TextStyle(
                              color: AppColors.orange,
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (showTypeChip)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: StatusChip(
                    label: poster.type.shortLabel,
                    color: poster.isDigital ? AppColors.info : AppColors.orange,
                    filled: false,
                  ),
                ),
              Expanded(
                child: Text(
                  '${poster.daysLeft} j restants',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ),
              if (onDownload != null)
                SizedBox(
                  height: 34,
                  child: TextButton.icon(
                    onPressed: onDownload,
                    icon: Icon(
                      downloaded ? Icons.check_circle_rounded : Icons.download_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    label: Text(
                      downloaded ? 'Téléchargée' : context.tr('Télécharger'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: downloaded ? AppColors.success : AppColors.orange,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProofTile extends StatelessWidget {
  const ProofTile({super.key, required this.proof, this.onTap, this.showMember = false});

  final Proof proof;
  final VoidCallback? onTap;
  final bool showMember;

  Color get _statusColor => switch (proof.status) {
        ProofStatus.pending => AppColors.warning,
        ProofStatus.approved => AppColors.success,
        ProofStatus.rejected => AppColors.danger,
      };

  IconData get _statusIcon => switch (proof.status) {
        ProofStatus.pending => Icons.schedule_rounded,
        ProofStatus.approved => Icons.check_rounded,
        ProofStatus.rejected => Icons.close_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      radius: 16,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(color: alpha(_statusColor, 0.14), shape: BoxShape.circle),
            child: Icon(_statusIcon, size: 19, color: _statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  proof.posterTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${proof.kind.shortLabel} • ${Fmt.dateTime(proof.submittedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                if (showMember)
                  Text(
                    proof.memberName,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                if (proof.status == ProofStatus.rejected && proof.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      proof.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppColors.danger, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                proof.kind == ProofKind.digital
                    ? '${proof.views} vues'
                    : Fmt.moneyShort(proof.gain),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                proof.status.label,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _statusColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx});

  final WalletTransaction tx;

  IconData get _icon => switch (tx.type) {
        WalletTxType.gain => Icons.visibility_rounded,
        WalletTxType.referral => Icons.people_alt_rounded,
        WalletTxType.bonus => Icons.card_giftcard_rounded,
        WalletTxType.withdrawal => Icons.account_balance_wallet_rounded,
        WalletTxType.recharge => Icons.add_card_rounded,
        WalletTxType.campaign => Icons.campaign_rounded,
        WalletTxType.adjustment => Icons.tune_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color color = tx.isCredit ? AppColors.success : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(color: alpha(color, 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(_icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.dateTime(tx.date)}${tx.reference.isEmpty ? '' : ' • ${tx.reference}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${tx.amount >= 0 ? '+' : ''}${Fmt.moneyShort(tx.amount)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class WithdrawalTile extends StatelessWidget {
  const WithdrawalTile({super.key, required this.withdrawal, this.actions});

  final Withdrawal withdrawal;
  final Widget? actions;

  Color get _color => switch (withdrawal.status) {
        WithdrawalStatus.pending => AppColors.warning,
        WithdrawalStatus.paid => AppColors.success,
        WithdrawalStatus.rejected => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      padding: const EdgeInsets.all(12),
      radius: 16,
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(color: alpha(_color, 0.14), shape: BoxShape.circle),
                child: Icon(
                  withdrawal.status == WithdrawalStatus.pending
                      ? Icons.schedule_rounded
                      : (withdrawal.status == WithdrawalStatus.paid
                          ? Icons.check_rounded
                          : Icons.close_rounded),
                  size: 19,
                  color: _color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${context.tr('Retrait')} • ${withdrawal.network.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Fmt.dateTime(withdrawal.requestedAt)} • ${withdrawal.account}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Fmt.moneyShort(withdrawal.amount),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  StatusChip(label: withdrawal.status.label, color: _color),
                ],
              ),
            ],
          ),
          if (actions != null) ...[
            const SizedBox(height: 10),
            actions!,
          ],
        ],
      ),
    );
  }
}

class CampaignTile extends StatelessWidget {
  const CampaignTile({super.key, required this.campaign, this.poster, this.onTap});

  final Campaign campaign;
  final Poster? poster;
  final VoidCallback? onTap;

  Color get _statusColor => switch (campaign.status) {
        CampaignStatus.active => AppColors.success,
        CampaignStatus.pending => AppColors.warning,
        CampaignStatus.paused => AppColors.info,
        CampaignStatus.refused => AppColors.danger,
        CampaignStatus.completed => AppColors.textSecondary,
        CampaignStatus.draft => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      radius: 18,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (poster != null)
                SizedBox(width: 52, child: PosterThumb(poster: poster!, size: 52))
              else
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: alpha(AppColors.primary, 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.campaign_rounded, color: AppColors.primary),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '👁 ${Fmt.views(campaign.views)} vues • ${Fmt.moneyShort(campaign.spent)}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusChip(label: campaign.status.label, color: _statusColor),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: campaign.progress,
              minHeight: 7,
              backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              valueColor: AlwaysStoppedAnimation<Color>(_statusColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '${(campaign.progress * 100).round()}% ${context.tr('Budget dépensé').toLowerCase()}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${campaign.members} membres • ${campaign.daysLeft} j',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MemberTile extends StatelessWidget {
  const MemberTile({
    super.key,
    required this.member,
    this.onTap,
    this.trailing,
    this.subtitle,
  });

  final MemberProfile member;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle;

  Color get _statusColor => switch (member.status) {
        MemberStatus.active => AppColors.success,
        MemberStatus.pending => AppColors.warning,
        MemberStatus.blocked => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      radius: 16,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          MemberAvatar(member: member, size: 42, showBadge: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle ?? '${member.support.shortLabel} • ${member.city} • ${Fmt.views(member.approvedViews)} vues',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StatusChip(label: member.status.label, color: _statusColor, filled: false),
                    const SizedBox(width: 6),
                    StatusChip(
                      label: '${member.badge.emoji} ${member.badge.label}',
                      color: AppColors.primary,
                      filled: false,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class CompanyTile extends StatelessWidget {
  const CompanyTile({super.key, required this.company, this.onTap, this.trailing});

  final CompanyProfile company;
  final VoidCallback? onTap;
  final Widget? trailing;

  Color get _statusColor => switch (company.status) {
        CompanyStatus.active => AppColors.success,
        CompanyStatus.pending => AppColors.warning,
        CompanyStatus.suspended => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      radius: 16,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CompanyAvatar(company: company, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  company.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${company.sector} • ${Fmt.moneyShort(company.balance)} • ${Fmt.views(company.totalViews)} vues',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                StatusChip(label: company.status.label, color: _statusColor, filled: false),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
