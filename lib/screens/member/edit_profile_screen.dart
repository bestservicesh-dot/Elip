import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/env.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/ui.dart';
import '../../models/user.dart';
import '../../models/wallet.dart';
import '../../providers/app_data_provider.dart';
import '../../widgets/app_card.dart';
import '../../services/media_service.dart';
import '../../widgets/avatars.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _city;
  late final TextEditingController _account;
  late PaymentNetwork _network;

  @override
  void initState() {
    super.initState();
    final MemberProfile? m = context.read<AppDataProvider>().currentMember;
    _firstName = TextEditingController(text: m?.firstName ?? '');
    _lastName = TextEditingController(text: m?.lastName ?? '');
    _email = TextEditingController(text: m?.email ?? '');
    _city = TextEditingController(text: m?.city ?? '');
    _account = TextEditingController(text: m?.payoutAccount ?? '');
    _network = m?.payoutNetwork ?? PaymentNetwork.mtn;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _city.dispose();
    _account.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDataProvider data = context.watch<AppDataProvider>();
    final MemberProfile? member = data.currentMember;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    if (member == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Center(
            child: Column(
              children: [
                MemberAvatar(member: member, size: 84, showBadge: true),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _changePhoto(data),
                  icon: const Icon(Icons.photo_camera_rounded, size: 16),
                  label: const Text('Changer la photo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AppTextField(label: 'Prénom', controller: _firstName, icon: Icons.person_outline_rounded),
          const SizedBox(height: 12),
          AppTextField(label: 'Nom', controller: _lastName, icon: Icons.badge_outlined),
          const SizedBox(height: 12),
          AppTextField(label: 'Email', controller: _email, icon: Icons.alternate_email_rounded, keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 12),
          AppTextField(label: 'Ville', controller: _city, icon: Icons.location_city_rounded),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Téléphone',
            initialValue: member.phone,
            icon: Icons.phone_iphone_rounded,
            readOnly: true,
          ),
          SectionHeader(title: 'Coordonnées de paiement'),
          NetworkPicker(
            networks: data.settings.activeNetworks,
            selected: _network,
            onChanged: (PaymentNetwork n) => setState(() => _network = n),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Numéro de retrait',
            controller: _account,
            icon: Icons.call_rounded,
            keyboardType: TextInputType.phone,
          ),
          SectionHeader(title: 'Informations du compte'),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _infoRow(context, 'Statut du compte', member.status.label, isDark),
                const Divider(height: 16),
                _infoRow(context, 'Support déclaré', member.support.label, isDark),
                const Divider(height: 16),
                _infoRow(context, 'Vérification KYC', member.kycStatus, isDark),
                const Divider(height: 16),
                _infoRow(context, 'Pièce d’identité', member.identityNumber.isEmpty ? 'Non renseignée' : member.identityNumber, isDark),
                const Divider(height: 16),
                _infoRow(context, 'Code de parrainage', member.referralCode, isDark),
                const Divider(height: 16),
                _infoRow(context, 'Membre depuis', '${member.joinedAt.day}/${member.joinedAt.month}/${member.joinedAt.year}', isDark),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Enregistrer',
            icon: Icons.check_rounded,
            onPressed: () {
              data.updateMemberProfile(
                firstName: _firstName.text,
                lastName: _lastName.text,
                email: _email.text,
                city: _city.text,
                payout: _network,
                payoutAccount: _account.text,
              );
              showSnack(context, 'Profil mis à jour', success: true);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _changePhoto(AppDataProvider data) async {
    final MediaSource? source = await showModalBottomSheet<MediaSource>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: const Text('Prendre une photo', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.of(ctx).pop(MediaSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.orange),
              title: const Text('Choisir dans la galerie', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.of(ctx).pop(MediaSource.gallery),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (source == null) return;
    final PickedMedia? media = await MediaService.pickImage(source: source, maxWidth: 900);
    if (media == null) {
      final String? error = MediaService.lastError;
      if (error != null && mounted) showSnack(context, error, error: true);
      return;
    }
    final String url = await MediaService.upload(
      media,
      bucket: Env.bucketAvatars,
      folder: 'membres',
      ownerId: data.currentMember?.id,
    );
    if (!mounted) return;
    data.updateMemberProfile(avatarUrl: url.isEmpty ? '' : url);
    showSnack(
      context,
      url.isEmpty
          ? 'Photo enregistrée localement (mode démonstration)'
          : 'Photo de profil envoyée sur Supabase Storage',
      success: true,
    );
  }

  Widget _infoRow(BuildContext context, String label, String value, bool isDark) {
    return Row(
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
