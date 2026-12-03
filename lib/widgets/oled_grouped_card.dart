import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Shared OLED grouped card matching the Goals (LifePlanScreen) visual system:
/// #111214 (dark) / #FFFFFF (light), 14px radius, 0.5px hairline border.
class OledGroupedCard extends StatelessWidget {
  const OledGroupedCard({
    super.key,
    required this.theme,
    required this.child,
    this.padding,
    this.radius = 14,
  });

  final ThemeColors theme;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: theme.border, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
