import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'unreel_button.dart';

/// Top of every tab screen: a `display` title on the left, utilities on the
/// right (CoinBalance, UnreelPlusBadge or 24px icon buttons). 6px above,
/// 18px below, sides on the screen edge. Does not add the status bar inset.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.headline = false,
    this.leading,
  });

  final String title;
  final List<Widget> actions;

  /// The You screen uses the @handle in `headline` instead of `display`.
  final bool headline;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 6, AppSpace.edge, 18),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Expanded(
            child: Text(
              title,
              style: headline ? AppText.headline : AppText.display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.s2),
            actions[i],
          ],
        ],
      ),
    );
  }
}

/// Header for pushed screens: back (or close) on the left, a centered
/// `headline` title, optional trailing widget.
class SubpageHeader extends StatelessWidget {
  const SubpageHeader({
    super.key,
    this.title,
    this.trailing,
    this.onBack,
    this.close = false,
  });

  final String? title;
  final Widget? trailing;
  final VoidCallback? onBack;

  /// Shows a close (x) instead of a back arrow.
  final bool close;

  @override
  Widget build(BuildContext context) {
    // Full width: without it an untitled header shrinks to its padding and
    // a centering parent pushes the back button to the middle.
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 64),
            child: Text(
              title ?? '',
              textAlign: TextAlign.center,
              style: AppText.headline,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Fixed width so the button stays in the top-left corner instead of
          // stretching across the row and centering its icon.
          Positioned(
            left: 4,
            top: 0,
            bottom: 0,
            width: 48,
            child: Center(
              child: UnreelIconButton(
                icon: close
                    ? PhosphorIconsRegular.x
                    : PhosphorIconsRegular.caretLeft,
                semanticLabel: close ? 'Close' : 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          if (trailing != null)
            Positioned(
              right: AppSpace.s3,
              top: 0,
              bottom: 0,
              child: Center(child: trailing),
            ),
        ],
      ),
    );
  }
}
