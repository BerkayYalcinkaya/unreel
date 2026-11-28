import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/widgets/kit.dart';

/// Style shown to the user in sentence case ("3D Rendering" → "3D rendering").
String styleLabel(VideoStyle style) => UnreelFormat.sentence(style.name);

/// Whether [style] is the empty "No style" option.
bool isNoStyle(VideoStyle style) => style.promptModifier == null;

/// Opens the "Pick a style" BottomSheet and resolves to the chosen style
/// (null when dismissed).
Future<VideoStyle?> showStylePicker(
  BuildContext context, {
  required VideoStyle selected,
}) {
  return showUnreelSheet<VideoStyle>(
    context: context,
    builder: (_) => _StylePickerSheet(initial: selected),
  );
}

class _StylePickerSheet extends StatefulWidget {
  const _StylePickerSheet({required this.initial});

  final VideoStyle initial;

  @override
  State<_StylePickerSheet> createState() => _StylePickerSheetState();
}

class _StylePickerSheetState extends State<_StylePickerSheet> {
  late VideoStyle _selected = widget.initial;

  // No style artwork ships with the app yet, so each tile shows an icon on
  // surface-3 instead of a preview frame.
  static IconData _iconFor(VideoStyle style) {
    if (isNoStyle(style)) return PhosphorIconsRegular.prohibit;
    return switch (style.name.toLowerCase()) {
      'realistic' => PhosphorIconsRegular.camera,
      'anime' => PhosphorIconsRegular.paintBrush,
      '3d rendering' => PhosphorIconsRegular.cube,
      'cyberpunk' => PhosphorIconsRegular.city,
      'watercolor' => PhosphorIconsRegular.drop,
      'cinematic' => PhosphorIconsRegular.filmSlate,
      'vintage' => PhosphorIconsRegular.filmReel,
      _ => PhosphorIconsRegular.palette,
    };
  }

  @override
  Widget build(BuildContext context) {
    const styles = AppConstants.videoStyles;
    final buttonLabel = isNoStyle(_selected)
        ? 'Use no style'
        : 'Use ${styleLabel(_selected)}';

    return UnreelSheet(
      title: 'Pick a style',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: AppSpace.s2,
                mainAxisSpacing: AppSpace.s3,
                childAspectRatio: 0.66,
              ),
              itemCount: styles.length,
              itemBuilder: (context, index) {
                final style = styles[index];
                return _StyleTile(
                  label: styleLabel(style),
                  icon: _iconFor(style),
                  selected: style.name == _selected.name,
                  onTap: () => setState(() => _selected = style),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          UnreelButton.primary(
            label: buttonLabel,
            onPressed: () => Navigator.of(context).pop(_selected),
          ),
        ],
      ),
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Semantics(
        selected: selected,
        child: Column(
          children: [
            Expanded(
              child: AnimatedContainer(
                duration: AppDuration.micro,
                curve: AppCurves.float,
                decoration: BoxDecoration(
                  color: AppColors.surface3,
                  borderRadius: BorderRadius.circular(AppRadius.thumb),
                  border: Border.all(
                    color: selected ? AppColors.apricot : Colors.transparent,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 30,
                  color: selected ? AppColors.apricot : AppColors.text2,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: selected ? AppColors.apricot : AppColors.text2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
