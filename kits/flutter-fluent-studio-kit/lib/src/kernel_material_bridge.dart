import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'kernel_material.dart';
import 'kernel_texture.dart';
import 'studio_skin.dart';

/// Maps a semantic [KernelMaterialColorToken] onto a concrete color from [StudioSkinPalette].
Color? resolveKernelMaterialColor(
  KernelMaterialColorToken? token,
  StudioSkinPalette palette,
) {
  if (token == null) return null;
  return switch (token) {
    KernelMaterialColorToken.transparent => const Color(0x00000000),
    KernelMaterialColorToken.canvas => palette.canvas,
    KernelMaterialColorToken.surface => palette.surface,
    KernelMaterialColorToken.wellSurface => palette.wellSurface,
    KernelMaterialColorToken.border => palette.border,
    KernelMaterialColorToken.ink => palette.ink,
    KernelMaterialColorToken.inkSecondary => palette.inkSecondary,
    KernelMaterialColorToken.muted => palette.muted,
    KernelMaterialColorToken.accent => palette.accent,
    KernelMaterialColorToken.positive => palette.positive,
    KernelMaterialColorToken.warning => palette.warning,
    KernelMaterialColorToken.danger => palette.danger,
    KernelMaterialColorToken.onAccent => const Color(0xFFFFFFFF),
  };
}

/// Maps a [KernelTextureWrapMode] onto Flutter's native [TileMode].
TileMode resolveFlutterTileMode(KernelTextureWrapMode mode) => switch (mode) {
      KernelTextureWrapMode.repeat => TileMode.repeated,
      KernelTextureWrapMode.clamp => TileMode.clamp,
      KernelTextureWrapMode.mirror => TileMode.mirror,
    };

/// Maps a [KernelTextureFilterMode] onto Flutter's native [FilterQuality].
FilterQuality resolveFlutterFilterQuality(KernelTextureFilterMode mode) => switch (mode) {
      KernelTextureFilterMode.nearest => FilterQuality.none,
      KernelTextureFilterMode.bilinear => FilterQuality.low,
      KernelTextureFilterMode.trilinear => FilterQuality.medium,
    };

/// Maps a [KernelTextureBlendMode] onto Flutter's native [BlendMode].
BlendMode resolveFlutterBlendMode(KernelTextureBlendMode mode) => switch (mode) {
      KernelTextureBlendMode.normal => BlendMode.srcOver,
      KernelTextureBlendMode.multiply => BlendMode.multiply,
      KernelTextureBlendMode.overlay => BlendMode.overlay,
      KernelTextureBlendMode.screen => BlendMode.screen,
      KernelTextureBlendMode.softLight => BlendMode.softLight,
    };

/// Converts the primary enabled surface/albedo [ITexture] into a [StudioSurfaceTextureSpec].
/// When an enabled `normal` texture slot is present, `useRelief` is automatically promoted.
StudioSurfaceTextureSpec? resolveStudioSurfaceTexture(IMaterial? material) {
  if (material == null) return null;
  final tex = material.getTexture(KernelMaterialTextureSlotKind.surface) ??
      material.getTexture(KernelMaterialTextureSlotKind.albedo);
  if (tex == null || !tex.enabled) return null;
  final normalTex = material.getTexture(KernelMaterialTextureSlotKind.normal);
  final hasNormal = normalTex != null && normalTex.enabled;
  return StudioSurfaceTextureSpec(
    patternId: tex.textureId,
    strength: tex.strength,
    useRelief: tex.useRelief || hasNormal,
    tileScale: tex.tileScale,
    opacity: tex.opacity,
  );
}

/// Inherited scope exposing an ancestor [IMaterial] and its revision counter.
class KernelMaterialScope extends InheritedWidget {
  const KernelMaterialScope({
    super.key,
    required this.material,
    required this.revision,
    required super.child,
  });

  final IMaterial material;
  final int revision;

  static KernelMaterialScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelMaterialScope>();
  }

  static KernelMaterialScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelMaterialScope found in context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(KernelMaterialScope oldWidget) =>
      material != oldWidget.material || revision != oldWidget.revision;
}

/// Subscribes to an [IMaterial], applies its resolved properties, and exposes it via [KernelMaterialScope].
class KernelMaterialBridge extends StatefulWidget {
  const KernelMaterialBridge({
    super.key,
    required this.material,
    required this.child,
    this.applySurface = true,
    this.suppressInnerBorder = false,
    this.suppressInnerPadding = false,
    this.wrapSurface,
    this.onMaterialChanged,
  });

  final IMaterial material;
  final Widget child;
  final bool applySurface;
  final bool suppressInnerBorder;
  final bool suppressInnerPadding;
  final Widget Function(Widget surface)? wrapSurface;
  final VoidCallback? onMaterialChanged;

  @override
  State<KernelMaterialBridge> createState() => _KernelMaterialBridgeState();
}

class _KernelMaterialBridgeState extends State<KernelMaterialBridge> {
  void Function()? _unsubscribe;
  int _revision = 0;
  bool _hasScaled = false;
  bool _hasOpacity = false;

  void _subscribe() {
    _unsubscribe?.call();
    _unsubscribe = widget.material.subscribe((_) {
      _revision += 1;
      if (mounted) setState(() {});
      widget.onMaterialChanged?.call();
    });
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelMaterialBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.material != widget.material) {
      _revision += 1;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _unsubscribe = null;
    super.dispose();
  }

