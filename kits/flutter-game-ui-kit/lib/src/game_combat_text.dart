import 'package:flutter/widgets.dart';

class _CombatPopup {
  _CombatPopup({
    required this.id,
    required this.text,
    required this.color,
    required this.alignment,
    required this.controller,
  });

  final int id;
  final String text;
  final Color color;
  final Alignment alignment;
  final AnimationController controller;
}

class CombatTextController extends ChangeNotifier {
  final List<_SpawnRequest> _pending = [];

  void spawn(
    String text, {
    Color color = const Color(0xFFFF4D6D),
    Alignment alignment = const Alignment(-0.25, -0.35),
  }) {
    _pending.add(_SpawnRequest(text: text, color: color, alignment: alignment));
    notifyListeners();
  }

  List<_SpawnRequest> drain() {
    final copy = List<_SpawnRequest>.from(_pending);
    _pending.clear();
    return copy;
  }
}

class _SpawnRequest {
  const _SpawnRequest({required this.text, required this.color, required this.alignment});
  final String text;
  final Color color;
  final Alignment alignment;
}

/// Renders rising floating combat/reward text popups cleanly above any HUD subtree.
class FloatingCombatTextOverlay extends StatefulWidget {
  const FloatingCombatTextOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  final CombatTextController controller;
  final Widget child;

  @override
  State<FloatingCombatTextOverlay> createState() => _FloatingCombatTextOverlayState();
}

class _FloatingCombatTextOverlayState extends State<FloatingCombatTextOverlay>
    with TickerProviderStateMixin {
  final List<_CombatPopup> _popups = [];
  int _nextId = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_drainPending);
  }

  @override
  void didUpdateWidget(covariant FloatingCombatTextOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_drainPending);
      widget.controller.addListener(_drainPending);
    }
  }

  void _drainPending() {
    final reqs = widget.controller.drain();
    if (reqs.isEmpty || !mounted) return;
    for (final req in reqs) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900),
      );
      final popup = _CombatPopup(
        id: _nextId++,
        text: req.text,
        color: req.color,
        alignment: req.alignment,
        controller: ctrl,
      );
      _popups.add(popup);
      ctrl.addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _popups.removeWhere((p) => p.id == popup.id);
          });
          ctrl.dispose();
        }
      });
      ctrl.forward();
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_drainPending);
    for (final p in _popups) {
      p.controller.dispose();
    }
    _popups.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_popups.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                children: _popups.map((p) {
                  return AnimatedBuilder(
                    animation: p.controller,
                    builder: (_, _) {
                      final double t = p.controller.value;
                      final double scale = t < 0.16 ? 0.65 + (t / 0.16) * 0.55 : 1.2 - (t - 0.16) * 0.25;
                      final double opacity = t < 0.72 ? 1.0 : (1.0 - (t - 0.72) / 0.28).clamp(0.0, 1.0);
                      return Align(
                        alignment: Alignment(p.alignment.x, p.alignment.y - t * 0.16),
                        child: Opacity(
                          opacity: opacity,
                          child: Transform.scale(
                            scale: scale,
                            child: Text(
                              p.text,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: p.color,
                                shadows: const [
                                  Shadow(color: Color(0xDD000000), blurRadius: 8, offset: Offset(0, 2)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}
