import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class MetaballFluidSwitch extends StatefulWidget {
  const MetaballFluidSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 96,
    this.height = 42,
    this.previewProgress,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final double width;
  final double height;
  final double? previewProgress;

  @override
  State<MetaballFluidSwitch> createState() => _MetaballFluidSwitchState();
}

class _MetaballFluidSwitchState extends State<MetaballFluidSwitch>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  double get _initialProgress {
    final double? preview = widget.previewProgress;
    if (preview != null) return preview;
    return widget.value ? 1.0 : 0.0;
  }

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: _initialProgress,
  );

  @override
  void didUpdateWidget(MetaballFluidSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewProgress != null) {
      _anim.value = widget.previewProgress!.clamp(0.0, 1.0);
    } else if (oldWidget.value != widget.value) {
      _anim.animateTo(
        widget.value ? 1.0 : 0.0,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.metaballFluid);

    if (prog == null || !(ctrl?.enabled ?? false)) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => widget.onChanged(!widget.value),
          child: Container(
            width: widget.width * 0.56,
            height: widget.height * 0.62,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: widget.value ? p.accent : p.borderSubtle,
              borderRadius: BorderRadius.circular(widget.height),
            ),
            alignment:
                widget.value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: widget.height * 0.48,
              height: widget.height * 0.48,
              decoration: const BoxDecoration(
                color: Color(0xFFFFFFFF),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onChanged(!widget.value),
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _MetaballPainter(
                shader: shaderFor(prog),
                anim: _anim,
                isDark: p.isDark,
                accent: p.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaballPainter extends CustomPainter {
  _MetaballPainter({
    required this.shader,
    required this.anim,
    required this.isDark,
    required this.accent,
  }) : super(repaint: anim);

  final ui.FragmentShader shader;
  final AnimationController anim;
  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, anim.value);
    shader.setFloat(3, isDark ? 1.0 : 0.0);
    shader.setFloat(4, accent.r);
    shader.setFloat(5, accent.g);
    shader.setFloat(6, accent.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_MetaballPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent;
}

class ConicBeamBorder extends StatefulWidget {
  const ConicBeamBorder({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 10.0,
    this.borderWidth = 1.6,
    this.accentOverride,
    this.surfaceColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double borderWidth;
  final Color? accentOverride;
  final Color? surfaceColor;

  @override
  State<ConicBeamBorder> createState() => _ConicBeamBorderState();
}

class _ConicBeamBorderState extends State<ConicBeamBorder>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    if (anim && !_clock.isAnimating) _clock.repeat();
    if (!anim && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.conicBeamBorder);
    final Color accent = widget.accentOverride ?? p.accent;

    return Container(
      decoration: BoxDecoration(
        color: widget.surfaceColor ?? p.surfaceCard,
        borderRadius: BorderRadius.circular(widget.radius),
        border: (prog == null || !(ctrl?.enabled ?? false))
            ? Border.all(color: p.borderSubtle)
            : null,
      ),
      child: Stack(
        children: [
          Padding(padding: widget.padding, child: widget.child),
          if (prog != null && (ctrl?.enabled ?? false))
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ConicBeamPainter(
                      shader: shaderFor(prog),
                      clock: _clock,
                      radius: widget.radius,
                      borderWidth: widget.borderWidth,
                      isDark: p.isDark,
                      accent: accent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ConicBeamPainter extends CustomPainter {
  _ConicBeamPainter({
    required this.shader,
    required this.clock,
    required this.radius,
    required this.borderWidth,
    required this.isDark,
    required this.accent,
  }) : super(repaint: clock);

  final ui.FragmentShader shader;
  final AnimationController clock;
  final double radius;
  final double borderWidth;
  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value * 10.0);
    shader.setFloat(3, radius);
    shader.setFloat(4, borderWidth);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, accent.r);
    shader.setFloat(7, accent.g);
    shader.setFloat(8, accent.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ConicBeamPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.borderWidth != borderWidth ||
      oldDelegate.accent != accent;
}

class SquircleOpticalShadow extends StatefulWidget {
  const SquircleOpticalShadow({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(32, 24, 32, 34),
    this.exponent = 4.6,
    this.surfaceColorOverride,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double exponent;
  final Color? surfaceColorOverride;

  @override
  State<SquircleOpticalShadow> createState() => _SquircleOpticalShadowState();
}

class _SquircleOpticalShadowState extends State<SquircleOpticalShadow>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.squircleShadow);
    final Color surface = widget.surfaceColorOverride ?? p.surfaceCard;

    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        padding: const EdgeInsets.all(16),
        decoration: shaderKitCardDecoration(p, radius: 18),
        child: widget.child,
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SquirclePainter(
                shader: shaderFor(prog),
                exponent: widget.exponent,
                isDark: p.isDark,
                surface: surface,
                accent: p.accent,
              ),
            ),
          ),
        ),
        Padding(padding: widget.padding, child: widget.child),
      ],
    );
  }
}

class _SquirclePainter extends CustomPainter {
  _SquirclePainter({
    required this.shader,
    required this.exponent,
    required this.isDark,
    required this.surface,
    required this.accent,
  });

  final ui.FragmentShader shader;
  final double exponent;
  final bool isDark;
  final Color surface;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, exponent);
    shader.setFloat(3, isDark ? 1.0 : 0.0);
    shader.setFloat(4, surface.r);
    shader.setFloat(5, surface.g);
    shader.setFloat(6, surface.b);
    shader.setFloat(7, accent.r);
    shader.setFloat(8, accent.g);
    shader.setFloat(9, accent.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SquirclePainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.exponent != exponent ||
      oldDelegate.isDark != isDark ||
      oldDelegate.surface != surface ||
      oldDelegate.accent != accent;
}
