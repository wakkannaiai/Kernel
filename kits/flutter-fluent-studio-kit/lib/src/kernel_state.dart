import 'kernel_behaviors.dart';

/// Static metadata describing one state inside an [IStatable] machine.
class KernelStateNodeSpec {
  const KernelStateNodeSpec({
    required this.id,
    this.label,
    this.tags = const <String>[],
    this.isFinal = false,
    this.metadata,
  });

  final String id;
  final String? label;
  final List<String> tags;
  final bool isFinal;
  final Map<String, Object?>? metadata;
}

/// Evaluation context passed to a transition guard predicate.
class KernelStateTransitionContext {
  const KernelStateTransitionContext({
    required this.from,
    required this.to,
    required this.event,
    this.payload,
    required this.context,
  });

  final String from;
  final String to;
  final String event;
  final Object? payload;
  final Map<String, Object?> context;
}

/// Audit record emitted whenever a state transition occurs.
class KernelStateTransitionRecord {
  const KernelStateTransitionRecord({
    required this.from,
    required this.to,
    required this.event,
    required this.timestamp,
    this.actionTriggered,
    this.forced = false,
  });

  final String from;
  final String to;
  final String event;
  final int timestamp;
  final String? actionTriggered;
  final bool forced;

  Map<String, Object?> toJson() => <String, Object?>{
        'from': from,
        'to': to,
        'event': event,
        'timestamp': timestamp,
        'actionTriggered': ?actionTriggered,
        if (forced) 'forced': true,
      };
}

/// Declarative edge connecting a source state (`'*'` for wildcard) and event to a target state.
class KernelStateTransitionSpec {
  const KernelStateTransitionSpec({
    required this.from,
    required this.event,
    required this.to,
    this.guard,
    this.action,
    this.onTransition,
  });

  final String from;
  final String event;
  final String to;
  final bool Function(KernelStateTransitionContext ctx)? guard;
  final String? action;
  final void Function(KernelStateTransitionRecord record)? onTransition;
}

/// Deterministic outcome returned by `send`, `forceState`, or `reset`.
class KernelStateTransitionResult {
  const KernelStateTransitionResult({
    required this.ok,
    required this.from,
    required this.to,
    required this.event,
    required this.changed,
    this.actionTriggered,
    this.reason,
  });

  final bool ok;
  final String from;
  final String to;
  final String event;
  final bool changed;
  final String? actionTriggered;
  final String? reason;

  Map<String, Object?> toJson() => <String, Object?>{
        'ok': ok,
        'from': from,
        'to': to,
        'event': event,
        'changed': changed,
        'actionTriggered': ?actionTriggered,
        'reason': ?reason,
      };
}

/// Serializable snapshot of an [IStatable] finite state machine.
class KernelStateMachineSnapshot {
  const KernelStateMachineSnapshot({
    required this.currentState,
    required this.previousState,
    required this.initialState,
    required this.tags,
    required this.availableEvents,
    required this.transitionCount,
    required this.isFinal,
    this.context,
    this.lastTransition,
  });

  final String currentState;
  final String? previousState;
  final String initialState;
  final List<String> tags;
  final List<String> availableEvents;
  final int transitionCount;
  final bool isFinal;
  final Map<String, Object?>? context;
  final KernelStateTransitionRecord? lastTransition;

  Map<String, Object?> toJson() => <String, Object?>{
        'currentState': currentState,
        'previousState': previousState,
        'initialState': initialState,
        'tags': tags,
        'availableEvents': availableEvents,
        'transitionCount': transitionCount,
        'isFinal': isFinal,
        'context': ?context,
        if (lastTransition != null) 'lastTransition': lastTransition!.toJson(),
      };
}

/// Listener notified whenever an [IStatable] machine transitions or resets.
typedef KernelStateChangeListener = void Function(
  KernelStateTransitionRecord record,
  KernelStateMachineSnapshot snapshot,
);

/// Callback invoked when a transition emits a semantic action name.
typedef KernelStateActionCallback = void Function(
  String action,
  KernelStateTransitionRecord record,
  Object? payload,
);

/// Orthogonal finite state machine capability attachable to any `KernelNode`.
abstract interface class IStatable implements IAttachable {
  String get currentState;
  String? get previousState;
  String get initialState;
  List<String> get stateIds;
  List<KernelStateTransitionSpec> get transitions;
  List<KernelStateTransitionRecord> get history;
  Map<String, Object?> get context;