  Widget _applySurface(
    BuildContext context,
    Widget current,
    IMaterial material,
    StudioSkin skin,
  ) {
    final props = material.properties;
    final hasActiveShader = material.shader != null && material.shader!.enabled;
    final hasActiveTexture = material.textures.any((e) => e.texture.enabled);
    final blurSigma = props.blurSigma ?? 0;
    final glowIntensity = props.glowIntensity ?? 0;
    final hasSurface = props.surfaceRole != null ||
        props.backgroundColorToken != null ||
        (props.elevation ?? 0) > 0 ||
        props.artStyle != null ||
        blurSigma > 0 ||
        glowIntensity > 0 ||
        hasActiveShader ||
        hasActiveTexture;
    if (!hasSurface) return current;

    final texture = resolveStudioSurfaceTexture(material);
    final bg = resolveKernelMaterialColor(props.backgroundColorToken, skin.palette);
    final borderColor = resolveKernelMaterialColor(props.borderColorToken, skin.palette);
    final defaultRadius = widget.suppressInnerBorder
        ? 0.0
        : (props.surfaceRole == KernelMaterialSurfaceRole.well ? 8.0 : 10.0);
    final defaultPadding = widget.suppressInnerPadding
        ? EdgeInsets.zero
        : (props.surfaceRole == KernelMaterialSurfaceRole.well
            ? const EdgeInsets.all(12)
            : const EdgeInsets.all(16));

    if (skin is StudioMaterialRenderer) {
      return (skin as StudioMaterialRenderer).buildMaterialSurface(
        context,
        StudioMaterialRenderSpec(
          material: material,
          radius: defaultRadius,
          padding: defaultPadding,
          backgroundColor: bg,
          borderColor: borderColor,
          accentColor: skin.palette.accent,
          borderWidth: widget.suppressInnerBorder ? 0.0 : (props.borderWidth ?? 1.0),
          elevated: (props.elevation ?? 0) > 0,
          suppressInnerBorder: widget.suppressInnerBorder,
          suppressInnerPadding: widget.suppressInnerPadding,
        ),
        current,
      );
    }

    Widget surface;
    switch (props.surfaceRole) {
      case KernelMaterialSurfaceRole.card:
        surface = skin.buildCardSurface(
          context,
          StudioCardSpec(
            radius: defaultRadius,
            padding: defaultPadding,
            backgroundColor: bg,
            borderColor: borderColor,
            borderWidth: widget.suppressInnerBorder ? 0.0 : (props.borderWidth ?? 1.0),
            elevated: (props.elevation ?? 0) > 0,
            texture: texture,
            material: material,
          ),
          current,
        );
      case KernelMaterialSurfaceRole.well:
        surface = skin.buildWellSurface(
          context,
          StudioWellSpec(
            radius: defaultRadius,
            padding: defaultPadding,
            backgroundColor: bg,
            borderColor: widget.suppressInnerBorder ? const Color(0x00000000) : borderColor,
            texture: texture,
            material: material,
          ),
          current,
        );
      default:
        final elev = props.elevation ?? 0;
        final fallbackBg = switch (props.surfaceRole) {
          KernelMaterialSurfaceRole.canvas => skin.palette.canvas,
          KernelMaterialSurfaceRole.surface => skin.palette.surface,
          KernelMaterialSurfaceRole.accent => skin.palette.accent,
          KernelMaterialSurfaceRole.danger => skin.palette.danger,
          _ => null,
        };
        final effectiveBg = bg ?? fallbackBg;
        final border = !widget.suppressInnerBorder && (props.borderWidth ?? 0) > 0
            ? Border.all(
                color: borderColor ?? skin.palette.border,
                width: props.borderWidth!,
              )
            : null;
        final shadows = elev > 0
            ? <BoxShadow>[
                BoxShadow(
                  color: const Color(0x1A000000),
                  blurRadius: elev * 3,
                  offset: Offset(0, elev),
                ),
              ]
            : null;
        surface = (effectiveBg == null && border == null && shadows == null)
            ? current
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: effectiveBg,
                  border: border,
                  boxShadow: shadows,
                ),
                child: current,
              );
    }

    if (blurSigma > 0) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(defaultRadius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: surface,
        ),
      );
    }
    if (glowIntensity > 0) {
      final glowAlpha = (glowIntensity * 0.45).clamp(0.0, 0.65);
      surface = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(defaultRadius),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: skin.palette.accent.withValues(alpha: glowAlpha),
              blurRadius: 8.0 + glowIntensity * 18.0,
              spreadRadius: glowIntensity * 1.5,
            ),
          ],
        ),
        child: surface,
      );
    }
    return surface;
  }

  @override
  Widget build(BuildContext context) {
    final material = widget.material;
    final props = material.properties;
    final skin = StudioSkinScope.of(context);
    final duration = Duration(milliseconds: props.transitionDurationMs ?? 0);

    var current = widget.child;
    final fgColor = resolveKernelMaterialColor(props.foregroundColorToken, skin.palette);
    if (fgColor != null) {
      current = DefaultTextStyle.merge(
        style: TextStyle(color: fgColor),
        child: IconTheme.merge(
          data: IconThemeData(color: fgColor),
          child: current,
        ),
      );
    }

    if (widget.applySurface) {
      current = _applySurface(context, current, material, skin);
    }

    if (widget.wrapSurface != null) {
      current = widget.wrapSurface!(current);
    }

    if (props.scale != null || _hasScaled) {
      _hasScaled = true;
      current = AnimatedScale(
        scale: props.scale ?? 1.0,
        duration: duration,
        child: current,
      );
    }

    if (props.opacity != null || _hasOpacity) {
      _hasOpacity = true;
      current = AnimatedOpacity(
        opacity: props.opacity ?? 1.0,
        duration: duration,
        child: current,
      );
    }

    return KernelMaterialScope(
      material: material,
      revision: _revision,
      child: current,
    );
  }
}
