import 'package:flutter/material.dart';

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool expand;
  final Color? backgroundColor;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.expand = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text),
          );

    final style = backgroundColor != null
        ? FilledButton.styleFrom(backgroundColor: backgroundColor)
        : null;

    Widget button;
    if (icon != null) {
      button = FilledButton.icon(
        onPressed: loading ? null : onPressed,
        icon: Icon(icon),
        label: child,
        style: style,
      );
    } else {
      button = FilledButton(
        onPressed: loading ? null : onPressed,
        style: style,
        child: child,
      );
    }

    if (!expand) return button;

    return SizedBox(
      width: double.infinity,
      child: button,
    );
  }
}