  KernelStateNodeSpec? getStateSpec(String stateId);
  bool isIn(String stateId);
  bool hasTag(String tag);
  bool canSend(String event, [Object? payload]);
  List<String> getAvailableEvents();
  KernelStateTransitionResult send(String event, [Object? payload]);
  KernelStateTransitionResult forceState(String stateId, [String? reason]);
  KernelStateTransitionResult reset();
  void setContextValue(String key, Object? value);
  void Function() subscribe(KernelStateChangeListener listener);
  KernelStateMachineSnapshot readMachineState();
}

/// Default orthogonal [IStatable] finite state machine implementation.
class KernelStateMachine implements IStatable {
  KernelStateMachine({
    required this.initialState,
    required List<Object> states,
    required List<KernelStateTransitionSpec> transitions,
    Map<String, Object?> initialContext = const <String, Object?>{},
    int maxHistory = 32,
    this.onAction,
  })  : transitions = List<KernelStateTransitionSpec>.unmodifiable(transitions),
        _initialContext = Map<String, Object?>.from(initialContext),
        _maxHistory = maxHistory < 1 ? 1 : maxHistory,
        _currentState = initialState,
        _context = Map<String, Object?>.from(initialContext) {
    final ids = <String>[];
    for (final raw in states) {
      final KernelStateNodeSpec spec;
      if (raw is String) {
        spec = KernelStateNodeSpec(id: raw);
      } else if (raw is KernelStateNodeSpec) {
        spec = raw;
      } else {
        throw ArgumentError('Each state must be a String or KernelStateNodeSpec.');
      }
      if (!_stateSpecs.containsKey(spec.id)) ids.add(spec.id);
      _stateSpecs[spec.id] = spec;
    }
    if (!_stateSpecs.containsKey(initialState)) {
      throw RangeError('Initial state "$initialState" is not declared in states.');
    }
    stateIds = List<String>.unmodifiable(ids);
  }

  @override
  final String initialState;
  @override
  late final List<String> stateIds;
  @override
  final List<KernelStateTransitionSpec> transitions;
  final Map<String, KernelStateNodeSpec> _stateSpecs = <String, KernelStateNodeSpec>{};
  final Map<String, Object?> _initialContext;
  final int _maxHistory;
  final KernelStateActionCallback? onAction;

  String? _attachedNodeId;
  String _currentState;
  String? _previousState;
  int _transitionCount = 0;
  final List<KernelStateTransitionRecord> _history = <KernelStateTransitionRecord>[];
  Map<String, Object?> _context;
  final Set<KernelStateChangeListener> _listeners = <KernelStateChangeListener>{};

  @override
  String get attachmentKind => 'state';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  String get currentState => _currentState;
  @override
  String? get previousState => _previousState;
  @override
  List<KernelStateTransitionRecord> get history =>
      List<KernelStateTransitionRecord>.unmodifiable(_history);
  @override
  Map<String, Object?> get context => Map<String, Object?>.unmodifiable(_context);

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  @override
  KernelStateNodeSpec? getStateSpec(String stateId) => _stateSpecs[stateId];

  @override
  bool isIn(String stateId) => _currentState == stateId;

  @override
  bool hasTag(String tag) => _stateSpecs[_currentState]?.tags.contains(tag) ?? false;

  List<KernelStateTransitionSpec> _matchingTransitions(String event) {
    final exact = <KernelStateTransitionSpec>[];
    final wildcard = <KernelStateTransitionSpec>[];
    for (final t in transitions) {
      if (t.event != event) continue;
      if (t.from == _currentState) {
        exact.add(t);
      } else if (t.from == '*') {
        wildcard.add(t);
      }
    }
    return <KernelStateTransitionSpec>[...exact, ...wildcard];
  }

  @override
  bool canSend(String event, [Object? payload]) {
    if (_stateSpecs[_currentState]?.isFinal ?? false) return false;
    final candidates = _matchingTransitions(event);
    for (final t in candidates) {
      if (!_stateSpecs.containsKey(t.to)) continue;
      final guard = t.guard;
      if (guard == null) return true;
      final allowed = guard(
        KernelStateTransitionContext(
          from: _currentState,
          to: t.to,
          event: event,
          payload: payload,
          context: context,
        ),
      );
      if (allowed) return true;
    }
    return false;
  }

  @override
  List<String> getAvailableEvents() {
    if (_stateSpecs[_currentState]?.isFinal ?? false) return const <String>[];
    final events = <String>{};
    for (final t in transitions) {
      if ((t.from == _currentState || t.from == '*') && _stateSpecs.containsKey(t.to)) {
        events.add(t.event);
      }
    }
    return events.toList(growable: false);
  }

