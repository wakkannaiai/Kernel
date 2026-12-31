import 'package:flutter/widgets.dart';

import 'kernel_activation.dart';
import 'kernel_binding.dart';
import 'kernel_binding_bridge.dart';
import 'kernel_handler.dart';
import 'kernel_messaging.dart';
import 'kernel_messaging_bridge.dart';
import 'kernel_state.dart';

/// Assembles an [IHandlerContext] from local node attachments and ambient scopes,
/// binding all [IHandler] instances on mount and unbinding cleanly on dispose.
class KernelHandlerBridge extends StatefulWidget {
  const KernelHandlerBridge({
    super.key,
    required this.nodeId,
    required this.handlers,
    required this.child,
    this.dataSource,
    this.commandBus,
    this.messageBus,
    this.stateMachine,
    this.activatable,
  });

  final String nodeId;
  final List<IHandler> handlers;
  final IDataSource? dataSource;
  final ICommandable? commandBus;
  final IMessageBus? messageBus;
  final IStatable? stateMachine;
  final IActivatable? activatable;
  final Widget child;

  @override
  State<KernelHandlerBridge> createState() => _KernelHandlerBridgeState();
}

class _KernelHandlerBridgeState extends State<KernelHandlerBridge> {
  final List<IHandler> _bound = <IHandler>[];

  void _unbindAll() {
    for (final handler in _bound) {
      handler.unbindContext();
    }
    _bound.clear();
  }

  void _rebindAll() {
    _unbindAll();
    if (widget.handlers.isEmpty) return;

    final dataSource = widget.dataSource ?? KernelDataSourceScope.maybeOf(context);
    final msgScope = KernelMessagingScope.maybeOf(context);
    final commandBus = widget.commandBus ?? msgScope?.commandBus;
    final messageBus = widget.messageBus ?? msgScope?.messageBus;

    for (final handler in widget.handlers) {
      final ctx = createKernelHandlerContext(
        nodeId: widget.nodeId,
        dataSource: dataSource,
        commandBus: commandBus,
        messageBus: messageBus,
        stateMachine: widget.stateMachine,
        activatable: widget.activatable,
      );
      handler.bindContext(ctx);
      _bound.add(handler);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebindAll();
  }

  @override
  void didUpdateWidget(covariant KernelHandlerBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _rebindAll();
  }

  @override
  void dispose() {
    _unbindAll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
