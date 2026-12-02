import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/ui_helpers.dart';
import '../../core/utils/formatters.dart';
import '../../providers/app_data_provider.dart';

class _ChatMessage {
  _ChatMessage({required this.text, required this.fromSupport, required this.time});
  final String text;
  final bool fromSupport;
  final DateTime time;
}

/// Chat support intégré (démonstration : réponses automatiques contextuelles).
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _typing = false;
  late final List<_ChatMessage> _messages;

  static const List<String> _quickReplies = [
    'Mon retrait est en attente',
    'Ma preuve a été rejetée',
    'Comment gagner plus ?',
    'Problème de connexion',
  ];

  @override
  void initState() {
    super.initState();
    final AppDataProvider data = context.read<AppDataProvider>();
    final String name = data.currentMember?.firstName ??
        data.currentCompany?.manager ??
        'cher partenaire';
    _messages = [
      _ChatMessage(
        text: 'Bonjour $name 👋 Je suis l’assistant EliP. Comment puis-je vous aider aujourd’hui ?',
        fromSupport: true,
        time: DateTime.now().subtract(const Duration(minutes: 4)),
      ),
      _ChatMessage(
        text: 'Nos conseillers prennent le relais si besoin — réponse moyenne : 2 minutes (Lun-Sam, 08h-19h).',
        fromSupport: true,
        time: DateTime.now().subtract(const Duration(minutes: 3)),
      ),
    ];
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _autoReply(String message) {
    final String m = message.toLowerCase();
    final AppDataProvider data = context.read<AppDataProvider>();
    if (m.contains('retrait') || m.contains('paiement') || m.contains('payer')) {
      return 'Vos retraits sont traités sous 24 h ouvrées (Lun-Sam). Quota minimum : ${Fmt.money(data.settings.minWithdrawal)}, frais : ${Fmt.money(data.settings.withdrawalFee)}. Vous pouvez suivre l’état dans Portefeuille → Historique des retraits.';
    }
    if (m.contains('preuve') || m.contains('rejet') || m.contains('capture')) {
      return 'Une preuve est refusée si la capture est un doublon, si le nombre de vues est illisible, si l’affiche est absente ou si la date ne correspond pas au jour. Le motif exact s’affiche dans Historique → Rejets.';
    }
    if (m.contains('physique') || m.contains('taxi') || m.contains('moto') || m.contains('coller')) {
      return 'Pour l’affichage physique : retirez l’affiche au siège EliP (Ganhi, Cotonou), collez-la sur votre support et envoyez 3 photos (matin 07h-10h, midi 12h-14h, soir 17h-20h). Les 3 preuves validées = ${Fmt.money(data.settings.physicalDailyRate)} / jour.';
    }
    if (m.contains('gagner') || m.contains('vue') || m.contains('tarif')) {
      return 'Chaque vue validée rapporte ${Fmt.decimal(data.settings.memberRate)} FCFA (jusqu’à ${data.settings.maxViewsPerProof} vues par preuve, ${data.settings.maxSubmissionsPerDay} preuves par jour). Parrainez des amis pour toucher ${(data.settings.referralRate * 100).round()} % de leurs gains.';
    }
    if (m.contains('connexion') || m.contains('mot de passe') || m.contains('otp') || m.contains('code')) {
      return 'En cas de blocage : utilisez « Mot de passe oublié » sur l’écran de connexion, ou la connexion par code OTP (code démo : 123456). Si le problème persiste, un conseiller peut réinitialiser votre accès.';
    }
    if (m.contains('parrain') || m.contains('code')) {
      return 'Votre code de parrainage est visible dans Profil → Parrainage. Vous recevez ${(data.settings.referralRate * 100).round()} % des gains de chaque filleul, crédités automatiquement.';
    }
    if (m.contains('merci')) {
      return 'Avec plaisir 🙏 Bonne diffusion et bons gains sur EliP !';
    }
    return 'Merci pour votre message. Un conseiller EliP vous répond dans quelques instants. Vous pouvez aussi joindre le support WhatsApp au ${data.settings.supportWhatsApp}.';
  }

  void _send([String? preset]) {
    final String text = (preset ?? _input.text).trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(text: text, fromSupport: false, time: DateTime.now()));
      _input.clear();
      _typing = true;
    });
    _scrollToBottom();
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _messages.add(_ChatMessage(text: _autoReply(text), fromSupport: true, time: DateTime.now()));
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 90,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: const BoxDecoration(gradient: AppColors.brandGradient, shape: BoxShape.circle),
              child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Support EliP', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                Row(
                  children: [
                    Container(
                      height: 6,
                      width: 6,
                      decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'En ligne • réponse ~2 min',
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.success),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (BuildContext context, int i) {
                if (i >= _messages.length) {
                  return const _TypingBubble();
                }
                return _Bubble(message: _messages[i], isDark: isDark);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _quickReplies
                    .map(
                      (String q) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => _send(q),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCard : Colors.white,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: alpha(AppColors.primary, 0.3)),
                            ),
                            child: Text(
                              q,
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Écrivez votre message…',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _send(),
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.isDark});

  final _ChatMessage message;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bool me = !message.fromSupport;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          gradient: me ? AppColors.brandGradient : null,
          color: me ? null : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(me ? 16 : 4),
            bottomRight: Radius.circular(me ? 4 : 16),
          ),
          border: me ? null : Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: me ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              Fmt.time(message.time),
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                color: me ? alpha(Colors.white, 0.7) : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(3, (int i) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Container(
                height: 6,
                width: 6,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
            );
          }),
        ),
      ),
    );
  }
}
