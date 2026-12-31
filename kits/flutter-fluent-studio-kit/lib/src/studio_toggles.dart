import 'package:fluent_ui/fluent_ui.dart';
import 'studio_skin.dart';

/// Toggle switch pairing Fluent's `HoverButton` + `FocusBorder` + `Semantics`
/// with the visual implementation supplied by [StudioSkin].
class StudioToggleSwitch extends StatelessWidget {
  const StudioToggleSwitch({
    super.key,
    required this.checked,
    required this.onChanged,
    this.content,
    this.leadingContent = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.width = 50.0,
    this.height = 24.0,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final Widget? content;
  final bool leadingContent;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final bool enabled = onChanged != null;

    return HoverButton(
      autofocus: autofocus,
      focusNode: focusNode,
      onPressed: enabled ? () => onChanged!(!checked) : null,
      semanticLabel: semanticLabel,
      builder: (context, states) {
        final visual = skin.buildSwitchVisual(
          context,
          StudioSwitchSpec(
            checked: checked,
            enabled: enabled,
            hovered: states.contains(WidgetState.hovered),
            pressed: states.contains(WidgetState.pressed),
            width: width,
            height: height,
          ),
        );

        final Widget row = content == null
            ? visual
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: leadingContent
                    ? [content!, const SizedBox(width: 10), visual]
                    : [visual, const SizedBox(width: 10), content!],
              );

        return Semantics(
          container: true,
          toggled: checked,
          enabled: enabled,
          label: semanticLabel,
          child: FocusBorder(
            focused: states.contains(WidgetState.focused),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
              child: row,
            ),
          ),
        );
      },
    );
  }
}

/// LSP-compliant [Checkbox] subclass supporting tristate indicators via [StudioSkin].
class StudioCheckbox extends Checkbox {
  const StudioCheckbox({
    required super.checked,
    required super.onChanged,
    super.key,
    super.style,
    super.content,
    super.semanticLabel,
    super.focusNode,
    super.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final bool enabled = onChanged != null;
    final bool isActive = checked == true || checked == null;

    void handleTap() {
      if (!enabled) return;
      onChanged!(checked == true ? false : true);
    }

    return HoverButton(
      autofocus: autofocus,
      focusNode: focusNode,
      onPressed: enabled ? handleTap : null,
      semanticLabel: semanticLabel,
      builder: (context, states) {
        final indicator = skin.buildIndicatorVisual(
          context,
          StudioIndicatorSpec(
            shape: StudioIndicatorShape.checkbox,
            active: isActive,
            indeterminate: checked == null,
            hovered: states.contains(WidgetState.hovered),
            pressed: states.contains(WidgetState.pressed),
            disabled: !enabled,
            accentColor: skin.palette.accent,
          ),
        );

        final Widget row = content == null
            ? indicator
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [indicator, const SizedBox(width: 8), content!],
              );

        return Semantics(
          container: true,
          checked: checked == true,
          mixed: checked == null,
          enabled: enabled,
          label: semanticLabel,
          child: FocusBorder(
            focused: states.contains(WidgetState.focused),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
              child: row,
            ),
          ),
        );
      },
    );
  }
}

/// LSP-compliant [RadioButton] subclass built over Flutter's [RawRadio] and
/// [RadioGroup], delegating ring visuals to [StudioSkin].
class StudioRadioButton<T> extends RadioButton<T> {
  const StudioRadioButton({
    required super.value,
    super.key,
    super.style,
    super.content,
    super.semanticLabel,
    super.focusNode,
    super.autofocus = false,
    super.enabled = true,
    super.groupRegistry,
    super.toggleable = false,
  });

  @override
  State<RadioButton<T>> createState() => _StudioRadioButtonState<T>();
}

class _StudioRadioButtonState<T> extends State<RadioButton<T>> {
  FocusNode? _internalFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void dispose() {
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    return RawRadio<T>(
      value: widget.value,
      mouseCursor: const WidgetStatePropertyAll(MouseCursor.defer),
      toggleable: widget.toggleable,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      groupRegistry: widget.groupRegistry ?? RadioGroup.maybeOf<T>(context),
      enabled: widget.enabled,
      builder: (context, state) {
        final bool checked = state.states.contains(WidgetState.selected);
        final indicator = skin.buildIndicatorVisual(
          context,
          StudioIndicatorSpec(
            shape: StudioIndicatorShape.radio,
            active: checked,
            hovered: state.states.contains(WidgetState.hovered),
            pressed: state.states.contains(WidgetState.pressed),
            disabled: !widget.enabled || state.states.contains(WidgetState.disabled),
            accentColor: skin.palette.accent,
          ),
        );

        final Widget row = widget.content == null
            ? indicator
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [indicator, const SizedBox(width: 8), widget.content!],
              );

        return Semantics(
          label: widget.semanticLabel,
          child: FocusBorder(
            focused: state.states.contains(WidgetState.focused),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
              child: row,
            ),
          ),
        );
      },
    );
  }
}
