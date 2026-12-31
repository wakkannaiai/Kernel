import 'kernel_behaviors.dart';

/// Synchronization direction between an [IDataSource] and a UI target property.
enum KernelBindingMode {
  oneWay('oneWay'),
  oneWayToSource('oneWayToSource'),
  twoWay('twoWay'),
  oneTime('oneTime');

  const KernelBindingMode(this.wireValue);
  final String wireValue;
}

/// Pure bidirectional value converter attached to an [IDataBindable].
class KernelBindingConverter {
  const KernelBindingConverter({
    this.name,
    this.toTarget,
    this.toSource,
  });

  final String? name;
  final Object? Function(Object? value)? toTarget;
  final Object? Function(Object? value)? toSource;
}

/// Change notification emitted by an [IDataSource] when a path value mutates.
class KernelDataSourceChangeEvent {
  const KernelDataSourceChangeEvent({
    required this.path,
    required this.value,
    required this.previousValue,
    required this.version,
  });

  final String path;
  final Object? value;
  final Object? previousValue;
  final int version;
}

typedef KernelDataSourceChangeListener = void Function(KernelDataSourceChangeEvent event);

/// Parses a dot/bracket binding path (e.g. `'items[0].title'`) into segments.
List<Object> parseKernelBindingPath(String path) {
  final trimmed = path.trim();
  if (trimmed.isEmpty) return const <Object>[];
  final segments = <Object>[];
  final re = RegExp(r'([^.\[\]]+)|\[(\d+)\]');
  for (final match in re.allMatches(trimmed)) {
    final key = match.group(1);
    final idx = match.group(2);
    if (key != null) {
      segments.add(key);
    } else if (idx != null) {
      segments.add(int.parse(idx));
    }
  }
  return segments;
}

bool _pathMatchesFilter(String changedPath, String? filter) {
  if (filter == null || filter.isEmpty || filter == '*') return true;
  if (changedPath == filter) return true;
  if (changedPath.startsWith('$filter.') || changedPath.startsWith('$filter[')) return true;
  if (filter.startsWith('$changedPath.') || filter.startsWith('$changedPath[')) return true;
  return false;
}

/// Reactive observable data container inheritable down a `KernelNode` tree.
abstract interface class IDataSource {
  String get sourceId;
  int get version;
  Object? getValue(String path);
  bool setValue(String path, Object? value);
  bool hasPath(String path);
  Map<String, Object?> snapshot();
  void Function() subscribe(
    KernelDataSourceChangeListener listener, [
    String? pathFilter,
  ]);
}

/// Serializable snapshot of an [IDataBindable] connection.
class KernelDataBindingSnapshot {
  const KernelDataBindingSnapshot({
    required this.targetProperty,
    required this.path,
    required this.mode,
    this.sourceId,
    this.currentValue,
    required this.version,
    this.converterName,
  });

  final String targetProperty;
  final String path;
  final KernelBindingMode mode;
  final String? sourceId;
  final Object? currentValue;
  final int version;
  final String? converterName;

  Map<String, Object?> toJson() => <String, Object?>{
        'targetProperty': targetProperty,
        'path': path,
        'mode': mode.wireValue,
        'sourceId': ?sourceId,
        'currentValue': ?currentValue,
        'version': version,
        'converterName': ?converterName,
      };
}

typedef KernelBindingChangeListener = void Function(
  Object? value,
  KernelDataBindingSnapshot snapshot,
);

/// Orthogonal data-binding capability linking a node property to a relative [IDataSource] path.
abstract interface class IDataBindable implements IAttachable {
  String get targetProperty;
  String get path;
  KernelBindingMode get mode;
  IDataSource? get source;
  Object? get currentValue;
  int get version;

  void bindSource(IDataSource? source);
  Object? pullFromSource();
  bool pushToSource(Object? targetValue);
  void Function() subscribe(KernelBindingChangeListener listener);
  KernelDataBindingSnapshot readBindingState();
}

class _DataSourceSubscription {
  _DataSourceSubscription(this.listener, this.pathFilter);

  final KernelDataSourceChangeListener listener;
  final String? pathFilter;
}

/// Default observable [IDataSource] supporting nested dot/bracket paths and change notifications.
class KernelDataSource implements IDataSource {
  KernelDataSource({
    this.sourceId = 'default',
    Map<String, Object?> initialData = const <String, Object?>{},
  }) : _data = Map<String, Object?>.from(initialData);

  @override
  final String sourceId;
  final Map<String, Object?> _data;
  int _version = 0;
  final Set<_DataSourceSubscription> _listeners = <_DataSourceSubscription>{};

  @override
  int get version => _version;

  (bool, Object?) _readBySegments(List<Object> segments) {
    if (segments.isEmpty) return (true, _data);
    Object? cursor = _data;
    for (final seg in segments) {
      if (cursor is Map && seg is String) {
        if (!cursor.containsKey(seg)) return (false, null);
        cursor = cursor[seg];
      } else if (cursor is List && seg is int) {
        if (seg < 0 || seg >= cursor.length) return (false, null);
        cursor = cursor[seg];
      } else {
        return (false, null);
      }
    }
    return (true, cursor);
  }

