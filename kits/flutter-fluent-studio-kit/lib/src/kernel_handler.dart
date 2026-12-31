import 'kernel_activation.dart';
import 'kernel_behaviors.dart';
import 'kernel_binding.dart';
import 'kernel_messaging.dart';
import 'kernel_state.dart';

/// Runtime capability context injected into an [IHandler] when mounted on a node.
abstract interface class IHandlerContext {
  String get nodeId;
  IDataSource? get dataSource;
  ICommandable? get commandBus;
  IMessageBus? get messageBus;
  IStatable? get stateMachine;
  IActivatable? get activatable;

  void registerCleanup(void Function() fn);
  void disposeCleanups();
}

typedef KernelHandlerCommandFn = Object? Function(Object? payload, IHandlerContext ctx);
typedef KernelHandlerTopicFn = void Function(
  Object? payload,
  IHandlerContext ctx,
  String topic,
);

/// Serializable snapshot of an attached [IHandler] unit.
class KernelHandlerSnapshot {
  const KernelHandlerSnapshot({
    required this.handlerId,
    required this.enabled,
    required this.active,
    required this.handledCommands,
    required this.subscribedTopics,
    required this.handledCount,
    this.lastCommand,
    this.lastTopic,
  });

  final String handlerId;
  final bool enabled;
  final bool active;
  final List<String> handledCommands;
  final List<String> subscribedTopics;
  final int handledCount;
  final String? lastCommand;
  final String? lastTopic;

  Map<String, Object?> toJson() => <String, Object?>{
        'handlerId': handlerId,
        'enabled': enabled,
        'active': active,
        'handledCommands': handledCommands,
        'subscribedTopics': subscribedTopics,
        'handledCount': handledCount,
        'lastCommand': ?lastCommand,
        'lastTopic': ?lastTopic,
      };
}

/// Orthogonal client/business logic attachment decoupled from widgets and art layers.
abstract interface class IHandler implements IAttachable {
  String get handlerId;
  List<String> get handledCommands;
  List<String> get subscribedTopics;
  bool get enabled;
  bool get active;
  int get handledCount;

  void bindContext(IHandlerContext ctx);
  void unbindContext();
  bool canHandleCommand(String command);
  KernelCommandResult handleCommand(String command, [Object? payload]);
  void handleMessage(String topic, [Object? payload]);
  void setEnabled(bool enabled);
  KernelHandlerSnapshot readHandlerState();
}

class _DefaultHandlerContext implements IHandlerContext {
  _DefaultHandlerContext({
    required this.nodeId,
    this.dataSource,
    this.commandBus,
    this.messageBus,
    this.stateMachine,
    this.activatable,
  });

  @override
  final String nodeId;
  @override
  final IDataSource? dataSource;
  @override
  final ICommandable? commandBus;
  @override
  final IMessageBus? messageBus;
  @override
  final IStatable? stateMachine;
  @override
  final IActivatable? activatable;

  final List<void Function()> _cleanups = <void Function()>[];

  @override
  void registerCleanup(void Function() fn) => _cleanups.add(fn);

  @override
  void disposeCleanups() {
    while (_cleanups.isNotEmpty) {
      _cleanups.removeLast()();
    }
  }
}

/// Creates an isolated [IHandlerContext] managing cleanup disposers automatically.
IHandlerContext createKernelHandlerContext({
  required String nodeId,
  IDataSource? dataSource,
  ICommandable? commandBus,
  IMessageBus? messageBus,
  IStatable? stateMachine,
  IActivatable? activatable,
}) =>
    _DefaultHandlerContext(
      nodeId: nodeId,
      dataSource: dataSource,
      commandBus: commandBus,
      messageBus: messageBus,
      stateMachine: stateMachine,
      activatable: activatable,
    );

