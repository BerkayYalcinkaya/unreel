import 'package:flutter/material.dart';

void dismissKeyboard(BuildContext context) {
  final focus = FocusScope.of(context);
  if (!focus.hasPrimaryFocus && focus.focusedChild != null) {
    focus.unfocus();
  }
}

class DismissKeyboard extends StatelessWidget {
  const DismissKeyboard({
    super.key,
    required this.child,
    this.behavior = HitTestBehavior.translucent,
  });

  final Widget child;
  final HitTestBehavior behavior;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: behavior,
      onTap: () => dismissKeyboard(context),
      child: child,
    );
  }
}
