import 'package:fluent_ui/fluent_ui.dart';
import 'studio_button_helpers.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

TextStyle _resolvePlaceholderStyle(
  BuildContext context,
  TextStyle? explicit,
  TextStyle? fieldStyle,
) {
  return explicit ??
      TextStyle(
        fontSize: fieldStyle?.fontSize,
        fontFamily: fieldStyle?.fontFamily,
        fontFamilyFallback: fieldStyle?.fontFamilyFallback,
        fontWeight: FontWeight.w500,
        color: StudioSkinScope.of(context).palette.muted,
      );
}

/// Wraps Fluent UI's real [TextBox] inside a recessed [StudioWell]
/// preserving 100% of IME, cursor, selection, focus bar, and semantics.
class StudioTextBox extends StatelessWidget {
  const StudioTextBox({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.prefix,
    this.suffix,
    this.padding = kTextBoxPadding,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final int? maxLines;
  final int? minLines;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefix;
  final Widget? suffix;
  final EdgeInsetsGeometry padding;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return StudioWell(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      depth: 0.65,
      isInput: true,
      child: TextBox(
        controller: controller,
        focusNode: focusNode,
        placeholder: placeholder,
        placeholderStyle: _resolvePlaceholderStyle(context, placeholderStyle, style),
        style: style,
        maxLines: maxLines,
        minLines: minLines,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        prefix: prefix,
        suffix: suffix,
        padding: padding,
        highlightColor: highlightColor,
        unfocusedColor: const Color(0x00000000),
        decoration: kTransparentInputDecoration,
      ),
    );
  }
}

/// Wraps Fluent UI's real [PasswordBox] inside a recessed [StudioWell].
class StudioPasswordBox extends StatelessWidget {
  const StudioPasswordBox({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.revealMode = PasswordRevealMode.peek,
    this.leadingIcon,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.padding = kTextBoxPadding,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final PasswordRevealMode revealMode;
  final Widget? leadingIcon;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final EdgeInsetsGeometry padding;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return StudioWell(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      depth: 0.65,
      isInput: true,
      child: PasswordBox(
        controller: controller,
        focusNode: focusNode,
        placeholder: placeholder,
        placeholderStyle: _resolvePlaceholderStyle(context, placeholderStyle, style),
        style: style,
        revealMode: revealMode,
        leadingIcon: leadingIcon,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        padding: padding,
        highlightColor: highlightColor,
        unfocusedColor: const Color(0x00000000),
        decoration: kTransparentInputDecoration,
      ),
    );
  }
}

/// Wraps Fluent UI's real [NumberBox] inside a recessed [StudioWell].
class StudioNumberBox<T extends num> extends StatelessWidget {
  const StudioNumberBox({
    super.key,
    required this.value,
    required this.onChanged,
    this.onTextChange,
    this.focusNode,
    this.mode = SpinButtonPlacementMode.compact,
    this.clearButton = true,
    this.smallChange = 1,
    this.largeChange = 10,
    this.precision,
    this.min,
    this.max,
    this.allowExpressions = false,
    this.leadingIcon,
    this.autofocus = false,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.highlightColor,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final T? value;
  final ValueChanged<T?>? onChanged;
  final ValueChanged<String>? onTextChange;
  final FocusNode? focusNode;
  final SpinButtonPlacementMode mode;
  final bool clearButton;
  final num smallChange;
  final num largeChange;
  final int? precision;
  final num? min;
  final num? max;
  final bool allowExpressions;
  final Widget? leadingIcon;
  final bool autofocus;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final Color? highlightColor;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return StudioWell(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      depth: 0.65,
      isInput: true,
      child: NumberBox<T>(
        value: value,
        onChanged: onChanged,
        onTextChange: onTextChange,
        focusNode: focusNode,
        mode: mode,
        clearButton: clearButton,
        smallChange: smallChange,
        largeChange: largeChange,
        precision: precision,
        min: min,
        max: max,
        allowExpressions: allowExpressions,
        leadingIcon: leadingIcon,
        autofocus: autofocus,
        placeholder: placeholder,
        placeholderStyle: _resolvePlaceholderStyle(context, placeholderStyle, style),
        style: style,
        highlightColor: highlightColor,
        decoration: kTransparentInputDecoration,
      ),
    );
  }
}

/// Wraps Fluent UI's real [ComboBox] inside a recessed [StudioWell]
/// by stripping the inner trigger button decoration via scoped [ButtonTheme].
class StudioComboBox<T> extends StatelessWidget {
  const StudioComboBox({
    super.key,
    required this.items,
    this.selectedItemBuilder,
    this.value,
    this.placeholder,
    this.disabledPlaceholder,
    this.onChanged,
    this.onTap,
    this.isExpanded = false,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.popupColor,
    this.popupConstraints,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final List<ComboBoxItem<T>>? items;
  final ComboBoxBuilder? selectedItemBuilder;
  final T? value;
  final Widget? placeholder;
  final Widget? disabledPlaceholder;
  final ValueChanged<T?>? onChanged;
  final VoidCallback? onTap;
  final bool isExpanded;
  final TextStyle? style;
  final FocusNode? focusNode;
  final bool autofocus;
  final Color? popupColor;
  final BoxConstraints? popupConstraints;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  static const ButtonStyle _transparentTriggerStyle = ButtonStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(Color(0x00000000)),
    shape: WidgetStatePropertyAll<ShapeBorder>(
      RoundedRectangleBorder(side: BorderSide.none),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return StudioWell(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      depth: 0.65,
      isInput: true,
      child: ButtonTheme(
        data: const ButtonThemeData(defaultButtonStyle: _transparentTriggerStyle),
        child: ComboBox<T>(
          items: items,
          selectedItemBuilder: selectedItemBuilder,
          value: value,
          placeholder: placeholder,
          disabledPlaceholder: disabledPlaceholder,
          onChanged: onChanged,
          onTap: onTap,
          isExpanded: isExpanded,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          popupColor: popupColor ?? p.surface,
          popupConstraints: popupConstraints,
        ),
      ),
    );
  }
}
