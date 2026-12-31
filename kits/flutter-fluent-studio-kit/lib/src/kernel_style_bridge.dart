import 'package:flutter/widgets.dart';

import 'kernel_material.dart';
import 'kernel_material_bridge.dart';
import 'kernel_state.dart';
import 'kernel_style.dart';

/// Inherited scope exposing an ancestor [IStylable] and its live resolved [IMaterial].
class KernelStyleScope extends InheritedWidget {
  const KernelStyleScope({
    super.key,
    required this.style,
    required this.resolvedMaterial,
    required this.revision,
    required super.child,
  });

  final IStylable style;
  final IMaterial resolvedMaterial;
  final int revision;

  static KernelStyleScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelStyleScope>();
  }

  static KernelStyleScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelStyleScope found in context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(KernelStyleScope oldWidget) =>
      style != oldWidget.style ||
      revision != oldWidget.revision ||
      resolvedMaterial != oldWidget.resolvedMaterial;
}

/// Subscribes to an [IStylable] capability, resolves its active [IMaterial],
/// and delegates rendering to [KernelMaterialBridge].
class KernelStyleBridge extends StatefulWidget {
  const KernelStyleBridge({
    super.key,
    required this.style,
    required this.child,
    this.stateMachine,
    this.applySurface = true,
    this.suppressInnerBorder = false,
    this.suppressInnerPadding = false,
    this.wrapSurface,
    this.onStyleChanged,
  });

  final IStylable style;
  final Widget child;
  final IStatable? stateMachine;
  final bool applySurface;
  final bool suppressInnerBorder;
  final bool suppressInnerPadding;
  final Widget Function(Widget surface)? wrapSurface;
  final VoidCallback? onStyleChanged;

  @override
  State<KernelStyleBridge> createState() => _KernelStyleBridgeState();
}

class _KernelStyleBridgeState extends State<KernelStyleBridge> {
  void Function()? _unsubscribeStyle;
  void Function()? _unsubscribeMachine;
  int _revision = 0;

  void _subscribe() {
    _unsubscribeStyle?.call();
    _unsubscribeMachine?.call();
    _unsubscribeStyle = widget.style.subscribe((_, _) {
      _revision += 1;
      if (mounted) setState(() {});
      widget.onStyleChanged?.call();
    });
    final machine = widget.stateMachine;
    if (machine != null && machine != widget.style.targetStateMachine) {
      _unsubscribeMachine = machine.subscribe((_, _) {
        _revision += 1;
        if (mounted) setState(() {});
        widget.onStyleChanged?.call();
      });
    } else {
      _unsubscribeMachine = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelStyleBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style ||
        oldWidget.stateMachine != widget.stateMachine) {
      _revision += 1;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _unsubscribeStyle?.call();
    _unsubscribeMachine?.call();
    _unsubscribeStyle = null;
    _unsubscribeMachine = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolved = widget.style.resolveMaterial(widget.stateMachine);
    return KernelStyleScope(
      style: widget.style,
      resolvedMaterial: resolved,
      revision: _revision,
      child: KernelMaterialBridge(
        material: resolved,
        applySurface: widget.applySurface,
        suppressInnerBorder: widget.suppressInnerBorder,
        suppressInnerPadding: widget.suppressInnerPadding,
        wrapSurface: widget.wrapSurface,
        child: widget.child,
      ),
    );
  }
}
