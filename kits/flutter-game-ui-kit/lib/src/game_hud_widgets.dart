import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'game_juice_physics.dart';
export 'game_narrative_widgets.dart';

/// Multi-layer game resource bar with automatic 220ms hold + smooth lagging
/// damage ghost trail, shield strip, segment ticks, and low-resource pulse.
class GameResourceBar extends StatefulWidget {
  const GameResourceBar({
    super.key,
    required this.label,
    required this.current,
    required this.max,
    required this.fillColor,
    this.shield = 0.0,
    this.trailColor = const Color(0xFFFFD166),
    this.segments = 10,
    this.waveAmp = 0.5,
    this.skew = 0.2,
    this.height = 18.0,
    this.labelColor = const Color(0xFFEBF2FA),
    this.mutedColor = const Color(0xFF94A3B8),
    this.warnLow = true,
  });

  final String label;
  final double current;
  final double max;
  final double shield;
  final Color fillColor;
  final Color trailColor;
  final int segments;
  final double waveAmp;
  final double skew;
  final double height;
  final Color labelColor;
  final Color mutedColor;
  final bool warnLow;

  @override
  State<GameResourceBar> createState() => _GameResourceBarState();
}

class _GameResourceBarState extends State<GameResourceBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drain = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  Timer? _holdTimer;
  double _trailStart = 1.0;
  late double _trailValue = _ratio(widget.current);

  double _ratio(double v) => widget.max <= 0 ? 0.0 : (v / widget.max).clamp(0.0, 1.0);

  @override
  void didUpdateWidget(covariant GameResourceBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final double prev = _ratio(oldWidget.current);
    final double next = _ratio(widget.current);
    if (next < prev) {
      _holdTimer?.cancel();
      _trailStart = _trailValue > prev ? _trailValue : prev;
      _drain.stop();
      _holdTimer = Timer(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        _drain.forward(from: 0.0);
      });
    } else if (next > _trailValue) {
      _holdTimer?.cancel();
      _drain.stop();
      _trailValue = next;
    }
  }

  @override
  void initState() {
    super.initState();
    _drain.addListener(() {
      final double target = _ratio(widget.current);
      final double eased = Curves.easeOutCubic.transform(_drain.value);
      setState(() => _trailValue = _trailStart + (target - _trailStart) * eased);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _drain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double ratio = _ratio(widget.current);
    final double shieldRatio = _ratio(widget.shield);
    final double lowPulse = widget.warnLow && ratio < 0.30 ? (1.0 - ratio / 0.30).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: widget.labelColor,
              ),
            ),
            const Spacer(),
            Text(
              '${widget.current.round()} / ${widget.max.round()}'
              '${widget.shield > 0 ? ' (+${widget.shield.round()})' : ''}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: lowPulse > 0.2 ? const Color(0xFFFF4D6D) : widget.mutedColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        GameResourceBarShader(
          value: ratio,
          trailValue: _trailValue,
          shieldValue: shieldRatio,
          segments: widget.segments,
          waveAmp: widget.waveAmp,
          skew: widget.skew,
          fillColor: widget.fillColor,
          trailColor: widget.trailColor,
          lowPulse: lowPulse,
          height: widget.height,
        ),
      ],
    );
  }
}

/// Ability hotbar slot pairing a crisp static SVG icon with a 60fps GLSL radial
/// cooldown sweep overlay, keybind badge, press punch-scale, and ready flash.
class GameSkillSlot extends StatefulWidget {
  const GameSkillSlot({
    super.key,
    required this.icon,
    required this.label,
    required this.keybind,
    required this.cooldownSeconds,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.inkColor,
    this.shapeMode = 2,
    this.costLabel,
    this.size = 64.0,
    this.onCast,
  });

  final SvgIconSpec icon;
  final String label;
  final String keybind;
  final double cooldownSeconds;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final Color inkColor;
  final int shapeMode;
  final String? costLabel;
  final double size;
  final VoidCallback? onCast;

  @override
  State<GameSkillSlot> createState() => GameSkillSlotState();
}

class GameSkillSlotState extends State<GameSkillSlot>
    with TickerProviderStateMixin {
  late final AnimationController _cdCtrl = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.cooldownSeconds * 1000).round().clamp(400, 30000)),
  );
  late final AnimationController _flashCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  bool _pressed = false;

  bool get isOnCooldown => _cdCtrl.isAnimating;

  @override
  void initState() {
    super.initState();
    _cdCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _flashCtrl.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _cdCtrl.dispose();
    _flashCtrl.dispose();
    super.dispose();
  }

  void trigger() {
    if (_cdCtrl.isAnimating) return;
    GameJuiceScope.maybeOf(context)?.onConfirm?.call();
    widget.onCast?.call();
    _cdCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        trigger();
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => GameJuiceScope.maybeOf(context)?.onHoverTick?.call(),
        child: AnimatedScale(
          scale: _pressed ? 0.91 : 1.0,
          duration: const Duration(milliseconds: 110),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: widget.size,
                height: widget.size,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_cdCtrl, _flashCtrl]),
                  builder: (_, _) {
                    final double cdRemaining = _cdCtrl.isAnimating ? (1.0 - _cdCtrl.value) : 0.0;
                    final double flash = _flashCtrl.isAnimating ? (1.0 - _flashCtrl.value) : 0.0;
                    final double secsLeft = cdRemaining * widget.cooldownSeconds;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: widget.surfaceColor,
                            borderRadius: BorderRadius.circular(widget.shapeMode == 1 ? 999 : 9),
                            border: Border.all(
                              color: cdRemaining > 0.01 ? widget.borderColor : widget.accentColor.withValues(alpha: 0.8),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Opacity(
                              opacity: cdRemaining > 0.01 ? 0.5 : 1.0,
                              child: KernelSvgIcon(
                                spec: widget.icon,
                                size: widget.size * 0.46,
                                primaryColor: widget.inkColor,
                                accentColor: widget.accentColor,
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: RadialCooldownShader(
                            progress: cdRemaining,
                            readyFlash: flash,
                            shapeMode: widget.shapeMode,
                            accentColor: widget.accentColor,
                          ),
                        ),
                        if (cdRemaining > 0.01)
                          Center(
                            child: Text(
                              secsLeft >= 1.0 ? secsLeft.ceil().toString() : secsLeft.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFFFFFFF),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        Positioned(
                          left: 4,
                          top: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            color: widget.accentColor,
                            child: Text(
                              widget.keybind,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: widget.accentColor.computeLuminance() < 0.42
                                    ? const Color(0xFFFFFFFF)
                                    : const Color(0xFF0E1117),
                              ),
                            ),
                          ),
                        ),
                        if (widget.costLabel != null)
                          Positioned(
                            right: 4,
                            bottom: 3,
                            child: Text(
                              widget.costLabel!,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: widget.accentColor,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.label,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: widget.inkColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
