import 'package:material_ui/material_ui.dart';

import 'details.dart';

/// The default look of a field: the selected name with an arrow.
class SelectorField extends StatelessWidget {
  /// Creates a field.
  const SelectorField({
    super.key,
    required this.details,
    this.flag,
    this.hasError = false,
    this.errorText,
    this.inputDecoration,
    this.height,
    this.padding,
    this.textStyle,
    this.labelStyle,
    this.decoration,
    this.disabledDecoration,
    this.icon,
    this.clearTooltip,
  });

  /// What to show.
  final CscFieldDetails details;

  /// The flag in front of the name.
  final Widget? flag;

  /// Whether to outline the field in the error color.
  final bool hasError;

  /// Draws the field like a text field.
  final InputDecoration? inputDecoration;

  /// Fixed height.
  final double? height;

  /// Message for [inputDecoration] to show below the field.
  final String? errorText;

  /// Space around the text.
  final EdgeInsetsGeometry? padding;

  /// Style of the selected name.
  final TextStyle? textStyle;

  /// Style of the label.
  final TextStyle? labelStyle;

  /// Decoration while enabled.
  final BoxDecoration? decoration;

  /// Decoration while disabled.
  final BoxDecoration? disabledDecoration;

  /// Replaces the arrow.
  final Widget? icon;

  /// Tooltip of the clear button.
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = details.isEnabled;
    final text = details.text;

    var box = enabled
        ? decoration ??
              BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: colors.surface,
                border: Border.all(color: colors.outlineVariant),
              )
        : disabledDecoration ??
              BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: colors.onSurface.withValues(alpha: 0.06),
                border: Border.all(color: Colors.transparent),
              );
    if (hasError) box = box.copyWith(border: Border.all(color: colors.error));

    final base = theme.textTheme.bodyMedium ?? const TextStyle();
    final style = text != null
        ? textStyle ?? base
        : labelStyle ??
              textStyle ??
              base.copyWith(
                color: colors.onSurfaceVariant.withValues(
                  alpha: enabled ? 1 : 0.6,
                ),
              );

    final Widget end = details.clear != null
        ? IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: clearTooltip,
            onPressed: details.clear,
          )
        : IconTheme.merge(
            data: IconThemeData(
              color: enabled ? colors.onSurfaceVariant : theme.disabledColor,
            ),
            child: icon ?? const Icon(Icons.keyboard_arrow_down_rounded),
          );
    if (inputDecoration case final decoration?) {
      return _buildInput(
        decoration,
        theme.textTheme.bodyLarge ?? const TextStyle(),
        end,
      );
    }

    final radius = box.borderRadius?.resolve(Directionality.of(context));
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: details.label,
      value: text,
      child: Ink(
        decoration: box,
        child: InkWell(
          onTap: details.open,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: height == null
                ? const BoxConstraints(minHeight: 48)
                : BoxConstraints.tightFor(height: height),
            child: Padding(
              padding:
                  padding ?? const EdgeInsetsDirectional.fromSTEB(12, 0, 8, 0),
              child: Row(
                children: [
                  if (flag case final flag?)
                    ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: flag,
                      ),
                    ),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(
                        text ?? details.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                  ),
                  end,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput(InputDecoration decoration, TextStyle base, Widget end) {
    final text = details.text;
    final border = decoration.border;
    return Semantics(
      container: true,
      button: true,
      enabled: details.isEnabled,
      label: details.label,
      value: text,
      child: InkWell(
        onTap: details.open,
        borderRadius: border is OutlineInputBorder ? border.borderRadius : null,
        child: SizedBox(
          // A message needs room below a field of fixed height.
          height: errorText == null || height == null ? height : height! + 24,
          child: InputDecorator(
            isEmpty: text == null,
            expands: height != null,
            textAlignVertical: TextAlignVertical.center,
            decoration: decoration.copyWith(
              enabled: details.isEnabled,
              labelText: decoration.label == null
                  ? decoration.labelText ?? details.label
                  : null,
              labelStyle: decoration.labelStyle ?? labelStyle,
              contentPadding: decoration.contentPadding ?? padding,
              suffixIcon: decoration.suffixIcon == null || details.clear != null
                  ? end
                  : null,
              errorText: errorText,
              // Marks a field whose message is elsewhere.
              enabledBorder: hasError ? decoration.errorBorder : null,
            ),
            child: text == null
                ? null
                : ExcludeSemantics(
                    child: Row(
                      spacing: 8,
                      children: [
                        ?flag,
                        Expanded(
                          child: Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle ?? base,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
