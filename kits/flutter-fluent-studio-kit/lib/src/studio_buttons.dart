import 'package:fluent_ui/fluent_ui.dart';
import 'studio_button_helpers.dart';
import 'studio_skin.dart';

abstract interface class _ControlConfig {
  double get radius;
  double get bevelWidth;
  bool get isOutlined;
  bool get hoverOnlySurface;
  Color? get baseColor;
  Color? get accentColor;
  StudioSurfaceTextureSpec? get texture;
  ButtonStyle? resolveThemeStyle(BuildContext context);
  ButtonStyle resolveDefaultStyle(BuildContext context);
}

class _SkinControlButtonState extends State<BaseButton> {
  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasFluentTheme(context));
    final cfg = widget as _ControlConfig;
    final theme = FluentTheme.of(context);
    final skin = StudioSkinScope.of(context);
    final p = skin.palette;

    final widgetStyle = widget.style;
    final themeStyle = cfg.resolveThemeStyle(context);
    final defaultStyle = cfg.resolveDefaultStyle(context);
    T? eff<T>(T? Function(ButtonStyle? s) get) =>
        get(widgetStyle) ?? get(themeStyle) ?? get(defaultStyle);

    return HoverButton(
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      onPressed: widget.onPressed,
      onLongPress: widget.onLongPress,
      focusEnabled: widget.focusable,
      onTapDown: widget.onTapDown,
      onTapUp: widget.onTapUp,
      builder: (context, states) {
        T? resolve<T>(WidgetStateProperty<T?>? Function(ButtonStyle? s) get) =>
            eff((s) => get(s)?.resolve(states));
        final bool disabled = states.contains(WidgetState.disabled);
        final bool pressed = states.contains(WidgetState.pressed);
        final bool hovered = states.contains(WidgetState.hovered);
        final Color accent = cfg.accentColor ?? p.accent;

        final Color defaultInk = cfg.isOutlined
            ? (disabled ? accent.withValues(alpha: 0.42) : accent)
            : (disabled
                ? p.ink.withValues(alpha: 0.42)
                : (pressed ? p.ink.withValues(alpha: 0.80) : p.ink));
        final callerFg = widgetStyle?.foregroundColor?.resolve(states);
        final callerTxt = widgetStyle?.textStyle?.resolve(states)?.color;
        final usePaletteInk = skin.controlUsesPaletteInk;

        final content = buildStudioButtonLabel(
          context: context,
          child: widget.child,
          padding: resolveButtonPadding(theme, resolve((s) => s?.padding)),
          iconColor: usePaletteInk
              ? (callerFg ?? defaultInk)
              : resolve((s) => s?.foregroundColor),
          textColor: usePaletteInk
              ? (callerTxt ?? callerFg ?? defaultInk)
              : (resolve((s) => s?.textStyle)?.color ??
                  resolve((s) => s?.foregroundColor)),
          textStyle: theme.typography.body?.merge(resolve((s) => s?.textStyle)),
          iconSize: resolve((s) => s?.iconSize),
          defaultWeight: cfg.isOutlined ? FontWeight.w600 : FontWeight.w500,
        );

        final body = skin.buildControlSurface(
          context,
          StudioControlSpec(
            radius: cfg.radius,
            bevelWidth: cfg.bevelWidth,
            baseColor: cfg.baseColor,
            accentColor: accent,
            hovered: hovered,
            pressed: pressed,
            disabled: disabled,
            outlined: cfg.isOutlined,
            hoverOnlySurface: cfg.hoverOnlySurface,
            texture: cfg.texture,
          ),
          content,
        );

        return Semantics(
          container: true,
          button: true,
          enabled: widget.enabled,
          child: FocusBorder(
            focused: states.contains(WidgetState.focused),
            child: body,
          ),
        );
      },
    );
  }
}

