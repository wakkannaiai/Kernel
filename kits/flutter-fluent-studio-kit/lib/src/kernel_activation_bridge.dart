import 'package:flutter/widgets.dart';

import 'kernel_activation.dart';

/// Inherited scope exposing an [IActivationStack] and active [IActivatable] state.
class KernelActivationScope extends InheritedWidget {
  const KernelActivationScope({
    super.key,
    required this.stack,
    this.activeNode,
    required this.revision,
    required super.child,
  });

  final IActivationStack stack;
  final IActivatable? activeNode;
  final int revision;

  static KernelActivationScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelActivationScope>();
  }

  @override
  bool updateShouldNotify(KernelActivationScope oldWidget) =>
      stack != oldWidget.stack ||
      activeNode != oldWidget.activeNode ||
      revision != oldWidget.revision;
}

/// Bridges an [IActivatable] + optional [IActivationStack] to Flutter `AbsorbPointer` & `FocusScope`.
class KernelActivationBridge extends StatefulWidget {
  const KernelActivationBridge({
    super.key,
    required this.activatable,
    this.stack,
    required this.child,
    this.onActivationChanged,
  });

  final IActivatable activatable;
  final IActivationStack? stack;
  final Widget child;
  final VoidCallback? onActivationChanged;

  @override
  State<KernelActivationBridge> createState() => _KernelActivationBridgeState();
}

class _KernelActivationBridgeState extends State<KernelActivationBridge> {
  void Function()? _unsubNode;
  void Function()? _unsubStack;
  int _revision = 0;

  void _subscribe(IActivationStack? effectiveStack) {
    _unsubNode?.call();
    _unsubStack?.call();
    _unsubNode = widget.activatable.subscribe((_, _) {
      _revision += 1;
      if (mounted) setState(() {});
      widget.onActivationChanged?.call();
    });
    _unsubStack = effectiveStack?.subscribe((_, _) {
      _revision += 1;
      if (mounted) setState(() {});
      widget.onActivationChanged?.call();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscribe(widget.stack ?? KernelActivationScope.maybeOf(context)?.stack);
  }

  @override
  void didUpdateWidget(covariant KernelActivationBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activatable != widget.activatable || oldWidget.stack != widget.stack) {
      _subscribe(widget.stack ?? KernelActivationScope.maybeOf(context)?.stack);
    }
  }

  @override
  void dispose() {
    _unsubNode?.call();
    _unsubStack?.call();
    _unsubNode = null;
    _unsubStack = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStack = widget.stack ?? KernelActivationScope.maybeOf(context)?.stack;
    final blockedByModal = effectiveStack?.isInputBlockedFor(widget.activatable.activationId) ?? false;
    final allowInput = !blockedByModal &&
        (effectiveStack == null || widget.activatable.active || !widget.activatable.modal);

    Widget content = AbsorbPointer(
      absorbing: !allowInput,
      child: FocusScope(
        canRequestFocus: allowInput,
        child: widget.child,
      ),
    );

    if (effectiveStack != null) {
      content = KernelActivationScope(
        stack: effectiveStack,
        activeNode: effectiveStack.activeNode,
        revision: _revision,
        child: content,
      );
    }
    return content;
  }
}
