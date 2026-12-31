import 'package:flutter/widgets.dart';

import 'kernel_state.dart';

/// Maps conventional [IStatable] state IDs and tags onto Flutter's native [WidgetState] set.
Set<WidgetState> mapStatableToWidgetStates(IStatable machine) {
  final out = <WidgetState>{};
  void addIfMatches(bool cond, WidgetState ws) {
    if (cond) out.add(ws);
  }

  addIfMatches(machine.isIn('hovered') || machine.hasTag('hovered'), WidgetState.hovered);
  addIfMatches(machine.isIn('pressed') || machine.hasTag('pressed'), WidgetState.pressed);
  addIfMatches(machine.isIn('focused') || machine.hasTag('focused'), WidgetState.focused);
  addIfMatches(machine.isIn('selected') || machine.hasTag('selected'), WidgetState.selected);
  addIfMatches(machine.isIn('disabled') || machine.hasTag('disabled'), WidgetState.disabled);
  addIfMatches(machine.isIn('error') || machine.hasTag('error'), WidgetState.error);
  addIfMatches(machine.isIn('dragged') || machine.hasTag('dragged'), WidgetState.dragged);
  addIfMatches(
    machine.isIn('scrolledUnder') || machine.hasTag('scrolledUnder'),
    WidgetState.scrolledUnder,
  );
  return out;
}

/// Inherited scope exposing an ancestor [IStatable] machine and its live state.
class KernelStateScope extends InheritedWidget {
  const KernelStateScope({
    super.key,
    required this.machine,
    required this.currentState,
    required this.transitionCount,
    required super.child,
  });

  final IStatable machine;
  final String currentState;
  final int transitionCount;

  static KernelStateScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelStateScope>();
  }

  static KernelStateScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelStateScope found in context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(KernelStateScope oldWidget) =>
      machine != oldWidget.machine ||
      currentState != oldWidget.currentState ||
      transitionCount != oldWidget.transitionCount;
}

/// Subscribes to an [IStatable] machine, rebuilds descendants via [KernelStateScope],
/// and optionally keeps a native Flutter [WidgetStatesController] synchronized.
class KernelStateBridge extends StatefulWidget {
  const KernelStateBridge({
    super.key,
    required this.machine,
    this.child,
    this.builder,
    this.widgetStatesController,
    this.onStateChanged,
  }) : assert(child != null || builder != null, 'Provide child or builder.');

  final IStatable machine;
  final Widget? child;
  final Widget Function(BuildContext context, IStatable machine, String currentState)? builder;
  final WidgetStatesController? widgetStatesController;
  final VoidCallback? onStateChanged;

  @override
  State<KernelStateBridge> createState() => _KernelStateBridgeState();
}

class _KernelStateBridgeState extends State<KernelStateBridge> {
  void Function()? _unsubscribe;

  void _syncWidgetStates() {
    final ctrl = widget.widgetStatesController;
    if (ctrl != null) {
      ctrl.value = mapStatableToWidgetStates(widget.machine);
    }
  }

  void _subscribe() {
    _unsubscribe?.call();
    _unsubscribe = widget.machine.subscribe((_, _) {
      _syncWidgetStates();
      if (mounted) setState(() {});
      widget.onStateChanged?.call();
    });
    _syncWidgetStates();
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelStateBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.machine != widget.machine) {
      _subscribe();
    } else if (oldWidget.widgetStatesController != widget.widgetStatesController) {
      _syncWidgetStates();
    }
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _unsubscribe = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snap = widget.machine.readMachineState();
    final content = widget.builder != null
        ? widget.builder!(context, widget.machine, snap.currentState)
        : widget.child!;
    return KernelStateScope(
      machine: widget.machine,
      currentState: snap.currentState,
      transitionCount: snap.transitionCount,
      child: content,
    );
  }
}
