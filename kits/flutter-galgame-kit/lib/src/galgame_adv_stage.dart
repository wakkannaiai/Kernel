import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'galgame_adv_dialogue_overlay.dart';
import 'galgame_presets.dart';
import 'painting_idiom_card.dart';

const List<String> kAdvRuleLabels = [
  '百叶窗',
  '水波纹',
  '毛笔扫',
  '时钟旋',
  '心绽放',
  '星砂斜',
];

/// Playable Bishōjo / Visual Novel ADV stage integrating:
/// - 3 offline CG scenes transitioned via GLSL `RuleTransitionMask` (6 rules)
/// - `KuwaharaPainterlyOverlay` applied strictly to the CG layer (crisp UI text!)
/// - `KomorebiBokehOverlay` sunlit canopy / moonlit dust
/// - Classic ADV glass/lace box vs. *Mahoyo* full-screen NVL cinematic layout
/// - Edge micro-toolbar (`Auto`, `Skip`, `Log`, `Voice`, `Hide UI`) + breathing wait glyph
class GalgameAdvStage extends StatefulWidget {
  const GalgameAdvStage({
    super.key,
    required this.config,
    required this.kuwaharaEnabled,
    required this.komorebiEnabled,
    required this.nvlMode,
    required this.brushRadius,
    this.onEvent,
  });

  final GalgameThemeConfig config;
  final bool kuwaharaEnabled;
  final bool komorebiEnabled;
  final bool nvlMode;
  final double brushRadius;
  final ValueChanged<String>? onEvent;

  @override
  State<GalgameAdvStage> createState() => _GalgameAdvStageState();
}

