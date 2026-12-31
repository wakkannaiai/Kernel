import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'svg_icons_data.dart';
import 'svg_ornaments_data.dart';
import 'svg_shader_mask.dart';

class KernelSvgIcon extends StatelessWidget {
  const KernelSvgIcon({
    super.key,
    required this.spec,
    this.size = 24,
    required this.primaryColor,
    required this.accentColor,
    this.duotone = true,
    this.finish = SvgMaterialFinish.flat,
    this.sheenIntensity = 1.0,
    this.hueShift,
    this.sharedClock,
    this.isDarkOverride,
  });

  final SvgIconSpec spec;
  final double size;
  final Color primaryColor;
  final Color accentColor;
  final bool duotone;
  final SvgMaterialFinish finish;
  final double sheenIntensity;
  final double? hueShift;
  final Animation<double>? sharedClock;
  final bool? isDarkOverride;

  @override
  Widget build(BuildContext context) {
    final bool masked = isSvgFoilShaderReady(context, finish);
    final Widget art = SvgPicture.string(
      spec.svg,
      width: size,
      height: size,
      semanticsLabel: spec.label,
      colorMapper: SemanticSvgColorMapper(
        primaryColor: masked ? kSvgMaskWhite : primaryColor,
        accentColor: masked ? kSvgMaskWhite : accentColor,
        duotone: duotone,
      ),
    );
    if (!masked) return art;
    return SvgShaderMaskEffect(
      finish: finish,
      accentColor: accentColor,
      hueShift: hueShift,
      sheenIntensity: sheenIntensity,
      sharedClock: sharedClock,
      isDarkOverride: isDarkOverride,
      child: art,
    );
  }
}

class KernelSvgSeal extends StatelessWidget {
  const KernelSvgSeal({
    super.key,
    required this.spec,
    this.size = 48,
    required this.primaryColor,
    required this.accentColor,
    this.duotone = true,
    this.finish = SvgMaterialFinish.flat,
    this.sheenIntensity = 1.0,
    this.hueShift,
    this.sharedClock,
    this.isDarkOverride,
  });

  final SvgOrnamentSpec spec;
  final double size;
  final Color primaryColor;
  final Color accentColor;
  final bool duotone;
  final SvgMaterialFinish finish;
  final double sheenIntensity;
  final double? hueShift;
  final Animation<double>? sharedClock;
  final bool? isDarkOverride;

  @override
  Widget build(BuildContext context) {
    final bool masked = isSvgFoilShaderReady(context, finish);
    final Widget art = SvgPicture.string(
      spec.svg,
      width: size,
      height: size,
      semanticsLabel: spec.label,
      colorMapper: SemanticSvgColorMapper(
        primaryColor: masked ? kSvgMaskWhite : primaryColor,
        accentColor: masked ? kSvgMaskWhite : accentColor,
        duotone: duotone,
      ),
    );
    if (!masked) return art;
    return SvgShaderMaskEffect(
      finish: finish,
      accentColor: accentColor,
      hueShift: hueShift,
      sheenIntensity: sheenIntensity,
      sharedClock: sharedClock,
      isDarkOverride: isDarkOverride,
      child: art,
    );
  }
}

/// Frames any widget using 4 mirrored copies of ONE 32x32 corner SVG master,
/// preventing stroke distortion at every aspect ratio.
class CornerOrnamentFrame extends StatelessWidget {
  const CornerOrnamentFrame({
    super.key,
    required this.cornerSpec,
    required this.child,
    required this.primaryColor,
    required this.accentColor,
    this.cornerSize = 24,
    this.inset = 6,
    this.opacity = 0.72,
    this.duotone = true,
    this.finish = SvgMaterialFinish.flat,
    this.sheenIntensity = 1.0,
    this.hueShift,
    this.sharedClock,
    this.isDarkOverride,
  });

  final SvgOrnamentSpec cornerSpec;
  final Widget child;
  final Color primaryColor;
  final Color accentColor;
  final double cornerSize;
  final double inset;
  final double opacity;
  final bool duotone;
  final SvgMaterialFinish finish;
  final double sheenIntensity;
  final double? hueShift;
  final Animation<double>? sharedClock;
  final bool? isDarkOverride;

