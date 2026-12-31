import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'gacha_models.dart';
import 'game_juice_physics.dart';
import 'nameplate_tab_frame.dart';

/// Four-tier anime/gacha visual rarity escalation ladder.
enum GachaCardRarityTier {
  r('R', 3),
  sr('SR', 4),
  ssr('SSR', 5),
  ur('UR', 6);

  const GachaCardRarityTier(this.code, this.stars);
  final String code;
  final int stars;

  static GachaCardRarityTier fromRarity(GachaRarity rarity) {
    switch (rarity) {
      case GachaRarity.r:
        return GachaCardRarityTier.r;
      case GachaRarity.sr:
        return GachaCardRarityTier.sr;
      case GachaRarity.ssr:
        return GachaCardRarityTier.ssr;
    }
  }
}

/// Iconic anime/gacha frame genre archetypes mapping to geometry and ornaments.
enum GachaFrameArchetype {
  tactical,
  fantasy,
  sciFiCard,
  vintageDeco,
  academicPop,
}

/// Resolved visual escalation tokens derived from a [GachaCardRarityTier].
class GachaRarityFrameSpec {
  const GachaRarityFrameSpec({
    required this.primaryColor,
    required this.secondaryColor,
    required this.doubleHairline,
    required this.showCorners,
    required this.sweepEnabled,
    required this.dualBeam,
    required this.foilEnabled,
    required this.svgFinish,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final bool doubleHairline;
  final bool showCorners;
  final bool sweepEnabled;
  final bool dualBeam;
  final bool foilEnabled;
  final SvgMaterialFinish svgFinish;

  static GachaRarityFrameSpec of(GachaCardRarityTier tier) {
    switch (tier) {
      case GachaCardRarityTier.r:
        return const GachaRarityFrameSpec(
          primaryColor: Color(0xFF60A5FA),
          secondaryColor: Color(0xFF94A3B8),
          doubleHairline: false,
          showCorners: false,
          sweepEnabled: false,
          dualBeam: false,
          foilEnabled: false,
          svgFinish: SvgMaterialFinish.flat,
        );
      case GachaCardRarityTier.sr:
        return const GachaRarityFrameSpec(
          primaryColor: Color(0xFFB784F7),
          secondaryColor: Color(0xFFCBD5E1),
          doubleHairline: true,
          showCorners: true,
          sweepEnabled: false,
          dualBeam: false,
          foilEnabled: false,
          svgFinish: SvgMaterialFinish.customMetallic,
        );
      case GachaCardRarityTier.ssr:
        return const GachaRarityFrameSpec(
          primaryColor: Color(0xFFF5C451),
          secondaryColor: Color(0xFFFDE68A),
          doubleHairline: true,
          showCorners: true,
          sweepEnabled: true,
          dualBeam: false,
          foilEnabled: false,
          svgFinish: SvgMaterialFinish.goldFoil,
        );
      case GachaCardRarityTier.ur:
        return const GachaRarityFrameSpec(
          primaryColor: Color(0xFFF7C948),
          secondaryColor: Color(0xFF67E8F9),
          doubleHairline: true,
          showCorners: true,
          sweepEnabled: true,
          dualBeam: true,
          foilEnabled: true,
          svgFinish: SvgMaterialFinish.auroraFoil,
        );
    }
  }
}

/// Decoupled 4-layer anime/gacha card frame supporting:
/// 1) Layer 1 — Structural SDF base frame + clipped art + foil strictly masked off text,
/// 2) Layer 2 — Optional breaking-the-frame [overflowPortrait] pop-out slot,
/// 3) Layer 3 — Independent 1:1 anchor ornaments, matte [footerContent], and [nameplateTab],
/// 4) Layer 4 — Constant-speed arc-length [PerimeterSweepBorder] overlay.
class GachaCardFrame extends StatelessWidget {
  const GachaCardFrame({
    super.key,
    this.rarity = GachaCardRarityTier.ssr,
    this.archetype = GachaFrameArchetype.sciFiCard,
    this.background,
    this.clippedPortrait,
    this.overflowPortrait,
    this.footerContent,
    this.nameplateTab,
    this.anchorOrnaments,
    this.title,
    this.subtitle,
    this.showRarityBadge = true,
    this.cornerRadius = 14.0,
    this.borderWidth = 1.6,
    this.overflowTopPadding = 18.0,
    this.enableTilt = false,
    this.enableSweep,
    this.enableFoil,
    this.primaryColorOverride,
    this.secondaryColorOverride,
    this.surfaceColorOverride,
    this.outlineColorOverride,
    this.onTap,
  });

  final GachaCardRarityTier rarity;
  final GachaFrameArchetype archetype;
  final Widget? background;
  final Widget? clippedPortrait;
  final Widget? overflowPortrait;
  final Widget? footerContent;
  final Widget? nameplateTab;
  final Widget? anchorOrnaments;
  final String? title;
  final String? subtitle;
  final bool showRarityBadge;
  final double cornerRadius;
  final double borderWidth;
  final double overflowTopPadding;
  final bool enableTilt;
  final bool? enableSweep;
  final bool? enableFoil;
  final Color? primaryColorOverride;
  final Color? secondaryColorOverride;
  final Color? surfaceColorOverride;
  final Color? outlineColorOverride;
  final VoidCallback? onTap;

  UniversalFrameShapeKind get _shapeKind {
    switch (archetype) {
      case GachaFrameArchetype.tactical:
      case GachaFrameArchetype.sciFiCard:
        return UniversalFrameShapeKind.bevel;
      case GachaFrameArchetype.fantasy:
        return UniversalFrameShapeKind.scoop;
      case GachaFrameArchetype.vintageDeco:
        return UniversalFrameShapeKind.notch;
      case GachaFrameArchetype.academicPop:
        return UniversalFrameShapeKind.round;
    }
  }

  bool get _chamfered =>
      archetype == GachaFrameArchetype.tactical ||
      archetype == GachaFrameArchetype.sciFiCard;

  SvgOrnamentSpec get _cornerSpec {
    switch (archetype) {
      case GachaFrameArchetype.tactical:
        return kGameCornerOrnaments[0];
      case GachaFrameArchetype.vintageDeco:
        return kGameCornerOrnaments[1];
      case GachaFrameArchetype.fantasy:
      case GachaFrameArchetype.sciFiCard:
      case GachaFrameArchetype.academicPop:
        return kGameCornerOrnaments[2];
    }
  }

  ShapeBorder _innerClipShape(double innerRadius) {
    switch (_shapeKind) {
      case UniversalFrameShapeKind.scoop:
        return ScoopRectangleBorder(radius: innerRadius);
      case UniversalFrameShapeKind.notch:
        return NotchRectangleBorder(notchSize: innerRadius);
      case UniversalFrameShapeKind.bevel:
        return BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(innerRadius),
        );
      case UniversalFrameShapeKind.squircle:
        return ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(innerRadius * 1.4),
        );
      case UniversalFrameShapeKind.round:
      case UniversalFrameShapeKind.scallop:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(innerRadius),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette palette = ShaderKitPalette.of(context);
    final GachaRarityFrameSpec spec = GachaRarityFrameSpec.of(rarity);
    final Color primary = primaryColorOverride ?? spec.primaryColor;
    final Color secondary = secondaryColorOverride ?? spec.secondaryColor;
    final Color surface = surfaceColorOverride ?? palette.surfaceCard;
    final Color outline = outlineColorOverride ??
        Color.lerp(palette.outline, primary, rarity == GachaCardRarityTier.r ? 0.35 : 0.72)!;

    final bool sweepActive = enableSweep ?? spec.sweepEnabled;
    final bool foilActive = enableFoil ?? spec.foilEnabled;
    final double frameInset = borderWidth + (spec.doubleHairline ? 4.0 : 1.5);
    final double innerRadius = concentricRadius(cornerRadius, frameInset);

    // Layer 1: Clipped art stage with optional foil strictly scoped away from footerContent.
    final Widget artLayer = ClipPath(
      clipper: ShapeBorderClipper(shape: _innerClipShape(innerRadius)),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (background != null) background!,
          if (clippedPortrait != null) clippedPortrait!,
          if (background == null && clippedPortrait == null)
            SizedBox(height: 112, child: ColoredBox(color: surface)),
          if (foilActive)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.24,
                  child: ThinFilmIridescenceCard(
                    radius: innerRadius,
                    padding: EdgeInsets.zero,
                    filmStrength: 1.1,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    final Widget? effectiveTab = nameplateTab ??
        (title != null
            ? NameplateTabFrame(
                fillColor: Color.lerp(surface, const Color(0xFF0A0D16), 0.28)!,
                borderColor: primary,
                accentStripeColor: secondary,
                doubleHairline: spec.doubleHairline,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: palette.inkSecondary,
                        ),
                      ),
                  ],
                ),
              )
            : null);