class _GalgameAdvStageState extends State<GalgameAdvStage>
    with TickerProviderStateMixin {
  late int _sceneIdx = widget.config.sceneIndex;
  int _outgoingSceneIdx = 0;
  int _lineIdx = 0;
  int _ruleKind = 1;
  bool _hideUi = false;
  bool _showBacklog = false;
  bool _autoMode = false;
  int _charCount = 0;
  Timer? _typeTimer;
  Timer? _autoTimer;

  late final AnimationController _wipeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1.0,
  );
  late final AnimationController _glyphPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _startLine();
  }

  @override
  void didUpdateWidget(covariant GalgameAdvStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.style != widget.config.style) {
      _lineIdx = 0;
      _triggerSceneWipe(widget.config.sceneIndex, notify: false);
      _startLine();
    }
  }

  void _triggerSceneWipe(int nextScene, {bool notify = true}) {
    _outgoingSceneIdx = _sceneIdx;
    _sceneIdx = nextScene % 3;
    _wipeCtrl.forward(from: 0.0);
    if (notify) {
      widget.onEvent?.call('RULE: ${kAdvRuleLabels[_ruleKind]}');
    }
  }

  void _startLine() {
    _typeTimer?.cancel();
    _autoTimer?.cancel();
    _charCount = 0;
    final text = widget.config.lines[_lineIdx % widget.config.lines.length];
    _typeTimer = Timer.periodic(const Duration(milliseconds: 26), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_charCount >= text.length) {
        t.cancel();
        if (_autoMode) {
          _autoTimer = Timer(const Duration(seconds: 2), _advanceLine);
        }
        return;
      }
      setState(() => _charCount += 2);
    });
  }

  void _advanceLine() {
    final text = widget.config.lines[_lineIdx % widget.config.lines.length];
    if (_charCount < text.length) {
      _typeTimer?.cancel();
      setState(() => _charCount = text.length);
      return;
    }
    setState(() => _lineIdx = (_lineIdx + 1) % widget.config.lines.length);
    _startLine();
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _autoTimer?.cancel();
    _wipeCtrl.dispose();
    _glyphPulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final p = cfg.palette;
    final anim = ShaderScope.maybeOf(context)?.animationsEnabled ?? true;
    if (anim && !_glyphPulse.isAnimating) _glyphPulse.repeat(reverse: true);
    if (!anim && _glyphPulse.isAnimating) _glyphPulse.stop();

    final String fullText = cfg.lines[_lineIdx % cfg.lines.length];
    final String visibleText = fullText.substring(0, _charCount.clamp(0, fullText.length));
    final bool done = _charCount >= fullText.length;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 410,
        decoration: BoxDecoration(
          border: Border.all(color: p.border, width: 1.4),
          color: const Color(0xFF0E1220),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Single outer Kuwahara pass over the CG-only stack (zero nested AnimatedSampler, zero text blur!)
            KuwaharaPainterlyOverlay(
              enabled: widget.kuwaharaEnabled,
              brushRadius: widget.brushRadius,
              strength: 0.92,
              canvasTooth: 0.55,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GalgameSceneArtwork(sceneIndex: _sceneIdx),
                  AnimatedBuilder(
                    animation: _wipeCtrl,
                    builder: (_, _) {
                      final double pWipe = _wipeCtrl.isAnimating ? _wipeCtrl.value : 1.0;
                      if (pWipe >= 0.999) return const SizedBox.shrink();
                      return IgnorePointer(
                        child: RuleTransitionMask(
                          progress: pWipe,
                          ruleKind: _ruleKind,
                          edgeColor: p.accent,
                          child: GalgameSceneArtwork(sceneIndex: _outgoingSceneIdx),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Sunbeams / moonlit drifting bokeh dust
            Positioned.fill(
              child: KomorebiBokehOverlay(
                enabled: widget.komorebiEnabled,
                warmth: cfg.komorebiWarmth,
                intensity: 0.72,
                tintColor: p.accent,
              ),
            ),
            // Tap canvas to restore UI if hidden, else advance text
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_hideUi) {
                    setState(() => _hideUi = false);
                  } else if (!_showBacklog) {
                    _advanceLine();
                  }
                },
              ),
            ),
            // Top bar: rule picker + trigger wipe button
            if (!_hideUi)
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...kAdvRuleLabels.asMap().entries.map((entry) {
                      final active = entry.key == _ruleKind;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _ruleKind = entry.key);
                          _triggerSceneWipe((_sceneIdx + 1) % 3);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: active
                                ? p.accent
                                : const Color(0x990D1220),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: active ? const Color(0xFFFFFFFF) : const Color(0x66FFFFFF),
                            ),
                          ),
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: active && p.accent.computeLuminance() > 0.45
                                  ? const Color(0xFF1A1714)
                                  : const Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                      );
                    }),
                    if (widget.kuwaharaEnabled)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xAA0B1020),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'KUWAHARA CG r=${widget.brushRadius.toStringAsFixed(1)}',
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFFFDE68A)),
                        ),
                      ),
                  ],
                ),
              ),
            // Dialogue Layer: either full-screen NVL (Mahoyo) or classic bottom frosted glass box
            if (!_hideUi)
              GalgameAdvDialogueOverlay(
                config: cfg,
                text: visibleText,
                done: done,
                nvlMode: widget.nvlMode,
                autoMode: _autoMode,
                showBacklog: _showBacklog,
                hideUi: _hideUi,
                glyphPulse: _glyphPulse,
                onAdvance: _advanceLine,
                onToggleAuto: () {
                  setState(() => _autoMode = !_autoMode);
                  widget.onEvent?.call('ADV: Auto=${_autoMode ? 'ON' : 'OFF'}');
                  if (_autoMode && _charCount >= cfg.lines[_lineIdx % cfg.lines.length].length) {
                    _advanceLine();
                  }
                },
                onSkip: _advanceLine,
                onOpenBacklog: () => setState(() => _showBacklog = true),
                onVoice: () => widget.onEvent?.call('SFX: voice_replay'),
                onHide: () => setState(() => _hideUi = true),
              ),
            if (_hideUi)
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0x990B0E18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('纯享 CG 模式 · 点击画面恢复 UI', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Color(0xFFFFFFFF))),
                ),
              ),
            if (_showBacklog)
              GalgameBacklogOverlay(
                config: cfg,
                onClose: () => setState(() => _showBacklog = false),
              ),
          ],
        ),
      ),
    );
  }
}
