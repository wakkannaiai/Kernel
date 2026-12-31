import 'package:fluent_ui/fluent_ui.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// LSP-compliant [FlyoutContent] subclass delegating surface rendering to [StudioCard].
class StudioFlyoutContent extends FlyoutContent {
  const StudioFlyoutContent({
    required super.child,
    super.key,
    super.color,
    super.shape,
    super.padding = const EdgeInsetsDirectional.all(14),
    super.shadowColor = Colors.black,
    super.elevation = 8.0,
    super.constraints = kFlyoutMinConstraints,
    super.useAcrylic = true,
    this.radius = 10.0,
    this.borderColor,
    this.texture,
  });

  final double radius;
  final Color? borderColor;
  final StudioSurfaceTextureSpec? texture;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: constraints,
      child: StudioCard(
        borderRadius: BorderRadius.circular(radius),
        padding: padding,
        backgroundColor: color,
        borderColor: borderColor,
        texture: texture,
        child: child,
      ),
    );
  }
}

/// Interactive menu or list row delegating hover, selection, shader, and texture states to [StudioSkin].
class StudioMenuItem extends StatelessWidget {
  const StudioMenuItem({
    super.key,
    required this.child,
    this.onPressed,
    this.selected = false,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    this.margin = const EdgeInsets.symmetric(vertical: 1.5),
    this.radius = 6.0,
    this.texture,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool selected;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final StudioSurfaceTextureSpec? texture;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    return Padding(
      padding: margin,
      child: HoverButton(
        onPressed: onPressed,
        builder: (context, states) {
          final body = skin.buildControlSurface(
            context,
            StudioControlSpec(
              radius: radius,
              bevelWidth: 6.5,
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
            button: true,
            selected: selected,
            enabled: onPressed != null,
            child: FocusBorder(
              focused: states.contains(WidgetState.focused),
              child: body,
            ),
          );
        },
      ),
    );
  }
}

/// Wraps Fluent UI's real [MenuFlyout] inside [StudioCard] + [DisableAcrylic]
/// so items, separators, sub-menus, keyboard navigation, and positioning remain
/// 100% native without double-layering an Acrylic frame.
class StudioMenuFlyout extends StatelessWidget {
  const StudioMenuFlyout({
    super.key,
    this.items = const [],
    this.color,
    this.constraints,
    this.itemMargin = kDefaultMenuItemMargin,
    this.radius = 10.0,
  });

  final List<MenuFlyoutItemBase> items;
  final Color? color;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry itemMargin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: color,
      child: DisableAcrylic(
        child: MenuFlyout(
          items: items,
          color: const Color(0x00000000),
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          elevation: 0.0,
          constraints: constraints,
          itemMargin: itemMargin,
        ),
      ),
    );
  }
}