  @override
  bool hasPath(String path) => _readBySegments(parseKernelBindingPath(path)).$1;

  @override
  Object? getValue(String path) => _readBySegments(parseKernelBindingPath(path)).$2;

  @override
  bool setValue(String path, Object? value) {
    final segments = parseKernelBindingPath(path);
    if (segments.isEmpty) return false;
    final prev = getValue(path);
    if (prev == value) return false;

    Object cursor = _data;
    for (var i = 0; i < segments.length - 1; i += 1) {
      final seg = segments[i];
      final nextSeg = segments[i + 1];
      if (cursor is Map && seg is String) {
        final existing = cursor[seg];
        if (existing is Map || existing is List) {
          cursor = existing!;
        } else {
          final created = nextSeg is int ? <Object?>[] : <String, Object?>{};
          cursor[seg] = created;
          cursor = created;
        }
      } else if (cursor is List && seg is int) {
        while (cursor.length <= seg) {
          cursor.add(null);
        }
        final existing = cursor[seg];
        if (existing is Map || existing is List) {
          cursor = existing!;
        } else {
          final created = nextSeg is int ? <Object?>[] : <String, Object?>{};
          cursor[seg] = created;
          cursor = created;
        }
      } else {
        return false;
      }
    }

    final last = segments.last;
    if (cursor is Map && last is String) {
      cursor[last] = value;
    } else if (cursor is List && last is int) {
      while (cursor.length <= last) {
        cursor.add(null);
      }
      cursor[last] = value;
    } else {
      return false;
    }

    _version += 1;
    final event = KernelDataSourceChangeEvent(
      path: path,
      value: value,
      previousValue: prev,
      version: _version,
    );
    for (final entry in List<_DataSourceSubscription>.of(_listeners)) {
      if (_pathMatchesFilter(path, entry.pathFilter)) {
        entry.listener(event);
      }
    }
    return true;
  }

  @override
  Map<String, Object?> snapshot() => Map<String, Object?>.unmodifiable(_data);

  @override
  void Function() subscribe(
    KernelDataSourceChangeListener listener, [
    String? pathFilter,
  ]) {
    final entry = _DataSourceSubscription(listener, pathFilter);
    _listeners.add(entry);
    return () => _listeners.remove(entry);
  }
}

/// Default orthogonal [IDataBindable] supporting `oneWay`, `twoWay`, `oneWayToSource`, and `oneTime`.
class KernelDataBinding implements IDataBindable {
  KernelDataBinding({
    required this.targetProperty,
    required this.path,
    this.mode = KernelBindingMode.oneWay,
    IDataSource? source,
    this.converter,
  }) {
    if (source != null) bindSource(source);
  }

  @override
  final String targetProperty;
  @override
  final String path;
  @override
  final KernelBindingMode mode;
  final KernelBindingConverter? converter;

  String? _attachedNodeId;
  IDataSource? _source;
  void Function()? _unsubSource;
  Object? _currentValue;
  int _version = 0;
  bool _pushing = false;
  final Set<KernelBindingChangeListener> _listeners = <KernelBindingChangeListener>{};

  @override
  String get attachmentKind => 'binding';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  IDataSource? get source => _source;
  @override
  Object? get currentValue => _currentValue;
  @override
  int get version => _version;

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  void _notifyListeners() {
    final snap = readBindingState();
    for (final listener in List<KernelBindingChangeListener>.of(_listeners)) {
      listener(_currentValue, snap);
    }
  }

  @override
  void bindSource(IDataSource? source) {
    if (_source == source) return;
    _unsubSource?.call();
    _unsubSource = null;
    _source = source;
    if (source != null) {
      if (mode != KernelBindingMode.oneWayToSource) {
        pullFromSource();
      }
      if (mode == KernelBindingMode.oneWay || mode == KernelBindingMode.twoWay) {
        _unsubSource = source.subscribe((_) {
          if (!_pushing) pullFromSource();
        }, path);
      }
    }
  }

  @override
  Object? pullFromSource() {
    final src = _source;
    if (src == null) return _currentValue;
    final raw = src.getValue(path);
    final fn = converter?.toTarget;
    final converted = fn != null ? fn(raw) : raw;
    _currentValue = converted;
    _version += 1;
    _notifyListeners();
    return converted;
  }

  @override
  bool pushToSource(Object? targetValue) {
    if (mode != KernelBindingMode.twoWay && mode != KernelBindingMode.oneWayToSource) {
      return false;
    }
    final src = _source;
    if (src == null) return false;
    final fn = converter?.toSource;
    final sourceValue = fn != null ? fn(targetValue) : targetValue;
    _currentValue = targetValue;
    _version += 1;
    _pushing = true;
    try {
      final changed = src.setValue(path, sourceValue);
      _notifyListeners();
      return changed;
    } finally {
      _pushing = false;
    }
  }

  @override
  void Function() subscribe(KernelBindingChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelDataBindingSnapshot readBindingState() => KernelDataBindingSnapshot(
        targetProperty: targetProperty,
        path: path,
        mode: mode,
        sourceId: _source?.sourceId,
        currentValue: _currentValue,
        version: _version,
        converterName: converter?.name,
      );
}
