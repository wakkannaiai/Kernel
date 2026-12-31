import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';

TactileTextureSpec _resolvePattern(String patternId) {
  return kAllPatterns.firstWhere(
    (item) => item.id == patternId,
    orElse: () => kAllPatterns.first,
  );
}

/// Resolves effective per-surface texture from explicit override or skin material defaults.
StudioSurfaceTextureSpec? resolveSurfaceTexture(
  StudioSurfaceTextureSpec? explicit,
  bool slotEnabled,
  StudioSurfaceMaterialConfig materials,
) {
  return explicit ?? (slotEnabled ? materials.defaultSurfaceTexture : null);
}

/// Wraps a card surface so tactile texture renders beneath specular sheen without clipping shadows.
Widget buildTexturedCardShell({
  required StudioSkinPalette palette,
  required StudioCardSpec spec,
  required StudioSurfaceTextureSpec texture,
  required Widget Function(Color surfaceColor, bool elevated) buildForeground,
}) {
  final pattern = _resolvePattern(texture.patternId);
  final effectiveOpacity = texture.opacity.clamp(0.0, 1.0);
  final effectiveStrength = (texture.strength * effectiveOpacity).clamp(0.0, 1.0);
  // Keep inner card background transparent so the texture layer shines cleanly beneath border/specular sheen.
  final Widget shell = ClipRRect(
    borderRadius: BorderRadius.circular(spec.radius),
    child: TactileTextureBackdrop(
      spec: pattern,
      baseColor: spec.backgroundColor ?? palette.surface,
      mode: texture.useRelief ? TactileRenderMode.glslRelief : TactileRenderMode.softLight,
      ambientMode: AmbientWashMode.pure,
      strength: effectiveStrength,
      tileScale: texture.tileScale,
      child: buildForeground(const Color(0x00000000), false),
    ),
  );
  if (!spec.elevated) return shell;
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(spec.radius),
      boxShadow: [
        BoxShadow(
          color: Color(palette.isDark ? 0x33000000 : 0x0A000000),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: shell,
  );
}

/// Composes tactile surface texture underneath interactive well, control, or primary content.
Widget buildTexturedSurfaceLayer({
  required StudioSurfaceTextureSpec texture,
  required double radius,
  required Color baseColor,
  required Widget baseLayer,
  required Widget child,
  bool overlayTextureOverShader = false,
}) {
  final pattern = _resolvePattern(texture.patternId);
  final mode = texture.useRelief ? TactileRenderMode.glslRelief : TactileRenderMode.softLight;
  final effectiveOpacity = texture.opacity.clamp(0.0, 1.0);
  final effectiveStrength = (texture.strength * effectiveOpacity).clamp(0.0, 1.0);
  if (!overlayTextureOverShader) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: TactileTextureBackdrop(
        spec: pattern,
        baseColor: baseColor,
        mode: mode,
        ambientMode: AmbientWashMode.pure,
        strength: effectiveStrength,
        tileScale: texture.tileScale,
        child: baseLayer,
      ),
    );
  }
  // Place both shader base and faint tactile grain before child so text/icons stay crisp on top.
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: IgnorePointer(child: baseLayer)),
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: ((effectiveStrength * 2.5).clamp(0.08, 0.28) * effectiveOpacity)
                  .clamp(0.0, 0.28),
              child: TactileTextureBackdrop(
                spec: pattern,
                baseColor: baseColor,
                mode: mode,
                ambientMode: AmbientWashMode.pure,
                strength: effectiveStrength,
                tileScale: texture.tileScale,
              ),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}
