import 'package:material_ui/material_ui.dart';

/// Gives [child] what `material_ui` widgets expect from the app around them.
///
/// An app that still uses `package:flutter/material.dart` provides none of it,
/// because its classes are different ones with the same names. Without this,
/// the picker would throw "No MaterialLocalizations found" there and would
/// ignore dark mode.
class CscHostScope extends StatelessWidget {
  /// Creates the scope.
  const CscHostScope({super.key, this.theme, required this.child});

  /// Overrides the theme of the app.
  final ThemeData? theme;

  /// The widget that needs the app's theme and localizations.
  final Widget child;

  /// The theme to use at [context].
  static ThemeData themeOf(BuildContext context, ThemeData? override) {
    if (override != null) return override;
    if (context.findAncestorWidgetOfExactType<Theme>() != null) {
      return Theme.of(context);
    }
    // No material_ui theme. The surrounding text color still tells whether the
    // app is showing a dark background.
    final color = DefaultTextStyle.of(context).style.color;
    final isDark = color == null
        ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
        : color.computeLuminance() > 0.5;
    return isDark ? _dark : _light;
  }

  /// Whether the app provides `material_ui` localizations at [context].
  static bool hasLocalizations(BuildContext context) =>
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) !=
      null;

  static final ThemeData _light = ThemeData();
  static final ThemeData _dark = ThemeData(brightness: Brightness.dark);

  @override
  Widget build(BuildContext context) {
    final data = themeOf(context, theme);
    Widget result = Material(type: MaterialType.transparency, child: child);
    if (!hasLocalizations(context)) {
      result = Localizations.override(
        context: context,
        delegates: GlobalMaterialLocalizations.delegates,
        child: result,
      );
    }
    return Theme(data: data, child: result);
  }
}