    // Layer 1 body keeps footerContent inside an opaque matte container (zero foil bleed).
    final Widget baseFrame = UniversalFrameSdfSurface(
      shapeKind: _shapeKind,
      cornerRadius: cornerRadius,
      doubleHairline: spec.doubleHairline,
      strokeWidth: borderWidth,
      baseColor: surface,
      accentColor: primary,
      outlineColor: outline,
      padding: EdgeInsets.all(frameInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(fit: FlexFit.loose, child: artLayer),
          if (effectiveTab != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
                child: effectiveTab,
              ),
            ),
          if (footerContent != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(innerRadius),
                ),
                border: Border(
                  top: BorderSide(
                    color: outline.withValues(alpha: 0.35),
                    width: 0.9,
                  ),
                ),
              ),
              child: footerContent,
            ),
        ],
      ),
    );

    Widget composed = Stack(
      clipBehavior: Clip.none,
      children: [
        baseFrame,
        // Layer 2: Breaking-the-frame pop-out portrait layer.
        if (overflowPortrait != null)
          Positioned(
            top: -overflowTopPadding,
            left: 0,
            right: 0,
            child: IgnorePointer(child: overflowPortrait!),
          ),
        // Layer 3: Independent 1:1 anchor ornaments & rarity pill.
        if (anchorOrnaments != null)
          Positioned.fill(
            child: IgnorePointer(child: anchorOrnaments!),
          )
        else if (spec.showCorners)
          Positioned.fill(
            child: IgnorePointer(
              child: CornerOrnamentFrame(
                cornerSpec: _cornerSpec,
                primaryColor: secondary,
                accentColor: primary,
                cornerSize: 22,
                inset: 6,
                opacity: rarity == GachaCardRarityTier.sr ? 0.68 : 0.92,
                finish: spec.svgFinish,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        if (showRarityBadge)
          Positioned(
            top: 8,
            right: 8,
            child: IgnorePointer(
              child: NameplateTabFrame(
                fillColor: Color.lerp(surface, const Color(0xFF000000), palette.isDark ? 0.35 : 0.0)!,
                borderColor: primary,
                accentStripeColor: secondary,
                leadingAccentWidth: 3.0,
                keepChildUpright: false,
                slantDegrees: 12.0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                shadowOffset: Offset.zero,
                child: Text(
                  rarity.code,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: primary,
                  ),
                ),
              ),
            ),
          ),
        // Layer 4: Constant-speed arc-length perimeter sweep FX overlay.
        if (sweepActive)
          Positioned.fill(
            child: IgnorePointer(
              child: PerimeterSweepBorder(
                overlayOnly: true,
                chamfered: _chamfered,
                dualBeam: spec.dualBeam,
                cornerRadius: cornerRadius,
                borderWidth: borderWidth,
                accentOverride: primary,
                secondaryAccentOverride: secondary,
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    );

    if (overflowPortrait != null) {
      composed = Padding(
        padding: EdgeInsets.only(top: overflowTopPadding),
        child: composed,
      );
    }

    if (enableTilt) {
      return GameTiltCard(
        foilEnabled: false,
        rarityGlowColor: null,
        radius: cornerRadius,
        onTap: onTap,
        child: composed,
      );
    }

    if (onTap != null) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: composed),
      );
    }

    return composed;
  }
}
