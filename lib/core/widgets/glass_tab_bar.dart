import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'glass_surface.dart';
import 'pressable.dart';

/// One tab in [GlassTabBar].
class GlassTabItem {
  const GlassTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.showDot = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Unread dot (Activity).
  final bool showDot;
}

/// Floating Liquid Glass tab bar: Home · Spells · [Unreel] · Activity · You,
/// icons only (labels are kept for VoiceOver).
///
/// A rounded capsule above the home indicator with a real backdrop blur of
/// whatever scrolls behind it. Use it as `Scaffold.bottomNavigationBar` with
/// `extendBody: true`; the Scaffold then reports its full height as bottom
/// padding to the body (`MediaQuery.paddingOf(context).bottom`).
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadActivity = false,
    this.overVideo = false,
  });

  /// 0 Home, 1 Spells, 2 Unreel, 3 Activity, 4 You.
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool unreadActivity;

  /// On the Home feed: inactive items switch to on-video.
  final bool overVideo;

  static const int unreelIndex = 2;

  /// Capsule height (icons only, no labels).
  static const double capsuleHeight = 54;

  /// Tab icon size inside the slimmer capsule.
  static const double iconSize = 26;

  /// Distance from the screen edges.
  static const double sideInset = AppSpace.edge;

  /// Gap between the capsule and the bottom of the screen.
  static double bottomGap(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return safe > 0 ? (safe - 10).clamp(12, 40).toDouble() : 12;
  }

  /// Total height the bar occupies at the bottom of the screen.
  static double totalHeight(BuildContext context) =>
      capsuleHeight + bottomGap(context);

  @override
  Widget build(BuildContext context) {
    final items = <GlassTabItem>[
      const GlassTabItem(
        label: 'Home',
        icon: PhosphorIconsRegular.house,
        activeIcon: PhosphorIconsFill.house,
      ),
      const GlassTabItem(
        label: 'Spells',
        icon: PhosphorIconsRegular.magicWand,
        activeIcon: PhosphorIconsFill.magicWand,
      ),
      const GlassTabItem(
        label: 'Unreel',
        icon: PhosphorIconsBold.plus,
        activeIcon: PhosphorIconsBold.plus,
      ),
      GlassTabItem(
        label: 'Activity',
        icon: PhosphorIconsRegular.bell,
        activeIcon: PhosphorIconsFill.bell,
        showDot: unreadActivity,
      ),
      const GlassTabItem(
        label: 'You',
        icon: PhosphorIconsRegular.user,
        activeIcon: PhosphorIconsFill.user,
      ),
    ];

    final radius = BorderRadius.circular(capsuleHeight / 2);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        sideInset,
        0,
        sideInset,
        bottomGap(context),
      ),
      child: SizedBox(
        height: capsuleHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GlassSurface(
                borderRadius: radius,
                child: const SizedBox.expand(),
              ),
            ),
            // Items sit above the clip so the center pill's glow can spill.
            Positioned.fill(
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: i == unreelIndex
                          ? _UnreelPill(
                              selected: currentIndex == i,
                              onTap: () => _select(i),
                            )
                          : _TabButton(
                              item: items[i],
                              active: currentIndex == i,
                              overVideo: overVideo,
                              onTap: () => _select(i),
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _select(int index) {
    HapticFeedback.selectionClick();
    onTap(index);
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.active,
    required this.overVideo,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool active;
  final bool overVideo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inactive = overVideo
        ? AppColors.onVideo.withValues(alpha: 0.82)
        : AppColors.text3;
    final iconColor = active ? AppColors.apricot : inactive;

    // Icons only (product owner): the label stays for VoiceOver.
    return Pressable(
      onTap: onTap,
      semanticLabel: item.showDot ? '${item.label}, new activity' : item.label,
      child: Center(
        child: SizedBox(
          width: 36,
          height: 32,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedSwitcher(
                duration: AppDuration.micro,
                switchInCurve: AppCurves.float,
                switchOutCurve: AppCurves.exit,
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  key: ValueKey(active),
                  size: GlassTabBar.iconSize,
                  color: iconColor,
                ),
              ),
              if (item.showDot)
                Positioned(
                  top: 2,
                  right: 4,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.apricot,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.night, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Center Unreel tab: 58×38 apricot pill, Bold plus, glow-apricot. No label.
class _UnreelPill extends StatelessWidget {
  const _UnreelPill({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Unreel',
      child: Center(
        child: Container(
          width: AppSize.tabPillW,
          height: AppSize.tabPillH,
          decoration: BoxDecoration(
            color: AppColors.apricot,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: AppEffects.glowApricot,
          ),
          child: const Icon(
            PhosphorIconsBold.plus,
            size: 24,
            color: AppColors.onApricot,
          ),
        ),
      ),
    );
  }
}
