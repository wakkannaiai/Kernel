import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
export 'game_combat_text.dart';

/// Optional audio/haptic hook interface allowing game demos to plug in SFX later.
class GameJuiceCallbacks {
  const GameJuiceCallbacks({
    this.onHoverTick,
    this.onConfirm,
    this.onImpact,
    this.onRareReveal,
  });

  final VoidCallback? onHoverTick;
  final VoidCallback? onConfirm;
  final ValueChanged<String>? onImpact;
  final ValueChanged<String>? onRareReveal;
}

class GameJuiceScope extends InheritedWidget {
  const GameJuiceScope({
    super.key,
    required this.callbacks,
    required super.child,
  });

  final GameJuiceCallbacks callbacks;

  static GameJuiceCallbacks? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameJuiceScope>()?.callbacks;

  @override
  bool updateShouldNotify(GameJuiceScope oldWidget) => oldWidget.callbacks != callbacks;
}

/// Interactive 2.5D perspective tilt card inspired by *Balatro* & *Hades*:
/// tilts smoothly toward pointer, lifts on hover with spring-like return,
/// shifts its dynamic drop shadow, and optionally layers holographic foil.
class GameTiltCard extends StatefulWidget {
  const GameTiltCard({
    super.key,
    required this.child,
    this.maxTiltRadians = 0.22,
    this.hoverScale = 1.03,
    this.radius = 12.0,
    this.foilEnabled = true,
    this.rarityGlowColor,
    this.onTap,
  });

  final Widget child;
  final double maxTiltRadians;
  final double hoverScale;
  final double radius;
  final bool foilEnabled;
  final Color? rarityGlowColor;
  final VoidCallback? onTap;

  @override
  State<GameTiltCard> createState() => _GameTiltCardState();
}

class _GameTiltCardState extends State<GameTiltCard> {
  Offset _tilt = Offset.zero; // normalized -1..1
  bool _hovered = false;

  void _updateFromPointer(Offset localPos, Size size) {
    if (size.isEmpty) return;
    final double nx = ((localPos.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final double ny = ((localPos.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);
    setState(() => _tilt = Offset(nx, ny));
  }

  @override
  Widget build(BuildContext context) {
    final double rx = -_tilt.dy * widget.maxTiltRadians;
    final double ry = _tilt.dx * widget.maxTiltRadians;
    final double scale = _hovered ? widget.hoverScale : 1.0;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateX(rx)
      ..rotateY(ry);

    Widget inner = widget.child;
    if (widget.foilEnabled) {
      inner = Stack(
        fit: StackFit.passthrough,
        children: [
          inner,
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: _hovered ? 0.26 : 0.08,
                child: ThinFilmIridescenceCard(
                  radius: widget.radius,
                  padding: EdgeInsets.zero,
                  filmStrength: 1.15,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (widget.rarityGlowColor != null) {
      inner = ConicBeamBorder(
        radius: widget.radius,
        padding: const EdgeInsets.all(1.5),
        accentOverride: widget.rarityGlowColor,
        child: inner,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return MouseRegion(
          cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _hovered = true);
            GameJuiceScope.maybeOf(context)?.onHoverTick?.call();
          },
          onHover: (e) {
            final ro = context.findRenderObject();
            if (ro is RenderBox && ro.hasSize) {
              _updateFromPointer(e.localPosition, ro.size);
            }
          },
          onExit: (_) => setState(() {
            _hovered = false;
            _tilt = Offset.zero;
          }),
          child: GestureDetector(
            onTap: widget.onTap == null
                ? null
                : () {
                    GameJuiceScope.maybeOf(context)?.onConfirm?.call();
                    widget.onTap!();
                  },
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 1.0, end: scale),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              builder: (_, animatedScale, child) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOut,
                  transformAlignment: Alignment.center,
                  transform: matrix * Matrix4.diagonal3Values(animatedScale, animatedScale, 1.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.radius),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.rarityGlowColor ?? const Color(0xFF000000))
                            .withValues(alpha: _hovered ? 0.36 : 0.22),
                        blurRadius: _hovered ? 24 : 12,
                        offset: Offset(-_tilt.dx * 12, 8 - _tilt.dy * 8),
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: inner,
            ),
          ),
        );
      },
    );
  }
}

/// Controller triggering a short decaying micro-shake on hit or crit.
class GameShakeController extends ChangeNotifier {
  double _amplitude = 8.0;
  int _nonce = 0;

  double get amplitude => _amplitude;
  int get nonce => _nonce;

  void shake({double amplitude = 8.0}) {
    _amplitude = amplitude;
    _nonce += 1;
    notifyListeners();
  }
}

class GameMicroShake extends StatefulWidget {
  const GameMicroShake({
    super.key,
    required this.controller,
    required this.child,
  });

  final GameShakeController controller;
  final Widget child;

  @override
  State<GameMicroShake> createState() => _GameMicroShakeState();
}

class _GameMicroShakeState extends State<GameMicroShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  int _lastNonce = 0;

  @override
  void initState() {
    super.initState();
    _lastNonce = widget.controller.nonce;
    widget.controller.addListener(_onTrigger);
  }

  @override
  void didUpdateWidget(covariant GameMicroShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTrigger);
      _lastNonce = widget.controller.nonce;
      widget.controller.addListener(_onTrigger);
    }
  }

  void _onTrigger() {
    if (widget.controller.nonce == _lastNonce) return;
    _lastNonce = widget.controller.nonce;
    _anim.forward(from: 0.0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTrigger);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) {
        Offset offset = Offset.zero;
        if (_anim.isAnimating) {
          final double t = _anim.value;
          final double decay = (1.0 - t) * (1.0 - t);
          offset = Offset(
            math.sin(t * math.pi * 10.0) * widget.controller.amplitude * decay,
            math.cos(t * math.pi * 7.5) * widget.controller.amplitude * 0.55 * decay,
          );
        }
        return Transform.translate(offset: offset, child: child);
      },
      child: widget.child,
    );
  }
}
