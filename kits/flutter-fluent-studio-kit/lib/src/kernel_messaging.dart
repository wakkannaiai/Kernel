import 'kernel_behaviors.dart';

/// Strongly-typed envelope broadcast over an [IMessageBus].
class KernelMessageEnvelope {
  const KernelMessageEnvelope({
    required this.topic,
    this.payload,
    this.senderNodeId,
    required this.timestamp,
  });

  final String topic;
  final Object? payload;
  final String? senderNodeId;
  final int timestamp;
}

typedef KernelMessageListener = void Function(KernelMessageEnvelope envelope);

/// Cross-module publish/subscribe bus decoupled from widget definitions.
abstract interface class IMessageBus {
  List<KernelMessageEnvelope> get history;
  int publish(String topic, [Object? payload, String? senderNodeId]);
  void Function() subscribe(String topic, KernelMessageListener listener);
  void clearHistory();
}

/// Deterministic outcome returned by [ICommandable.execute].
class KernelCommandResult {
  const KernelCommandResult({
    required this.ok,
    required this.command,
    required this.handled,
    this.result,
    this.reason,
  });

  final bool ok;
  final String command;
  final bool handled;
  final Object? result;
  final String? reason;

  Map<String, Object?> toJson() => <String, Object?>{
        'ok': ok,
        'command': command,
        'handled': handled,
        'result': ?result,
        'reason': ?reason,
      };
}

/// Audit entry stored in an [ICommandable] command history.
class KernelCommandRecord {
  const KernelCommandRecord({
    required this.command,
    required this.handled,
    this.senderNodeId,
    required this.timestamp,
    this.reason,
  });

  final String command;
  final bool handled;
  final String? senderNodeId;
  final int timestamp;
  final String? reason;

  Map<String, Object?> toJson() => <String, Object?>{
        'command': command,
        'handled': handled,
        'senderNodeId': ?senderNodeId,
        'timestamp': timestamp,
        'reason': ?reason,
      };
}

typedef KernelCommandHandlerFn = Object? Function(Object? payload, String? senderNodeId);

/// Serializable snapshot of an [ICommandable] bus.
class KernelCommandBusSnapshot {
  const KernelCommandBusSnapshot({
    required this.busId,
    required this.registeredCommands,
    required this.hasParent,
    required this.historyCount,
    this.lastCommand,
  });

  final String busId;
  final List<String> registeredCommands;
  final bool hasParent;
  final int historyCount;
  final KernelCommandRecord? lastCommand;

  Map<String, Object?> toJson() => <String, Object?>{
        'busId': busId,
        'registeredCommands': registeredCommands,
        'hasParent': hasParent,
        'historyCount': historyCount,
        if (lastCommand != null) 'lastCommand': lastCommand!.toJson(),
      };
}

/// Orthogonal command routing capability supporting hierarchical parent bubbling.
abstract interface class ICommandable implements IAttachable {
  String get busId;
  List<String> get registeredCommands;
  List<KernelCommandRecord> get history;

  void setParent(ICommandable? parent);
  void Function() registerHandler(String command, KernelCommandHandlerFn handler);
  bool unregisterHandler(String command);
  bool hasHandler(String command);
  bool canExecute(String command);
  KernelCommandResult execute(String command, [Object? payload, String? senderNodeId]);
  KernelCommandBusSnapshot readCommandState();
}

bool _topicMatches(String topic, String pattern) {
  if (pattern == '*' || pattern == topic) return true;
  if (pattern.endsWith('.*')) {
    return topic.startsWith(pattern.substring(0, pattern.length - 1));
  }
  return false;
}

class _MessageSubscription {
  _MessageSubscription(this.pattern, this.listener);

  final String pattern;
  final KernelMessageListener listener;
}

/// Default topic/wildcard publish-subscribe message bus with bounded history.
class KernelMessageBus implements IMessageBus {
  KernelMessageBus({int maxHistory = 32}) : _maxHistory = maxHistory < 1 ? 1 : maxHistory;

  final int _maxHistory;
  final Set<_MessageSubscription> _entries = <_MessageSubscription>{};
  final List<KernelMessageEnvelope> _history = <KernelMessageEnvelope>[];

