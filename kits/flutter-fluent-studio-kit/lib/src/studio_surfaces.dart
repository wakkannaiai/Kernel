import 'package:fluent_ui/fluent_ui.dart';
import 'kernel_material.dart';
import 'studio_skin.dart';

/// LSP-compliant [Card] subclass delegating surface rendering to [StudioSkin].
class StudioCard extends Card {
  const StudioCard({
    required super.child,
    super.key,
    super.padding = const EdgeInsets.all(16),
    super.margin,
    super.backgroundColor,
    super.borderColor,
    super.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.accentColor,
    this.selected = false,
    this.beamHighlight = false,
    this.cornerOrnament = false,
    this.glassBanner = false,
    this.elevated = true,
    this.ignoreDefaultMaterial = false,
    this.texture,
    this.material,
  });

  final Color? accentColor;
  final bool selected;
  final bool beamHighlight;
  final bool cornerOrnament;
  final bool glassBanner;
  final bool elevated;
  final bool ignoreDefaultMaterial;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final double radius =
        borderRadius.resolve(Directionality.of(context)).topLeft.x;

    final surface = skin.buildCardSurface(
      context,
      StudioCardSpec(
        radius: radius,
        padding: padding,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        accentColor: accentColor,
        selected: selected,
        beamHighlight: beamHighlight,
        cornerOrnament: cornerOrnament,
        glassBanner: glassBanner,
        elevated: elevated,
        ignoreDefaultMaterial: ignoreDefaultMaterial,
        texture: texture,
        material: material,
      ),
      child,
    );

    if (margin != null) {
      return Padding(padding: margin!, child: surface);
    }
    return surface;
  }
}

/// LSP-compliant [Card] subclass representing a recessed cavity delegated to [StudioSkin].
class StudioWell extends Card {
  const StudioWell({
    required super.child,
    super.key,
    super.padding = const EdgeInsets.all(12),
    super.margin,
    super.backgroundColor,
    super.borderColor,
    super.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.accentColor,
    this.depth = 1.0,
    this.width,
    this.isInput = false,
    this.texture,
    this.material,
  });

  final Color? accentColor;
  final double depth;
  final double? width;
  final bool isInput;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final double radius =
        borderRadius.resolve(Directionality.of(context)).topLeft.x;

    Widget well = skin.buildWellSurface(
      context,
      StudioWellSpec(
        radius: radius,
        padding: padding,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        accentColor: accentColor,
        depth: depth,
        isInput: isInput,
        texture: texture,
        material: material,
      ),
      child,
    );

    if (width != null) {
      well = SizedBox(width: width, child: well);
    }
    if (margin != null) {
      return Padding(padding: margin!, child: well);
    }
    return well;
  }
}

/// Chrome bar container for toolbars, headers, footers, and sidebars,
/// delegating optical styling (blur vs solid) to [StudioSkin].
class StudioChromeBar extends StatelessWidget {
  const StudioChromeBar({
    super.key,
    required this.child,
    this.surfaceColor,
    this.padding,
    this.width,
    this.border,
    this.blurSigma = 12.0,
  });

  final Widget child;
  final Color? surfaceColor;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final Border? border;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    return StudioSkinScope.of(context).buildChromeBar(
      context,
      StudioChromeSpec(
        surfaceColor: surfaceColor,
        border: border,
        padding: padding,
        width: width,
        blurSigma: blurSigma,
      ),
      child,
    );
  }
}

/// LSP-compliant [Divider] subclass delegating hairline or ornamental rendering to [StudioSkin].
class StudioDivider extends Divider {
  const StudioDivider({
    super.key,
    super.direction = Axis.horizontal,
    super.style,
    super.size,
    this.ornamentIndex,
    this.accentColor,
  });

  final int? ornamentIndex;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return StudioSkinScope.of(context).buildDivider(
      context,
      StudioDividerSpec(
        direction: direction,
        ornamentIndex: ornamentIndex,
        thickness: style?.thickness ?? 1.0,
        size: size,
        margin: style?.horizontalMargin,
        accentColor: accentColor,
      ),
    );
  }
}

/// Emblem / brand seal widget delegating concrete rendering (SVG vs flat monogram) to [StudioSkin].
class StudioEmblem extends StatelessWidget {
  const StudioEmblem({
    super.key,
    this.emblemId = 'default',
    this.size = 32.0,
    this.accentColor,
  });

  final String emblemId;
  final double size;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return StudioSkinScope.of(context).buildEmblem(
      context,
      StudioEmblemSpec(
        emblemId: emblemId,
        size: size,
        accentColor: accentColor,
      ),
    );
  }
}

/// Textured/ambient backdrop container delegating rendering to [StudioSkin].
class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({
    super.key,
    required this.patternId,
    required this.baseColor,
    required this.child,
    this.ambientKind = StudioAmbientKind.mica,
    this.strength = 0.06,
    this.useRelief = true,
  });

  final String patternId;
  final Color baseColor;
  final StudioAmbientKind ambientKind;
  final double strength;
  final bool useRelief;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return StudioSkinScope.of(context).buildBackdrop(
      context,
      StudioBackdropSpec(
        patternId: patternId,
        baseColor: baseColor,
        ambientKind: ambientKind,
        strength: strength,
        useRelief: useRelief,
      ),
      child,
    );
  }
}

/// Compact semantic tag or status pill delegating surface rendering (shader + texture) to [StudioSkin].
class StudioSurfaceBadge extends StatelessWidget {
  const StudioSurfaceBadge({
    super.key,
    required this.child,
    this.accentColor,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    this.margin,
    this.radius = 6.0,
    this.texture,
    this.material,
    this.ignoreDefaultMaterial = false,
  });

  final Widget child;
  final Color? accentColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;
  final bool ignoreDefaultMaterial;

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final p = skin.palette;
    final tint = accentColor ?? p.accent;
    final bg = backgroundColor ?? Color.lerp(p.surface, tint, p.isDark ? 0.22 : 0.12)!;
    final border = borderColor ?? tint.withValues(alpha: 0.45);
    final badge = skin.buildCardSurface(
      context,
      StudioCardSpec(
        radius: radius,
        padding: padding,
        backgroundColor: bg,
        borderColor: border,
        borderWidth: borderWidth,
        accentColor: tint,
        elevated: false,
        isBadge: true,
        ignoreDefaultMaterial: ignoreDefaultMaterial,
        texture: texture,
        material: material,
      ),
      child,
    );
    if (margin != null) {
      return Padding(padding: margin!, child: badge);
    }
    return badge;
  }
}
