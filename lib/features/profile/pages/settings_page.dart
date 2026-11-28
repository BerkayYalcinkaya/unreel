import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/auth_wrapper.dart';
import '../../../core/services/purchases_service.dart';
import '../../../core/widgets/kit.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/pages/invite_friends_page.dart';
import '../../auth/providers/auth_providers.dart';
import '../../create/providers/coin_provider.dart';
import '../../create/widgets/coin_gate.dart';
import '../../feed/data/post_repository.dart';
import '../data/user_repository.dart';
import '../providers/profile_providers.dart';

// ═══════════════════════════════════════════════════════════════════════
//  SETTINGS PAGE (main list)
// ═══════════════════════════════════════════════════════════════════════

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinBalanceProvider).valueOrNull;
    final isPlus = ref.watch(isProProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SubpageHeader(title: 'Settings'),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s2,
                  AppSpace.edge,
                  bottomInset + AppSpace.s8,
                ),
                children: [
                  const _SectionTitle('Account'),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.user,
                        title: 'Edit profile',
                        subtitle: 'Name, username and bio',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AccountSettingsPage(),
                          ),
                        ),
                      ),
                      _SettingsRow(
                        icon: PhosphorIconsRegular.bell,
                        title: 'Notifications',
                        subtitle: 'Choose who can reach you',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const _NotificationsPage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const _SectionTitle('Coins and Unreel+'),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.coins,
                        title: 'Coins',
                        subtitle: isPlus
                            ? 'Top up from the coin shop'
                            : 'Every reel and spell costs coins',
                        trailing: CoinBalance(coins: coins),
                        onTap: () =>
                            openCoinsOrPaywall(context, isPlus: isPlus),
                      ),
                      _SettingsRow(
                        icon: PhosphorIconsRegular.crown,
                        title: 'Unreel+',
                        subtitle: isPlus
                            ? 'Your membership is active'
                            : 'More reels, less waiting',
                        trailing: const UnreelPlusBadge(small: true),
                        onTap: () {
                          if (isPlus) {
                            showToast(
                              context,
                              'Your Unreel+ is active.',
                              tone: ToastTone.success,
                            );
                          } else {
                            PurchasesService.presentPaywall(context);
                          }
                        },
                      ),
                    ],
                  ),
                  const _SectionTitle('Share'),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.userPlus,
                        title: 'Invite friends',
                        subtitle: 'Bring your people to Unreel',
                        onTap: () {
                          final photoURL =
                              ref.read(currentUserProvider).value?.photoURL;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => InviteFriendsPage(
                                onContinue: () => Navigator.pop(context),
                                photoURL: photoURL,
                                showCloseButton: true,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const _SectionTitle('Help'),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.question,
                        title: 'Help and support',
                        subtitle: 'Write to the team',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const _HelpPage()),
                        ),
                      ),
                      _SettingsRow(
                        icon: PhosphorIconsRegular.info,
                        title: 'About',
                        subtitle: 'About Unreel',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const _AboutPage()),
                        ),
                      ),
                    ],
                  ),
                  // ── Test tools: mock purchases until the store is
                  // integrated. Backed by the mockPurchase* callables
                  // (ALLOW_MOCK_PURCHASES).
                  const _SectionTitle('Test'),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.arrowCounterClockwise,
                        title: 'Replay onboarding',
                        subtitle: 'Sign out and see the first-launch flow',
                        onTap: () => _resetOnboarding(context),
                      ),
                      _SettingsRow(
                        icon: PhosphorIconsRegular.coins,
                        title: '+1,000 coins',
                        subtitle: 'Add test coins to this account',
                        onTap: () async {
                          try {
                            await PurchasesService.purchaseCoins(1000);
                            if (!context.mounted) return;
                            showToast(
                              context,
                              '+1,000 coins added',
                              tone: ToastTone.success,
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            showToast(
                              context,
                              "Coins weren't added",
                              detail: e.toString(),
                              tone: ToastTone.error,
                            );
                          }
                        },
                      ),
                      _SettingsRow(
                        icon: PhosphorIconsRegular.crown,
                        title: 'Toggle Unreel+',
                        subtitle: 'Start or end the test Unreel+ membership',
                        onTap: () async {
                          final pro = await PurchasesService.isPro();
                          if (pro) {
                            await PurchasesService.cancelPro();
                          } else {
                            await PurchasesService.purchasePro();
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(pro ? 'Unreel+ ended' : 'Unreel+ is on'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s6),
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: PhosphorIconsRegular.signOut,
                        title: 'Sign out',
                        onTap: () => _signOut(context),
                        destructive: true,
                        showCaret: false,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in anytime.',
      cancelLabel: 'Keep me in',
      confirmLabel: 'Sign out',
      icon: PhosphorIconsRegular.signOut,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await AuthRepository().signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
        (route) => false,
      );
    } catch (_) {
      if (!context.mounted) return;
      showToast(
        context,
        'Sign out didn\'t go through.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  Future<void> _resetOnboarding(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Replay onboarding?',
      message:
          'This signs you out and shows the first-launch screens again. '
          'Finishing them brings back the normal sign-in screen.',
      cancelLabel: 'Not now',
      confirmLabel: 'Replay',
      destructive: false,
      icon: PhosphorIconsRegular.arrowCounterClockwise,
    );
    if (!confirmed || !context.mounted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('onboarding_seen');
    try {
      await AuthRepository().signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
        (route) => false,
      );
    } catch (_) {
      await prefs.setBool('onboarding_seen', true);
      if (!context.mounted) return;
      showToast(
        context,
        'Onboarding reset didn\'t go through.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  ACCOUNT PAGE (Edit profile)
// ═══════════════════════════════════════════════════════════════════════

/// Edit profile: name, username and bio, plus account deletion.
class AccountSettingsPage extends ConsumerStatefulWidget {
  const AccountSettingsPage({super.key});

  @override
  ConsumerState<AccountSettingsPage> createState() =>
      _AccountSettingsPageState();
}

class _AccountSettingsPageState extends ConsumerState<AccountSettingsPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  bool _saving = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider).value;
    _nameCtrl = TextEditingController(text: user?.displayName ?? '');
    _usernameCtrl = TextEditingController(text: user?.username ?? '');
    _bioCtrl = TextEditingController(text: user?.bio ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete your account?',
      message:
          'Your reels, coins and profile are removed for good. '
          'There\'s no undo.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    final user = AppAuth.instance.currentUser;
    if (user == null) {
      setState(() => _deleting = false);
      return;
    }

    try {
      await PostRepository().deleteAllPostsByUser(user.uid);
      await UserRepository().deleteUserDocument(user.uid);
      await user.delete();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthWrapper()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      final recent = e.code == 'requires-recent-login';
      showToast(
        context,
        recent
            ? 'Sign out and back in first.'
            : 'Your account wasn\'t deleted.',
        detail: recent
            ? 'For your safety, deleting needs a fresh sign-in.'
            : 'Try again in a moment.',
        tone: ToastTone.error,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showToast(
        context,
        'Your account wasn\'t deleted.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await UserRepository().updateUserDocument(
        uid: uid,
        displayName: _nameCtrl.text.trim(),
        username: _usernameCtrl.text.trim(),
        bio: _bioCtrl.text.trim(),
      );
      ref.invalidate(profileProvider);
      if (mounted) {
        Navigator.pop(context);
        showToast(context, 'Profile saved.', tone: ToastTone.success);
      }
    } catch (_) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SubpageHeader(title: 'Edit profile'),
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpace.edge,
                    AppSpace.s4,
                    AppSpace.edge,
                    bottomInset + AppSpace.s8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _inputField(label: 'Name', controller: _nameCtrl),
                      const SizedBox(height: AppSpace.s4),
                      _inputField(
                        label: 'Username',
                        controller: _usernameCtrl,
                        prefix: '@',
                      ),
                      const SizedBox(height: AppSpace.s4),
                      _inputField(
                        label: 'Bio',
                        controller: _bioCtrl,
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpace.s8),
                      UnreelButton.primary(
                        label: 'Save',
                        loading: _saving,
                        onPressed: _deleting ? null : _save,
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _SettingsGroup(
                        children: [
                          _SettingsRow(
                            icon: PhosphorIconsRegular.trash,
                            title: _deleting
                                ? 'Deleting your account…'
                                : 'Delete account',
                            destructive: true,
                            showCaret: false,
                            onTap: (_saving || _deleting)
                                ? null
                                : _deleteAccount,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  NOTIFICATIONS PAGE
// ═══════════════════════════════════════════════════════════════════════

class _NotificationsPage extends StatefulWidget {
  const _NotificationsPage();

  @override
  State<_NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<_NotificationsPage> {
  String _selected = 'always';
  final _users = UserRepository();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final v = await _users.getNotificationsFrom(uid);
      if (mounted) setState(() => _selected = v);
    } catch (_) {}
  }

  Future<void> _select(String value) async {
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null || value == _selected) return;
    final previous = _selected;
    setState(() => _selected = value);
    try {
      await _users.setNotificationsFrom(uid, value);
    } catch (_) {
      if (!mounted) return;
      setState(() => _selected = previous);
      showToast(
        context,
        "That setting didn't save.",
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  static const _options = [
    _NotifOption(
      value: 'always',
      label: 'From everyone',
      subtitle: 'Likes, comments and follows from anyone',
    ),
    _NotifOption(
      value: 'following',
      label: 'Only from people I follow',
      subtitle: 'Hear only from accounts you follow',
    ),
    _NotifOption(
      value: 'never',
      label: 'Off',
      subtitle: 'No notifications at all',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Column(
          children: [
            const SubpageHeader(title: 'Notifications'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s4,
                  AppSpace.edge,
                  AppSpace.s8,
                ),
                children: [
                  _SettingsGroup(
                    children: [
                      for (final opt in _options)
                        _SettingsRow(
                          title: opt.label,
                          subtitle: opt.subtitle,
                          selected: _selected == opt.value,
                          showCaret: false,
                          onTap: () => _select(opt.value),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  HELP & SUPPORT PAGE
// ═══════════════════════════════════════════════════════════════════════

class _HelpPage extends StatelessWidget {
  const _HelpPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Column(
          children: [
            const SubpageHeader(title: 'Help and support'),
            Padding(
              padding: const EdgeInsets.all(AppSpace.edge),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpace.s5),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      PhosphorIconsRegular.envelope,
                      color: AppColors.apricot,
                      size: 28,
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'Questions, bugs or ideas? Write to us and a real '
                      'person will answer.',
                      style: AppText.body.copyWith(color: AppColors.text2),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    const SelectableText(
                      'contact@orviondigital.co',
                      style: AppText.label,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  ABOUT PAGE
// ═══════════════════════════════════════════════════════════════════════

class _AboutPage extends StatelessWidget {
  const _AboutPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        child: Column(
          children: [
            const SubpageHeader(title: 'About'),
            Padding(
              padding: const EdgeInsets.all(AppSpace.edge),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpace.s5),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(size: 28),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      'Describe a reel, or cast a spell on your own photo, '
                      'and Unreel turns it into a short video. Release the '
                      'ones you love.',
                      style: AppText.body.copyWith(color: AppColors.text2),
                    ),
                    const SizedBox(height: AppSpace.s5),
                    const Divider(color: AppColors.line, height: 1),
                    const SizedBox(height: AppSpace.s4),
                    GestureDetector(
                      onTap: () async {
                        final uri = Uri.parse('https://orviondigital.co');
                        try {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        } catch (_) {}
                      },
                      child: Row(
                        children: [
                          const Text('Built by ', style: AppText.caption),
                          Text(
                            'Orvion Digital',
                            style: AppText.caption.copyWith(
                              color: AppColors.moon,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.moon,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            PhosphorIconsRegular.arrowUpRight,
                            size: 13,
                            color: AppColors.text2,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  SHARED HELPERS
// ═══════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, AppSpace.s6, 4, AppSpace.s2),
      child: Text(text, style: AppText.caption.copyWith(color: AppColors.text3)),
    );
  }
}

/// A surface-1 group of rows with hairlines between them.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.field),
      child: ColoredBox(
        color: AppColors.surface1,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.only(left: 52),
                  child: Divider(height: 1, color: AppColors.line),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatefulWidget {
  const _SettingsRow({
    required this.title,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.trailing,
    this.destructive = false,
    this.selected = false,
    this.showCaret = true,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool selected;
  final bool showCaret;

  @override
  State<_SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<_SettingsRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.destructive
        ? AppColors.danger
        : widget.selected
        ? AppColors.apricot
        : AppColors.moon;
    final bg = widget.selected
        ? AppColors.apricotTint
        : _pressed
        ? AppColors.surface2
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedContainer(
          duration: AppDuration.micro,
          curve: AppCurves.float,
          color: bg,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s3,
          ),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: AppSize.icon, color: fg),
                const SizedBox(width: AppSpace.s3),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.title, style: AppText.label.copyWith(color: fg)),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(widget.subtitle!, style: AppText.caption),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: AppSpace.s3),
                widget.trailing!,
              ],
              if (widget.selected) ...[
                const SizedBox(width: AppSpace.s3),
                const Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 22,
                  color: AppColors.apricot,
                ),
              ] else if (widget.showCaret && widget.trailing == null) ...[
                const SizedBox(width: AppSpace.s2),
                const Icon(
                  PhosphorIconsRegular.caretRight,
                  size: 18,
                  color: AppColors.text3,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Widget _inputField({
  required String label,
  required TextEditingController controller,
  String? prefix,
  int maxLines = 1,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      const SizedBox(height: AppSpace.s2),
      TextField(
        controller: controller,
        maxLines: maxLines,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: AppText.body,
        decoration: InputDecoration(
          prefixText: prefix,
          prefixStyle: AppText.body.copyWith(color: AppColors.text3),
        ),
      ),
    ],
  );
}

class _NotifOption {
  final String value;
  final String label;
  final String subtitle;
  const _NotifOption({
    required this.value,
    required this.label,
    required this.subtitle,
  });
}