  Widget _corner({
    required bool flipX,
    required bool flipY,
    required bool masked,
  }) {
    final Widget art = SvgPicture.string(
      cornerSpec.svg,
      width: cornerSize,
      height: cornerSize,
      colorMapper: SemanticSvgColorMapper(
        primaryColor: masked ? kSvgMaskWhite : primaryColor,
        accentColor: masked ? kSvgMaskWhite : accentColor,
        duotone: duotone,
      ),
    );
    if (!flipX && !flipY) return art;
    return Transform.flip(flipX: flipX, flipY: flipY, child: art);
  }

  @override
  Widget build(BuildContext context) {
    final bool masked = isSvgFoilShaderReady(context, finish);
    final Widget corners = Opacity(
      opacity: masked ? math.max(opacity, 0.92) : opacity,
      child: Stack(
        children: [
          Positioned(
            top: inset,
            left: inset,
            child: _corner(flipX: false, flipY: false, masked: masked),
          ),
          Positioned(
            top: inset,
            right: inset,
            child: _corner(flipX: true, flipY: false, masked: masked),
          ),
          Positioned(
            bottom: inset,
            left: inset,
            child: _corner(flipX: false, flipY: true, masked: masked),
          ),
          Positioned(
            bottom: inset,
            right: inset,
            child: _corner(flipX: true, flipY: true, masked: masked),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: masked
                ? SvgShaderMaskEffect(
                    finish: finish,
                    accentColor: accentColor,
                    hueShift: hueShift,
                    sheenIntensity: sheenIntensity,
                    sharedClock: sharedClock,
                    isDarkOverride: isDarkOverride,
                    child: corners,
                  )
                : corners,
          ),
        ),
      ],
    );
  }
}

/// Three-part responsive ornamental divider:
/// `[fluid gradient hairline]` — `[fixed 48x16 SVG crest]` — `[fluid gradient hairline]`
class OrnamentalDivider extends StatelessWidget {
  const OrnamentalDivider({
    super.key,
    required this.crestSpec,
    required this.primaryColor,
    required this.accentColor,
    this.lineColor,
    this.duotone = true,
    this.finish = SvgMaterialFinish.flat,
    this.sheenIntensity = 1.0,
    this.hueShift,
    this.sharedClock,
    this.isDarkOverride,
  });

  final SvgOrnamentSpec crestSpec;
  final Color primaryColor;
  final Color accentColor;
  final Color? lineColor;
  final bool duotone;
  final SvgMaterialFinish finish;
  final double sheenIntensity;
  final double? hueShift;
  final Animation<double>? sharedClock;
  final bool? isDarkOverride;

  @override
  Widget build(BuildContext context) {
    final bool masked = isSvgFoilShaderReady(context, finish);
    final Color flatLineColor = lineColor ?? primaryColor.withValues(alpha: 0.36);
    final Color ruleColor = masked ? kSvgMaskRuleWhite : flatLineColor;

    final Widget row = Row(
      children: [
        Expanded(
          child: Container(
            height: masked ? 1.25 : 1.0,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  ruleColor.withValues(alpha: 0.0),
                  ruleColor,
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SvgPicture.string(
            crestSpec.svg,
            width: 48,
            height: 16,
            semanticsLabel: crestSpec.label,
            colorMapper: SemanticSvgColorMapper(
              primaryColor: masked ? kSvgMaskWhite : primaryColor,
              accentColor: masked ? kSvgMaskWhite : accentColor,
              duotone: duotone,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: masked ? 1.25 : 1.0,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  ruleColor,
                  ruleColor.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    if (!masked) return row;
    return SvgShaderMaskEffect(
      finish: finish,
      accentColor: accentColor,
      hueShift: hueShift,
      sheenIntensity: sheenIntensity,
      sharedClock: sharedClock,
      isDarkOverride: isDarkOverride,
      child: row,
    );
  }
}