  void _recordAndNotify(KernelStateTransitionRecord record) {
    _history.add(record);
    if (_history.length > _maxHistory) {
      _history.removeRange(0, _history.length - _maxHistory);
    }
    final snapshot = readMachineState();
    for (final listener in List<KernelStateChangeListener>.of(_listeners)) {
      listener(record, snapshot);
    }
  }

  @override
  KernelStateTransitionResult send(String event, [Object? payload]) {
    final from = _currentState;
    if (_stateSpecs[from]?.isFinal ?? false) {
      return KernelStateTransitionResult(
        ok: false,
        from: from,
        to: from,
        event: event,
        changed: false,
        reason: 'State "$from" is final and cannot process event "$event".',
      );
    }

    final candidates = _matchingTransitions(event);
    if (candidates.isEmpty) {
      return KernelStateTransitionResult(
        ok: false,
        from: from,
        to: from,
        event: event,
        changed: false,
        reason: 'No transition for event "$event" from state "$from".',
      );
    }

    KernelStateTransitionSpec? matched;
    for (final t in candidates) {
      final guard = t.guard;
      final allowed = guard == null
          ? true
          : guard(
              KernelStateTransitionContext(
                from: from,
                to: t.to,
                event: event,
                payload: payload,
                context: context,
              ),
            );
      if (allowed) {
        matched = t;
        break;
      }
    }

    if (matched == null) {
      return KernelStateTransitionResult(
        ok: false,
        from: from,
        to: from,
        event: event,
        changed: false,
        reason: 'Transition guard rejected event: "$event".',
      );
    }

    if (!_stateSpecs.containsKey(matched.to)) {
      return KernelStateTransitionResult(
        ok: false,
        from: from,
        to: matched.to,
        event: event,
        changed: false,
        reason: 'Target state "${matched.to}" is not declared.',
      );
    }

    final changed = matched.to != from;
    _previousState = from;
    _currentState = matched.to;
    _transitionCount += 1;

    final record = KernelStateTransitionRecord(
      from: from,
      to: matched.to,
      event: event,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      actionTriggered: matched.action,
    );

    matched.onTransition?.call(record);
    if (matched.action != null && onAction != null) {
      onAction!(matched.action!, record, payload);
    }
    _recordAndNotify(record);

    return KernelStateTransitionResult(
      ok: true,
      from: from,
      to: matched.to,
      event: event,
      changed: changed,
      actionTriggered: matched.action,
    );
  }

  @override
  KernelStateTransitionResult forceState(String stateId, [String? reason]) {
    final from = _currentState;
    if (!_stateSpecs.containsKey(stateId)) {
      return KernelStateTransitionResult(
        ok: false,
        from: from,
        to: from,
        event: '__force__',
        changed: false,
        reason: 'Unknown state "$stateId".',
      );
    }

    final changed = stateId != from;
    _previousState = from;
    _currentState = stateId;
    _transitionCount += 1;

    final record = KernelStateTransitionRecord(
      from: from,
      to: stateId,
      event: reason ?? '__force__',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      forced: true,
    );
    _recordAndNotify(record);

    return KernelStateTransitionResult(
      ok: true,
      from: from,
      to: stateId,
      event: record.event,
      changed: changed,
    );
  }

  @override
  KernelStateTransitionResult reset() {
    final from = _currentState;
    final changed = initialState != from;
    _previousState = null;
    _currentState = initialState;
    _context = Map<String, Object?>.from(_initialContext);
    _transitionCount += 1;

    final record = KernelStateTransitionRecord(
      from: from,
      to: initialState,
      event: '__reset__',
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    _recordAndNotify(record);

    return KernelStateTransitionResult(
      ok: true,
      from: from,
      to: initialState,
      event: '__reset__',
      changed: changed,
    );
  }

  @override
  void setContextValue(String key, Object? value) {
    _context[key] = value;
  }

  @override
  void Function() subscribe(KernelStateChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelStateMachineSnapshot readMachineState() {
    final spec = _stateSpecs[_currentState];
    return KernelStateMachineSnapshot(
      currentState: _currentState,
      previousState: _previousState,
      initialState: initialState,
      tags: spec == null ? const <String>[] : List<String>.unmodifiable(spec.tags),
      availableEvents: getAvailableEvents(),
      transitionCount: _transitionCount,
      isFinal: spec?.isFinal ?? false,
      context: _context.isEmpty ? null : Map<String, Object?>.unmodifiable(_context),
      lastTransition: _history.isEmpty ? null : _history.last,
    );
  }
}
