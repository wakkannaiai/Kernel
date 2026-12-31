import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'galgame_presets.dart';

/// Renders either the classic bottom frosted-glass/lace ADV dialogue box or the
/// full-screen *Mahoyo*-style NVL cinematic typography overlay + ADV toolbar.
class GalgameAdvDialogueOverlay extends StatelessWidget {
  const GalgameAdvDialogueOverlay({
    super.key,
    required this.config,
    required this.text,
    required this.done,
    required this.nvlMode,
    required this.autoMode,
    required this.showBacklog,
    required this.hideUi,
    required this.glyphPulse,
    required this.onAdvance,
    required this.onToggleAuto,
    required this.onSkip,
    required this.onOpenBacklog,
    required this.onVoice,
    required this.onHide,
  });

  final GalgameThemeConfig config;
  final String text;
  final bool done;
  final bool nvlMode;
  final bool autoMode;
  final bool showBacklog;
  final bool hideUi;
  final Animation<double> glyphPulse;
  final VoidCallback onAdvance;
  final VoidCallback onToggleAuto;
  final VoidCallback onSkip;
  final VoidCallback onOpenBacklog;
  final VoidCallback onVoice;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    if (nvlMode) {
      return _buildNvlLayer();
    }
    return _buildClassicAdvLayer();
  }

  Widget _buildNvlLayer() {
    final p = config.palette;
    return Positioned.fill(
      top: 46,
      child: GestureDetector(
        onTap: onAdvance,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          color: const Color(0xA60B0E18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                config.speakerName,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.accent, letterSpacing: 1.4),
              ),
              const SizedBox(height: 10),
              Text(
                text,
                style: const TextStyle(fontSize: 17, height: 1.8, color: Color(0xFFF5F7FF)),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _toolbar(darkSurface: true),
                  const Spacer(),
                  if (done) _waitGlyph(darkSurface: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClassicAdvLayer() {
    final p = config.palette;
    return Positioned(
      left: 14,
      right: 14,
      bottom: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              border: Border.all(color: const Color(0xAAFFFFFF), width: 0.9),
            ),
            child: Text(
              '${config.speakerName}  ·  ${config.speakerRole}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: p.accent.computeLuminance() > 0.48
                    ? const Color(0xFF1A1714)
                    : const Color(0xFFFFFFFF),
              ),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: GestureDetector(
                onTap: onAdvance,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: p.isDark ? 0.78 : 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border.withValues(alpha: 0.95), width: 1.3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 44,
                        child: Text(
                          text,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.55, color: p.ink),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _toolbar(darkSurface: p.isDark),
                          const Spacer(),
                          if (done) _waitGlyph(darkSurface: p.isDark),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar({required bool darkSurface}) {
    final p = config.palette;
    final fg = darkSurface ? const Color(0xDDEEF2FF) : p.muted;
    Widget tool(int iconIdx, String label, bool active, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KernelSvgIcon(
                spec: kGalgameSvgIcons[iconIdx],
                size: 14,
                primaryColor: active ? p.accent : fg,
                accentColor: p.accent,
                isDarkOverride: darkSurface,
              ),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? p.accent : fg,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(
      children: [
        tool(5, 'Auto', autoMode, onToggleAuto),
        tool(6, 'Skip', false, onSkip),
        tool(7, 'Log', showBacklog, onOpenBacklog),
        tool(8, 'Voice', false, onVoice),
        tool(9, 'Hide', hideUi, onHide),
      ],
    );
  }

  Widget _waitGlyph({required bool darkSurface}) {
    return AnimatedBuilder(
      animation: glyphPulse,
      builder: (_, _) => Transform.translate(
        offset: Offset(0, -glyphPulse.value * 3.0),
        child: Opacity(
          opacity: 0.65 + glyphPulse.value * 0.35,
          child: KernelSvgIcon(
            spec: config.waitGlyph,
            size: 18,
            primaryColor: darkSurface ? const Color(0xFFFFFFFF) : config.palette.ink,
            accentColor: config.palette.accent,
            finish: config.svgFinish,
            isDarkOverride: darkSurface,
          ),
        ),
      ),
    );
  }
}

class GalgameBacklogOverlay extends StatelessWidget {
  const GalgameBacklogOverlay({
    super.key,
    required this.config,
    required this.onClose,
  });

  final GalgameThemeConfig config;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = config.palette;
    return Positioned.fill(
      child: Container(
        padding: const EdgeInsets.all(18),
        color: const Color(0xD80E1220),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('BACKLOG · 剧情回看', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.accent)),
                const Spacer(),
                GestureDetector(
                  onTap: onClose,
                  child: const Text('关闭 [X]', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFFFFFFF))),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: config.lines.map((line) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      '${config.speakerName}: $line',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.5, color: Color(0xFFEBF0FF)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