/// LSP-compliant [Button] subclass delegating surface rendering to [StudioSkin].
class StudioButton extends Button implements _ControlConfig {
  const StudioButton({
    required super.child,
    required super.onPressed,
    super.key,
    super.onLongPress,
    super.onTapDown,
    super.onTapUp,
    super.focusNode,
    super.autofocus = false,
    super.style,
    super.focusable = true,
    this.radius = 7.0,
    this.baseColor,
    this.accentColor,
    this.bevelWidth = 9.0,
    this.texture,
  });

  @override
  final double radius;
  @override
  final Color? baseColor;
  @override
  final Color? accentColor;
  @override
  final double bevelWidth;
  @override
  final StudioSurfaceTextureSpec? texture;
  @override
  bool get isOutlined => false;
  @override
  bool get hoverOnlySurface => false;
  @override
  ButtonStyle? resolveThemeStyle(BuildContext context) => themeStyleOf(context);
  @override
  ButtonStyle resolveDefaultStyle(BuildContext context) => defaultStyleOf(context);

  @override
  State<BaseButton> createState() => _SkinControlButtonState();
}

/// LSP-compliant [OutlinedButton] subclass delegating surface rendering to [StudioSkin].
class StudioOutlinedButton extends OutlinedButton implements _ControlConfig {
  const StudioOutlinedButton({
    required super.child,
    required super.onPressed,
    super.key,
    super.onLongPress,
    super.onTapDown,
    super.onTapUp,
    super.focusNode,
    super.autofocus = false,
    super.style,
    super.focusable = true,
    this.radius = 7.0,
    this.accentColor,
    this.texture,
  });

  @override
  final double radius;
  @override
  final Color? accentColor;
  @override
  final StudioSurfaceTextureSpec? texture;
  @override
  double get bevelWidth => 7.5;
  @override
  Color? get baseColor => null;
  @override
  bool get isOutlined => true;
  @override
  bool get hoverOnlySurface => true;
  @override
  ButtonStyle? resolveThemeStyle(BuildContext context) => themeStyleOf(context);
  @override
  ButtonStyle resolveDefaultStyle(BuildContext context) => defaultStyleOf(context);

  @override
  State<BaseButton> createState() => _SkinControlButtonState();
}

/// LSP-compliant [IconButton] subclass delegating surface rendering to [StudioSkin].
class StudioIconButton extends IconButton implements _ControlConfig {
  const StudioIconButton({
    required super.icon,
    required super.onPressed,
    super.key,
    super.onLongPress,
    super.onTapDown,
    super.onTapUp,
    super.focusNode,
    super.autofocus = false,
    super.style,
    super.focusable = true,
    super.iconButtonMode,
    this.radius = 6.0,
    this.showSurface = false,
    this.accentColor,
    this.texture,
  });

  @override
  final double radius;
  final bool showSurface;
  @override
  final Color? accentColor;
  @override
  final StudioSurfaceTextureSpec? texture;
  @override
  double get bevelWidth => 6.5;
  @override
  Color? get baseColor => null;
  @override
  bool get isOutlined => false;
  @override
  bool get hoverOnlySurface => !showSurface;
  @override
  ButtonStyle? resolveThemeStyle(BuildContext context) => themeStyleOf(context);
  @override
  ButtonStyle resolveDefaultStyle(BuildContext context) => defaultStyleOf(context);

  @override
  State<BaseButton> createState() => _SkinControlButtonState();
}

/// LSP-compliant [FilledButton] subclass delegating surface rendering to [StudioSkin].
class StudioFilledButton extends FilledButton {
  const StudioFilledButton({
    required super.child,
    required super.onPressed,
    super.key,
    super.onLongPress,
    super.onTapDown,
    super.onTapUp,
    super.focusNode,
    super.autofocus = false,
    super.style,
    super.focusable = true,
    this.radius = 7.0,
    this.tint,
    this.texture,
  });

  final double radius;
  final Color? tint;
  final StudioSurfaceTextureSpec? texture;

