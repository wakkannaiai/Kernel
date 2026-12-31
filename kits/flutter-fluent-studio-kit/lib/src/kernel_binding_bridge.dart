import 'package:flutter/widgets.dart';

import 'kernel_binding.dart';

/// Inherited scope propagating an [IDataSource] down a `KernelNode` tree.
class KernelDataSourceScope extends InheritedWidget {
  const KernelDataSourceScope({
    super.key,
    required this.source,
    required super.child,
  });

  final IDataSource source;

  static IDataSource? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelDataSourceScope>()?.source;
  }

  @override
  bool updateShouldNotify(KernelDataSourceScope oldWidget) => source != oldWidget.source;
}

/// Inherited scope exposing live resolved binding values on the current node.
class KernelBindingScope extends InheritedWidget {
  const KernelBindingScope({
    super.key,
    required this.values,
    required this.revision,
    required super.child,
  });

  final Map<String, Object?> values;
  final int revision;

  static KernelBindingScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelBindingScope>();
  }

  static KernelBindingScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelBindingScope found in context.');
    return scope!;
  }

  Object? valueOf(String targetProperty) => values[targetProperty];

  @override
  bool updateShouldNotify(KernelBindingScope oldWidget) => revision != oldWidget.revision;
}

/// Subscribes to attached [IDataBindable]s, auto-binding to the nearest [KernelDataSourceScope].
class KernelBindingBridge extends StatefulWidget {
  const KernelBindingBridge({
    super.key,
    required this.bindings,
    required this.child,
    this.localSource,
    this.onBindingChanged,
  });

  final List<IDataBindable> bindings;
  final IDataSource? localSource;
  final Widget child;
  final VoidCallback? onBindingChanged;

  @override
  State<KernelBindingBridge> createState() => _KernelBindingBridgeState();
}

class _KernelBindingBridgeState extends State<KernelBindingBridge> {
  final List<void Function()> _unsubs = <void Function()>[];
  final Set<IDataBindable> _autoBound = <IDataBindable>{};
  int _revision = 0;

  void _clearSubscriptions() {
    for (final unsub in _unsubs) {
      unsub();
    }
    _unsubs.clear();
  }

  void _bindAndSubscribe(IDataSource? ambientSource) {
    _clearSubscriptions();
    final effectiveSource = widget.localSource ?? ambientSource;
    for (final binding in widget.bindings) {
      if (binding.source == null && effectiveSource != null) {
        binding.bindSource(effectiveSource);
        _autoBound.add(binding);
      } else if (_autoBound.contains(binding) && effectiveSource != null) {
        binding.bindSource(effectiveSource);
      }
      _unsubs.add(
        binding.subscribe((_, _) {
          _revision += 1;
          if (mounted) setState(() {});
          widget.onBindingChanged?.call();
        }),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindAndSubscribe(KernelDataSourceScope.maybeOf(context));
  }

  @override
  void didUpdateWidget(covariant KernelBindingBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bindAndSubscribe(KernelDataSourceScope.maybeOf(context));
  }

  @override
  void dispose() {
    _clearSubscriptions();
    for (final binding in _autoBound) {
      binding.bindSource(null);
    }
    _autoBound.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = <String, Object?>{
      for (final b in widget.bindings) b.targetProperty: b.currentValue,
    };
    return KernelBindingScope(
      values: Map<String, Object?>.unmodifiable(values),
      revision: _revision,
      child: widget.child,
    );
  }
}