/// Default orthogonal [IHandler] mounting pure business logic onto a `KernelNode`.
class KernelHandler implements IHandler {
  KernelHandler({
    required this.handlerId,
    Map<String, KernelHandlerCommandFn> commands = const <String, KernelHandlerCommandFn>{},
    Map<String, KernelHandlerTopicFn> topics = const <String, KernelHandlerTopicFn>{},
    bool enabled = true,
    this.onBind,
    this.onUnbind,
  })  : _commands = Map<String, KernelHandlerCommandFn>.unmodifiable(commands),
        _topics = Map<String, KernelHandlerTopicFn>.unmodifiable(topics),
        _enabled = enabled;

  @override
  final String handlerId;
  final Map<String, KernelHandlerCommandFn> _commands;
  final Map<String, KernelHandlerTopicFn> _topics;
  final void Function(IHandlerContext ctx)? onBind;
  final void Function()? onUnbind;

  String? _attachedNodeId;
  IHandlerContext? _context;
  bool _enabled;
  int _handledCount = 0;
  String? _lastCommand;
  String? _lastTopic;

  @override
  String get attachmentKind => 'handler';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  List<String> get handledCommands => _commands.keys.toList(growable: false);
  @override
  List<String> get subscribedTopics => _topics.keys.toList(growable: false);
  @override
  bool get enabled => _enabled;
  @override
  bool get active => _context != null;
  @override
  int get handledCount => _handledCount;

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  @override
  void bindContext(IHandlerContext ctx) {
    if (identical(_context, ctx)) return;
    unbindContext();
    _context = ctx;

    final cmdBus = ctx.commandBus;
    if (cmdBus != null) {
      for (final cmd in handledCommands) {
        final dispose = cmdBus.registerHandler(cmd, (payload, _) {
          final outcome = handleCommand(cmd, payload);
          if (!outcome.ok) {
            throw StateError(outcome.reason ?? 'Command "$cmd" failed.');
          }
          return outcome.result;
        });
        ctx.registerCleanup(dispose);
      }
    }

    final msgBus = ctx.messageBus;
    if (msgBus != null) {
      for (final topic in subscribedTopics) {
        final dispose = msgBus.subscribe(topic, (env) {
          handleMessage(env.topic, env.payload);
        });
        ctx.registerCleanup(dispose);
      }
    }

    onBind?.call(ctx);
  }

  @override
  void unbindContext() {
    final ctx = _context;
    if (ctx == null) return;
    onUnbind?.call();
    ctx.disposeCleanups();
    _context = null;
  }

  @override
  bool canHandleCommand(String command) => _enabled && _commands.containsKey(command);

  @override
  KernelCommandResult handleCommand(String command, [Object? payload]) {
    if (!_enabled) {
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: false,
        reason: 'Handler is disabled.',
      );
    }
    final fn = _commands[command];
    if (fn == null) {
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: false,
        reason: 'Unhandled command "$command".',
      );
    }
    final ctx = _context;
    if (ctx == null) {
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: false,
        reason: 'Handler is not bound to a context.',
      );
    }
    try {
      final result = fn(payload, ctx);
      _handledCount += 1;
      _lastCommand = command;
      return KernelCommandResult(
        ok: true,
        command: command,
        handled: true,
        result: result,
      );
    } catch (err) {
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: true,
        reason: err.toString(),
      );
    }
  }

  @override
  void handleMessage(String topic, [Object? payload]) {
    if (!_enabled) return;
    final ctx = _context;
    if (ctx == null) return;
    final fn = _topics[topic] ?? _topics['*'];
    if (fn == null) return;
    _handledCount += 1;
    _lastTopic = topic;
    fn(payload, ctx, topic);
  }

  @override
  void setEnabled(bool enabled) => _enabled = enabled;

  @override
  KernelHandlerSnapshot readHandlerState() => KernelHandlerSnapshot(
        handlerId: handlerId,
        enabled: _enabled,
        active: _context != null,
        handledCommands: handledCommands,
        subscribedTopics: subscribedTopics,
        handledCount: _handledCount,
        lastCommand: _lastCommand,
        lastTopic: _lastTopic,
      );
}
