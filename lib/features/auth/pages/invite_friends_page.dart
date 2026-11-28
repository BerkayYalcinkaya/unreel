import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/kit.dart';
import '../widgets/auth_kit.dart';

// TODO(rebrand): invite link. orviondigital.co is a placeholder until Unreel
// has its own landing page / App Store link.
const _kInviteLink = 'https://orviondigital.co';
const _kInviteLinkLabel = 'orviondigital.co';
const _kInviteMessage =
    'Join me on Unreel. Describe a reel and watch it play.\n$_kInviteLink';

class InviteFriendsPage extends StatefulWidget {
  const InviteFriendsPage({
    super.key,
    required this.onContinue,
    this.photoURL,
    // Kept for API compatibility but no longer displayed
    this.inviteCode,
    this.displayName,
    this.showCloseButton = false,
  });

  final VoidCallback onContinue;
  final String? photoURL;
  final String? inviteCode;
  final String? displayName;
  final bool showCloseButton;

  @override
  State<InviteFriendsPage> createState() => _InviteFriendsPageState();
}

class _InviteFriendsPageState extends State<InviteFriendsPage> {
  bool _linkCopied = false;

  Future<void> _shareGeneral() async {
    await SharePlus.instance.share(
      ShareParams(text: _kInviteMessage),
    );
  }

  Future<void> _shareWhatsApp() async {
    final encoded = Uri.encodeComponent(_kInviteMessage);
    final uri = Uri.parse('https://wa.me/?text=$encoded');
    await SharePlus.instance.share(
      ShareParams(uri: uri, text: _kInviteMessage),
    );
  }

  Future<void> _shareSms() async {
    final encoded = Uri.encodeComponent(_kInviteMessage);
    final uri = Uri.parse('sms:?body=$encoded');
    await SharePlus.instance.share(
      ShareParams(uri: uri, text: _kInviteMessage),
    );
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(const ClipboardData(text: _kInviteLink));
    setState(() => _linkCopied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _linkCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: widget.showCloseButton
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: UnreelIconButton(
                          icon: PhosphorIconsRegular.x,
                          semanticLabel: 'Close',
                          color: AppColors.text2,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: FloatIn(
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpace.s5),
                        _buildAvatar(),
                        const SizedBox(height: AppSpace.s6),
                        const Text(
                          'Bring your friends',
                          textAlign: TextAlign.center,
                          style: AppText.display,
                        ),
                        const SizedBox(height: AppSpace.s2),
                        Text(
                          'Unreel is more fun with people you know. Send them an invite.',
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(color: AppColors.text2),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        _buildShareOption(
                          icon: PhosphorIconsRegular.shareNetwork,
                          label: 'Share invite',
                          subtitle: 'AirDrop, Mail and more',
                          onTap: _shareGeneral,
                        ),
                        const SizedBox(height: AppSpace.s3),
                        _buildShareOption(
                          icon: PhosphorIconsRegular.whatsappLogo,
                          label: 'WhatsApp',
                          subtitle: 'Send to a contact or group',
                          onTap: _shareWhatsApp,
                        ),
                        const SizedBox(height: AppSpace.s3),
                        _buildShareOption(
                          icon: PhosphorIconsRegular.chatCircleDots,
                          label: 'Messages',
                          subtitle: 'Send by SMS or iMessage',
                          onTap: _shareSms,
                        ),
                        const SizedBox(height: AppSpace.s3),
                        _buildShareOption(
                          icon: _linkCopied
                              ? PhosphorIconsFill.checkCircle
                              : PhosphorIconsRegular.link,
                          label: _linkCopied ? 'Link copied' : 'Copy link',
                          subtitle: _kInviteLinkLabel,
                          onTap: _copyLink,
                          success: _linkCopied,
                          trailing: PhosphorIconsRegular.copy,
                        ),
                        const SizedBox(height: AppSpace.s6),
                      ],
                    ),
                  ),
                ),
              ),
              UnreelButton.primary(
                label: 'Continue',
                onPressed: widget.onContinue,
              ),
              const SizedBox(height: AppSpace.s5),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        UnreelAvatar(
          url: widget.photoURL,
          size: AppSize.avatarProfile,
          name: widget.displayName,
          ring: true,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.apricot,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.night, width: 2),
            ),
            child: const Icon(
              PhosphorIconsBold.userPlus,
              size: 14,
              color: AppColors.onApricot,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    bool success = false,
    IconData trailing = PhosphorIconsRegular.caretRight,
  }) {
    final accent = success ? AppColors.success : AppColors.apricot;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s3,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface1,
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: AnimatedSwitcher(
                duration: AppDuration.micro,
                child: Icon(icon, key: ValueKey(icon), color: accent, size: 20),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppText.label.copyWith(
                      color: success ? AppColors.success : AppColors.moon,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.caption.copyWith(color: AppColors.text3)),
                ],
              ),
            ),
            Icon(trailing, color: AppColors.text3, size: 18),
          ],
        ),
      ),
    );
  }
}