  @override
  List<KernelMessageEnvelope> get history =>
      List<KernelMessageEnvelope>.unmodifiable(_history);

  @override
  int publish(String topic, [Object? payload, String? senderNodeId]) {
    final envelope = KernelMessageEnvelope(
      topic: topic,
      payload: payload,
      senderNodeId: senderNodeId,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    _history.add(envelope);
    if (_history.length > _maxHistory) {
      _history.removeRange(0, _history.length - _maxHistory);
    }
    var delivered = 0;
    for (final entry in List<_MessageSubscription>.of(_entries)) {
      if (_topicMatches(topic, entry.pattern)) {
        entry.listener(envelope);
        delivered += 1;
      }
    }
    return delivered;
  }

  @override
  void Function() subscribe(String topic, KernelMessageListener listener) {
    final entry = _MessageSubscription(topic, listener);
    _entries.add(entry);
    return () => _entries.remove(entry);
  }

  @override
  void clearHistory() => _history.clear();
}

/// Default orthogonal [ICommandable] bus supporting hierarchical parent bubbling.
class KernelCommandBus implements ICommandable {
  KernelCommandBus({this.busId = 'default', int maxHistory = 32})
      : _maxHistory = maxHistory < 1 ? 1 : maxHistory;

  @override
  final String busId;
  final int _maxHistory;
  String? _attachedNodeId;
  ICommandable? _parent;
  final Map<String, KernelCommandHandlerFn> _handlers = <String, KernelCommandHandlerFn>{};
  final List<KernelCommandRecord> _history = <KernelCommandRecord>[];

  @override
  String get attachmentKind => 'command';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  List<String> get registeredCommands => _handlers.keys.toList(growable: false);
  @override
  List<KernelCommandRecord> get history => List<KernelCommandRecord>.unmodifiable(_history);

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  @override
  void setParent(ICommandable? parent) {
    if (identical(parent, this)) return;
    _parent = parent;
  }

  @override
  void Function() registerHandler(String command, KernelCommandHandlerFn handler) {
    _handlers[command] = handler;
    return () {
      if (identical(_handlers[command], handler)) {
        _handlers.remove(command);
      }
    };
  }

  @override
  bool unregisterHandler(String command) => _handlers.remove(command) != null;

  @override
  bool hasHandler(String command) => _handlers.containsKey(command);

  @override
  bool canExecute(String command) =>
      _handlers.containsKey(command) || (_parent?.canExecute(command) ?? false);

  void _pushRecord(KernelCommandRecord record) {
    _history.add(record);
    if (_history.length > _maxHistory) {
      _history.removeRange(0, _history.length - _maxHistory);
    }
  }

  @override
  KernelCommandResult execute(String command, [Object? payload, String? senderNodeId]) {
    final handler = _handlers[command];
    if (handler == null) {
      final parent = _parent;
      if (parent != null) {
        return parent.execute(command, payload, senderNodeId);
      }
      final reason = 'No handler registered for command "$command".';
      _pushRecord(
        KernelCommandRecord(
          command: command,
          handled: false,
          senderNodeId: senderNodeId,
          timestamp: DateTime.now().millisecondsSinceEpoch,
          reason: reason,
        ),
      );
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: false,
        reason: reason,
      );
    }

    try {
      final result = handler(payload, senderNodeId);
      _pushRecord(
        KernelCommandRecord(
          command: command,
          handled: true,
          senderNodeId: senderNodeId,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      return KernelCommandResult(
        ok: true,
        command: command,
        handled: true,
        result: result,
      );
    } catch (err) {
      final reason = err.toString();
      _pushRecord(
        KernelCommandRecord(
          command: command,
          handled: true,
          senderNodeId: senderNodeId,
          timestamp: DateTime.now().millisecondsSinceEpoch,
          reason: reason,
        ),
      );
      return KernelCommandResult(
        ok: false,
        command: command,
        handled: true,
        reason: reason,
      );
    }
  }

  @override
  KernelCommandBusSnapshot readCommandState() => KernelCommandBusSnapshot(
        busId: busId,
        registeredCommands: registeredCommands,
        hasParent: _parent != null,
        historyCount: _history.length,
        lastCommand: _history.isEmpty ? null : _history.last,
      );
}
