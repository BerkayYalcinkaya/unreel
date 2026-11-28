import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import '../utils/media_source.dart';

/// Round avatar. Empty or failed images show a surface-2 disc with the
/// first letter (or a user icon). [ring] adds the profile ring: a 3px night
/// gap then a 2px apricot ring. [whiteRing] is the feed-rail variant.
class UnreelAvatar extends StatelessWidget {
  const UnreelAvatar({
    super.key,
    required this.url,
    this.size = AppSize.avatarRow,
    this.name,
    this.ring = false,
    this.whiteRing = false,
  });

  final String? url;
  final double size;

  /// Used for the fallback initial.
  final String? name;
  final bool ring;
  final bool whiteRing;

  @override
  Widget build(BuildContext context) {
    final fallback = _Fallback(size: size, name: name);
    final src = url;
    Widget image = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: src == null || src.isEmpty
            ? fallback
            : MediaImage(
                imageUrl: src,
                fit: BoxFit.cover,
                width: size,
                height: size,
                placeholder: (_, __) => const ColoredBox(color: AppColors.surface2),
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );

    if (whiteRing) {
      image = Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: AppColors.onVideo,
          shape: BoxShape.circle,
        ),
        child: image,
      );
    }
    if (ring) {
      image = Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: AppColors.apricot,
          shape: BoxShape.circle,
        ),
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
            color: AppColors.night,
            shape: BoxShape.circle,
          ),
          child: image,
        ),
      );
    }
    return image;
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.size, this.name});

  final double size;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final n = name?.trim() ?? '';
    final letter = n.isEmpty ? null : n.characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: AppColors.surface2,
      child: letter == null
          ? Icon(
              PhosphorIconsRegular.user,
              size: size * 0.46,
              color: AppColors.text2,
            )
          : Text(
              letter,
              style: AppText.headline.copyWith(
                fontSize: size * 0.4,
                height: 1,
                color: AppColors.text2,
              ),
            ),
    );
  }
}
