import 'dart:async';
import 'package:flutter/widgets.dart';

import 'kernel_bridge.dart';
import 'kernel_node.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';
import 'studio_skin.dart';

/// Root shell wrapping a Kernel-built Flutter UI with:
/// - dormant-by-default runtime instrumentation,
/// - `operate` (zero-interference pass-through) vs `comment` (native pick & highlight),
/// - zero in-app text inputs (all commenting lives strictly in the Host Workbench),
/// - optional local loopback HTTP/WebSocket bridge authenticated by token.
class KernelAppShell extends StatefulWidget {
  const KernelAppShell({
    super.key,
    required this.child,
    this.controller,
    this.enabled,
    this.bridgeConfig,
    this.title,
    this.route,
    this.archetype,
    this.artStyle,
    this.colorStyle,
    this.themePolarity = 'light',
    this.onNodeSelected,
  });

  final Widget child;
  final KernelRuntimeController? controller;
  final bool? enabled;
  final KernelBridgeConfig? bridgeConfig;
  final String? title;
  final String? route;
  final String? archetype;
  final String? artStyle;
  final String? colorStyle;
  final String themePolarity;
  final ValueChanged<KernelNodeSelectedEvent>? onNodeSelected;

  @override
  State<KernelAppShell> createState() => _KernelAppShellState();
}

class _KernelAppShellState extends State<KernelAppShell> {
  final GlobalKey _shellKey = GlobalKey(debugLabel: 'KernelAppShellRoot');
  late KernelRuntimeController _controller;
  late bool _ownsController;
  KernelRuntimeBridge? _bridge;

  @override
  void initState() {
    super.initState();
    final effectiveBridge = widget.bridgeConfig ?? resolveKernelEnvBridgeConfig();
    final defaultEnabled =
        widget.enabled ?? (widget.controller != null || effectiveBridge != null);
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
      if (widget.enabled != null) {
        _controller.setEnabled(widget.enabled!);
      }
    } else {
      _controller = KernelRuntimeController(
        enabled: defaultEnabled,
        appTitle: widget.title,
        route: widget.route,
        artStyle: widget.artStyle,
        colorStyle: widget.colorStyle,
        themePolarity: widget.themePolarity,
      );
      _ownsController = true;
    }
    _syncControllerMeta();
    _controller.shellKey = _shellKey;

