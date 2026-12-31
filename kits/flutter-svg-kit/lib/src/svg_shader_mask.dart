import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'svg_foil_controller.dart';

/// Semantic placeholder color for primary SVG strokes (`#1A1A1A`).
const Color kSvgPrimaryTokenColor = Color(0xFF1A1A1A);

/// Semantic placeholder color for secondary/duotone SVG accents (`#0F62FE`).
const Color kSvgAccentTokenColor = Color(0xFF0F62FE);

/// Pure opaque white used as alpha mask input for GLSL `ShaderMask(BlendMode.srcIn)`.
const Color kSvgMaskWhite = Color(0xFFFFFFFF);

/// Semi-opaque white used for ornamental divider hairlines under GLSL `ShaderMask`.
const Color kSvgMaskRuleWhite = Color(0xC7FFFFFF);

/// Material finish modes applied to semantic SVG ornaments, dividers, seals,
/// and icons via GLSL `ShaderMask(blendMode: BlendMode.srcIn)`.
enum SvgMaterialFinish {
  flat('纯色语义', -1),
  goldFoil('GLSL 烫金', 0),
  iridescence('GLSL 虹彩', 1),
  customMetallic('GLSL 金属调色', 2),
  auroraFoil('GLSL 极光流彩', 3);

  const SvgMaterialFinish(this.label, this.shaderMode);
  final String label;
  final int shaderMode;

  bool get usesShader => shaderMode >= 0;
}

/// Returns whether a GLSL foil shader finish is enabled and ready in context.
bool isSvgFoilShaderReady(BuildContext context, SvgMaterialFinish finish) {
  if (!finish.usesShader) return false;
  final SvgFoilShaderController? ctrl = SvgFoilShaderScope.maybeOf(context);
  return ctrl != null && ctrl.enabled && ctrl.foilProgram != null;
}

/// Applies a live, pointer-reactive GLSL metallic/foil/iridescent `ShaderMask`
/// over any semantic SVG widget while preserving its exact alpha hierarchy.
class SvgShaderMaskEffect extends StatefulWidget {
  const SvgShaderMaskEffect({
    super.key,
    required this.child,
    required this.finish,
    required this.accentColor,
    this.hueShift,
    this.sheenIntensity = 1.0,
    this.sharedClock,
    this.isDarkOverride,
  });

  final Widget child;
  final SvgMaterialFinish finish;
  final Color accentColor;
  final double? hueShift;
  final double sheenIntensity;
  final Animation<double>? sharedClock;
  final bool? isDarkOverride;

  @override
  State<SvgShaderMaskEffect> createState() => _SvgShaderMaskEffectState();
}

class _SvgShaderMaskEffectState extends State<SvgShaderMaskEffect>
    with SingleTickerProviderStateMixin, SvgCachedShaderMixin {
  AnimationController? _internalClock;

  Animation<double> _resolveClock(bool shouldAnimate) {
    final Animation<double>? external = widget.sharedClock;
    if (external != null) {
      return external;
    }
    final AnimationController ctrl = _internalClock ??= AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (shouldAnimate && !ctrl.isAnimating) {
      ctrl.repeat();
    } else if (!shouldAnimate && ctrl.isAnimating) {
      ctrl.stop();
    }
    return ctrl;
  }

  @override
  void dispose() {
    _internalClock?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.finish.usesShader) return widget.child;

    final SvgFoilShaderController? controller =
        SvgFoilShaderScope.maybeOf(context);
    final ui.FragmentProgram? program = controller?.foilProgram;
    final bool active =
        controller != null && controller.enabled && program != null;
    if (!active) return widget.child;

    final Animation<double> clock = _resolveClock(controller.animationsEnabled);
    final bool isDark = widget.isDarkOverride ??
        (MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark);
    final double resolvedHue = widget.hueShift ??
        (HSLColor.fromColor(widget.accentColor).hue / 360.0);
    final Size viewport = MediaQuery.maybeSizeOf(context) ?? const Size(1440, 900);
    final double vpW = viewport.width > 0 ? viewport.width : 1440.0;
    final double vpH = viewport.height > 0 ? viewport.height : 900.0;
    final ui.FragmentShader shader = shaderFor(program);
    final Listenable repaintListenable =
        Listenable.merge([clock, controller.globalPointer]);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: repaintListenable,
        child: widget.child,
        builder: (BuildContext context, Widget? child) {
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (Rect bounds) {
              final double w = bounds.width > 0 ? bounds.width : 1.0;
              final double h = bounds.height > 0 ? bounds.height : 1.0;
              final double seconds = clock.value * 24.0;
              final Offset? globalPtr = controller.globalPointer.value;
              final double ptrX = globalPtr != null
                  ? (globalPtr.dx / vpW).clamp(0.0, 1.0)
                  : (0.48 + 0.18 * math.sin(seconds * 0.45));
              final double ptrY = globalPtr != null
                  ? (globalPtr.dy / vpH).clamp(0.0, 1.0)
                  : (0.42 + 0.15 * math.cos(seconds * 0.35));

              shader.setFloat(0, w);
              shader.setFloat(1, h);
              shader.setFloat(2, seconds);
              shader.setFloat(3, ptrX);
              shader.setFloat(4, ptrY);
              shader.setFloat(5, widget.finish.shaderMode.toDouble());
              shader.setFloat(6, isDark ? 1.0 : 0.0);
              shader.setFloat(7, widget.accentColor.r);
              shader.setFloat(8, widget.accentColor.g);
              shader.setFloat(9, widget.accentColor.b);
              shader.setFloat(10, widget.sheenIntensity);
              shader.setFloat(11, resolvedHue.clamp(0.0, 1.0));
              return shader;
            },
            child: child,
          );
        },
      ),
    );
  }
}

/// Remaps semantic placeholder hex tokens (`#1A1A1A` primary, `#0F62FE` accent)
/// cleanly across light/dark themes and live Duotone vs Outline toggles.
class SemanticSvgColorMapper extends ColorMapper {
  const SemanticSvgColorMapper({
    required this.primaryColor,
    required this.accentColor,
    this.duotone = true,
  });

  static final int _primaryRgb = kSvgPrimaryTokenColor.toARGB32() & 0x00FFFFFF;
  static final int _accentRgb = kSvgAccentTokenColor.toARGB32() & 0x00FFFFFF;

  final Color primaryColor;
  final Color accentColor;
  final bool duotone;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    final int rgb = color.toARGB32() & 0x00FFFFFF;
    if (rgb == _primaryRgb) {
      return primaryColor.withValues(alpha: color.a * primaryColor.a);
    }
    if (rgb == _accentRgb) {
      if (!duotone) {
        if (attributeName == 'fill' && color.a < 0.9) {
          return const Color(0x00000000);
        }
        return primaryColor.withValues(alpha: color.a * primaryColor.a);
      }
      return accentColor.withValues(alpha: color.a * accentColor.a);
    }
    return color;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SemanticSvgColorMapper &&
          other.primaryColor == primaryColor &&
          other.accentColor == accentColor &&
          other.duotone == duotone;

  @override
  int get hashCode => Object.hash(primaryColor, accentColor, duotone);
}