  @override
  State<BaseButton> createState() => _StudioFilledButtonState();
}

class _StudioFilledButtonState extends State<BaseButton> {
  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasFluentTheme(context));
    final self = widget as StudioFilledButton;
    final theme = FluentTheme.of(context);
    final skin = StudioSkinScope.of(context);

    final widgetStyle = self.style;
    final themeStyle = self.themeStyleOf(context);
    final defaultStyle = self.defaultStyleOf(context);
    T? eff<T>(T? Function(ButtonStyle? s) get) =>
        get(widgetStyle) ?? get(themeStyle) ?? get(defaultStyle);

    return HoverButton(
      autofocus: self.autofocus,
      focusNode: self.focusNode,
      onPressed: self.onPressed,
      onLongPress: self.onLongPress,
      focusEnabled: self.focusable,
      onTapDown: self.onTapDown,
      onTapUp: self.onTapUp,
      builder: (context, states) {
        T? resolve<T>(WidgetStateProperty<T?>? Function(ButtonStyle? s) get) =>
            eff((s) => get(s)?.resolve(states));
        final bool disabled = states.contains(WidgetState.disabled);
        final bool pressed = states.contains(WidgetState.pressed);
        final bool hovered = states.contains(WidgetState.hovered);

        final Color defaultFg = skin.primaryPrefersLightInk
            ? (disabled
                ? const Color(0x80FFFFFF)
                : (pressed ? const Color(0xD9FFFFFF) : const Color(0xFFFFFFFF)))
            : (disabled ? const Color(0x660F172A) : const Color(0xFF0F172A));
        final callerFg = widgetStyle?.foregroundColor?.resolve(states);
        final callerTxt = widgetStyle?.textStyle?.resolve(states)?.color;

        final content = buildStudioButtonLabel(
          context: context,
          child: self.child,
          padding: resolveButtonPadding(theme, resolve((s) => s?.padding)),
          iconColor: callerFg ?? defaultFg,
          textColor: callerTxt ?? callerFg ?? defaultFg,
          textStyle: theme.typography.body?.merge(resolve((s) => s?.textStyle)),
          iconSize: resolve((s) => s?.iconSize),
          defaultWeight: FontWeight.w600,
        );

        final body = skin.buildPrimarySurface(
          context,
          StudioPrimarySpec(
            radius: self.radius,
            tint: self.tint,
            hovered: hovered,
            pressed: pressed,
            disabled: disabled,
            texture: self.texture,
          ),
          content,
        );

        return Semantics(
          container: true,
          button: true,
          enabled: self.enabled,
          child: FocusBorder(
            focused: states.contains(WidgetState.focused),
            child: body,
          ),
        );
      },
    );
  }
}

/// Interactive toggle pill built on Fluent UI's `HoverButton` + `FocusBorder`,
/// delegating surface rendering to [StudioSkin].
class StudioTogglePill extends StatelessWidget {
  const StudioTogglePill({
    super.key,
    required this.child,
    required this.selected,
    required this.onPressed,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.radius = 6.0,
    this.texture,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onPressed;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final StudioSurfaceTextureSpec? texture;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    return HoverButton(
      onPressed: onPressed,
      builder: (context, states) {
        final body = skin.buildControlSurface(
          context,
          StudioControlSpec(
            radius: radius,
            bevelWidth: 7.0,
            accentColor: accentColor,
            selected: selected,
            hoverOnlySurface: !selected,
            hovered: states.contains(WidgetState.hovered),
            pressed: states.contains(WidgetState.pressed),
            disabled: states.contains(WidgetState.disabled),
            texture: texture,
          ),
          Padding(padding: padding, child: child),
        );
        return Semantics(
          container: true,
          button: true,
          toggled: selected,
          enabled: onPressed != null,
          child: FocusBorder(
            focused: states.contains(WidgetState.focused),
            child: body,
          ),
        );
      },
    );
  }
}
