import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'game_juice_physics.dart';
import 'game_shapes_and_frames.dart';
import 'game_skin_presets.dart';

class TimelineUnit {
  const TimelineUnit({
    required this.id,
    required this.name,
    required this.roleTag,
    required this.av,
    required this.color,
    this.isEnemy = false,
    this.isUlt = false,
  });

  final String id;
  final String name;
  final String roleTag;
  final int av;
  final Color color;
  final bool isEnemy;
  final bool isUlt;
}

/// *Honkai: Star Rail* style Action Order (AV) timeline strip.
class GameActionTimeline extends StatelessWidget {
  const GameActionTimeline({
    super.key,
    required this.units,
    required this.config,
  });

  final List<TimelineUnit> units;
  final GameThemeConfig config;

  @override
  Widget build(BuildContext context) {
    final p = config.palette;
    return Row(
      children: units.asMap().entries.map((entry) {
        final int idx = entry.key;
        final unit = entry.value;
        final bool active = idx == 0;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: idx == units.length - 1 ? 0 : 6),
            child: NineSliceGameFrame(
              style: config.frameStyle,
              fillColor: active
                  ? Color.lerp(p.surface, unit.color, p.isDark ? 0.24 : 0.14)!
                  : p.wellSurface,
              borderColor: active ? unit.color : p.border,
              accentColor: unit.color,
              secondaryAccent: config.secondaryAccent,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              highlighted: active || unit.isUlt,
              compact: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(width: 6, height: 6, color: unit.color),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          unit.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        unit.isUlt ? 'ULT' : unit.roleTag,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: unit.isUlt ? unit.color : p.muted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${unit.av} AV',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: active ? unit.color : p.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Interactive portrait + typewriter dialogue panel with click-to-skip and branch pills.
class GameDialogueBox extends StatefulWidget {
  const GameDialogueBox({
    super.key,
    required this.config,
    required this.speakerName,
    required this.speakerRole,
    required this.text,
    this.choices = const [],
    this.onChoiceSelected,
  });

  final GameThemeConfig config;
  final String speakerName;
  final String speakerRole;
  final String text;
  final List<String> choices;
  final ValueChanged<String>? onChoiceSelected;

  @override
  State<GameDialogueBox> createState() => _GameDialogueBoxState();
}

class _GameDialogueBoxState extends State<GameDialogueBox> {
  Timer? _timer;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _restartTyping();
  }

  @override
  void didUpdateWidget(covariant GameDialogueBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.speakerName != widget.speakerName) {
      _restartTyping();
    }
  }

  void _restartTyping() {
    _timer?.cancel();
    _charCount = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 28), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_charCount >= widget.text.length) {
        t.cancel();
        return;
      }
      setState(() => _charCount += 2);
    });
  }

  void _skipToEnd() {
    _timer?.cancel();
    setState(() => _charCount = widget.text.length);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.config.palette;
    final int clamped = _charCount.clamp(0, widget.text.length);
    final String visible = widget.text.substring(0, clamped);
    final bool done = clamped >= widget.text.length;

    return GestureDetector(
      onTap: done ? null : _skipToEnd,
      child: NineSliceGameFrame(
        style: widget.config.frameStyle,
        fillColor: p.surface.withValues(alpha: 0.96),
        borderColor: p.border,
        accentColor: p.accent,
        secondaryAccent: widget.config.secondaryAccent,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NineSliceGameFrame(
              style: widget.config.frameStyle,
              fillColor: Color.lerp(p.wellSurface, p.accent, p.isDark ? 0.22 : 0.14)!,
              borderColor: p.accent,
              accentColor: widget.config.secondaryAccent,
              padding: const EdgeInsets.all(10),
              compact: true,
              child: KernelSvgIcon(
                spec: kGameSvgIcons[5],
                size: 32,
                primaryColor: p.ink,
                accentColor: p.accent,
                finish: widget.config.svgFinish,
                isDarkOverride: p.isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.speakerName,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.accent),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.speakerRole,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: p.muted),
                      ),
                      const Spacer(),
                      Text(
                        done ? 'CLICK CHOICE' : 'TAP TO SKIP >',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: p.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    visible,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.5, color: p.ink),
                  ),
                  if (widget.choices.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: widget.choices.map((c) {
                        return GestureDetector(
                          onTap: () {
                            GameJuiceScope.maybeOf(context)?.onConfirm?.call();
                            widget.onChoiceSelected?.call(c);
                          },
                          child: NineSliceGameFrame(
                            style: widget.config.frameStyle,
                            fillColor: p.wellSurface,
                            borderColor: p.accent.withValues(alpha: 0.65),
                            accentColor: p.accent,
                            secondaryAccent: widget.config.secondaryAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            compact: true,
                            child: Text(
                              '> $c',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.ink),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