    if (effectiveBridge != null) {
      _bridge = createKernelRuntimeBridge(_controller, effectiveBridge);
      unawaited(_bridge!.start());
    }
  }

  void _syncControllerMeta() {
    _controller.appTitle = widget.title ?? _controller.appTitle;
    _controller.route = widget.route ?? _controller.route;
    _controller.artStyle = widget.artStyle ?? _controller.artStyle;
    _controller.colorStyle = widget.colorStyle ?? _controller.colorStyle;
    _controller.themePolarity = widget.themePolarity;
  }

  @override
  void didUpdateWidget(covariant KernelAppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (_ownsController) _controller.dispose();
      if (widget.controller != null) {
        _controller = widget.controller!;
        _ownsController = false;
      } else {
        _controller = KernelRuntimeController(
          enabled: widget.enabled ?? false,
          appTitle: widget.title,
          route: widget.route,
          artStyle: widget.artStyle,
          colorStyle: widget.colorStyle,
          themePolarity: widget.themePolarity,
        );
        _ownsController = true;
      }
      _controller.shellKey = _shellKey;
    }
    if (widget.enabled != null && widget.enabled != oldWidget.enabled) {
      _controller.setEnabled(widget.enabled!);
    }
    _syncControllerMeta();
  }

  @override
  void dispose() {
    final bridge = _bridge;
    _bridge = null;
    if (bridge != null) {
      unawaited(bridge.stop());
    }
    if (_controller.shellKey == _shellKey) {
      _controller.shellKey = null;
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handlePointerHover(PointerEvent event) {
    final hit = _controller.hitTest(event.localPosition);
    _controller.setHovered(hit?.instanceId);
  }

  void _handlePointerExit(PointerEvent event) {
    _controller.setHovered(null);
  }

  void _handlePointerDown(PointerDownEvent event) {
    final hit = _controller.hitTest(event.localPosition);
    if (hit == null) return;
    final selected = _controller.selectInstance(hit.instanceId);
    if (selected != null) {
      widget.onNodeSelected?.call(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KernelRuntimeScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (BuildContext context, Widget? _) {
          final isCommentMode =
              _controller.enabled && _controller.mode == KernelRuntimeMode.comment;
          final highlightId = _controller.enabled ? _controller.highlightedInstanceId : null;
          final highlightRect = highlightId != null ? _controller.measureRect(highlightId) : null;
          final highlightLabel = highlightId;
          final showOverlayLayer = isCommentMode || highlightRect != null;
          final accentColor = StudioSkinScope.of(context).palette.accent;
          final defaultStyle = DefaultTextStyle.of(context).style;
          final fontFamily = defaultStyle.fontFamily ?? 'IBM Plex Sans';
          final fontFamilyFallback = <String>[
            ...?defaultStyle.fontFamilyFallback,
            'IBM Plex Sans',
            'IBM Plex Sans SC',
            'IBM Plex Mono',
            'Noto Emoji',
          ];

          return Stack(
            key: _shellKey,
            alignment: Alignment.topLeft,
            fit: StackFit.passthrough,
            children: <Widget>[
              AbsorbPointer(
                absorbing: isCommentMode,
                child: widget.child,
              ),
              if (showOverlayLayer)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !isCommentMode,
                    child: MouseRegion(
                      opaque: false,
                      onHover: _handlePointerHover,
                      onExit: _handlePointerExit,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _handlePointerDown,
                        child: CustomPaint(
                          painter: _KernelHighlightPainter(
                            rect: highlightRect,
                            label: highlightLabel,
                            accentColor: accentColor,
                            fontFamily: fontFamily,
                            fontFamilyFallback: fontFamilyFallback,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KernelHighlightPainter extends CustomPainter {
  const _KernelHighlightPainter({
    required this.rect,
    required this.label,
    required this.accentColor,
    required this.fontFamily,
    required this.fontFamilyFallback,
  });

  final Rect? rect;
  final String? label;
  final Color accentColor;
  final String fontFamily;
  final List<String> fontFamilyFallback;

  @override
  void paint(Canvas canvas, Size size) {
    final target = rect;
    if (target == null || target.isEmpty) return;

    final rrect = RRect.fromRectAndRadius(target, const Radius.circular(4));
    canvas.drawRRect(
      rrect,
      Paint()..color = accentColor.withValues(alpha: 0.12),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final text = label;
    if (text == null || text.isEmpty) return;

    final labelColor = accentColor.computeLuminance() > 0.52
        ? const Color(0xFF141619)
        : const Color(0xFFFFFFFF);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: labelColor,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: size.width);

    const padX = 6.0;
    const padY = 2.0;
    final pillWidth = tp.width + padX * 2;
    final pillHeight = tp.height + padY * 2;
    final top = target.top - pillHeight - 2 >= 0 ? target.top - pillHeight - 2 : target.top + 2;
    final left = target.left.clamp(0.0, (size.width - pillWidth).clamp(0.0, size.width));
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, pillWidth, pillHeight),
      const Radius.circular(3),
    );
    canvas.drawRRect(pillRect, Paint()..color = accentColor);
    tp.paint(canvas, Offset(left + padX, top + padY));
  }

  @override
  bool shouldRepaint(covariant _KernelHighlightPainter oldDelegate) =>
      rect != oldDelegate.rect ||
      label != oldDelegate.label ||
      accentColor != oldDelegate.accentColor ||
      fontFamily != oldDelegate.fontFamily;
}
