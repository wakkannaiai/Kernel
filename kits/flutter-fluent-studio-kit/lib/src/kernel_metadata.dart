import 'kernel_behaviors.dart';
import 'kernel_runtime_types.dart';

/// Review comment recorded directly on a node's runtime metadata.
class KernelNodeCommentRecord {
  const KernelNodeCommentRecord({
    required this.id,
    required this.comment,
    this.author,
    required this.timestamp,
    this.resolved = false,
  });

  final String id;
  final String comment;
  final String? author;
  final int timestamp;
  final bool resolved;

  KernelNodeCommentRecord copyWith({bool? resolved}) => KernelNodeCommentRecord(
        id: id,
        comment: comment,
        author: author,
        timestamp: timestamp,
        resolved: resolved ?? this.resolved,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'comment': comment,
        if (author != null) 'author': author,
        'timestamp': timestamp,
        'resolved': resolved,
      };
}

/// Serializable snapshot of an `IRuntimeMetadata` attachment.
class KernelRuntimeMetadataSnapshot {
  const KernelRuntimeMetadataSnapshot({
    required this.nodeId,
    required this.component,
    required this.role,
    this.label,
    this.prompt,
    this.sourceRef,
    this.bindKey,
    required this.tags,
    required this.annotations,
    required this.comments,
    required this.attachedCapabilities,
    required this.version,
  });

  final String nodeId;
  final String component;
  final KernelNodeRole role;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? bindKey;
  final List<String> tags;
  final Map<String, Object?> annotations;
  final List<KernelNodeCommentRecord> comments;
  final List<String> attachedCapabilities;
  final int version;

  Map<String, Object?> toJson() => <String, Object?>{
        'nodeId': nodeId,
        'component': component,
        'role': role.wireValue,
        if (label != null) 'label': label,
        if (prompt != null) 'prompt': prompt,
        if (sourceRef != null) 'sourceRef': sourceRef,
        if (bindKey != null) 'bindKey': bindKey,
        'tags': tags,
        'annotations': annotations,
        'comments': comments.map((c) => c.toJson()).toList(growable: false),
        'attachedCapabilities': attachedCapabilities,
        'version': version,
      };
}

/// Listener notified whenever any field on `IRuntimeMetadata` changes.
typedef KernelRuntimeMetadataChangeListener = void Function(
  KernelRuntimeMetadataSnapshot snapshot,
);

/// Orthogonal runtime identity/provenance/review metadata attached to a `KernelNode`.
abstract interface class IRuntimeMetadata implements IAttachable {
  @override
  String get attachmentKind;

  String get nodeId;
  String get component;
  KernelNodeRole get role;
  String? get label;
  String? get prompt;
  String? get sourceRef;
  String? get bindKey;
  List<String> get tags;
  Map<String, Object?> get annotations;
  List<KernelNodeCommentRecord> get comments;
  List<String> get attachedCapabilities;
  int get version;

  void setLabel(String? label);
  void setPrompt(String? prompt);
  void setSourceRef(String? sourceRef);
  void setBindKey(String? bindKey);
  bool addTag(String tag);
  bool removeTag(String tag);
  bool hasTag(String tag);
  void setAnnotation(String key, Object? value);
  bool removeAnnotation(String key);
  KernelNodeCommentRecord addComment(String comment, {String? author});
  bool resolveComment(String commentId);
  void syncCapabilities(Iterable<String> capabilities);
  void Function() subscribe(KernelRuntimeMetadataChangeListener listener);
  KernelRuntimeMetadataSnapshot readMetadata();
}

/// Default orthogonal `IRuntimeMetadata` storing identity, provenance, tags, annotations, and comments.
class KernelRuntimeMetadata implements IRuntimeMetadata {
  KernelRuntimeMetadata({
    required this.nodeId,
    required this.component,
    KernelNodeRole? role,
    String? label,
    String? prompt,
    String? sourceRef,
    String? bindKey,
    Iterable<String> tags = const <String>[],
    Map<String, Object?> annotations = const <String, Object?>{},
    Iterable<String> attachedCapabilities = const <String>[],
  })  : role = role ?? inferKernelNodeRole(component),
        _label = label,
        _prompt = prompt,
        _sourceRef = sourceRef,
        _bindKey = bindKey,
        _tags = Set<String>.from(tags),
        _annotations = Map<String, Object?>.from(annotations),
        _attachedCapabilities = List<String>.from(attachedCapabilities);

  @override
  String get attachmentKind => 'metadata';

  @override
  final String nodeId;

  @override
  final String component;

  @override
  final KernelNodeRole role;

  String? _attachedNodeId;
  String? _label;
  String? _prompt;
  String? _sourceRef;
  String? _bindKey;
  final Set<String> _tags;
  final Map<String, Object?> _annotations;
  final List<KernelNodeCommentRecord> _comments = <KernelNodeCommentRecord>[];
  List<String> _attachedCapabilities;
  int _commentSeq = 0;
  int _version = 0;
  final Set<KernelRuntimeMetadataChangeListener> _listeners =
      <KernelRuntimeMetadataChangeListener>{};

  @override
  String? get attachedNodeId => _attachedNodeId;

  @override
  String? get label => _label;

  @override
  String? get prompt => _prompt;

  @override
  String? get sourceRef => _sourceRef;

  @override
  String? get bindKey => _bindKey;

  @override
  List<String> get tags => List<String>.unmodifiable(_tags);

  @override
  Map<String, Object?> get annotations => Map<String, Object?>.unmodifiable(_annotations);

  @override
  List<KernelNodeCommentRecord> get comments => List<KernelNodeCommentRecord>.unmodifiable(_comments);

  @override
  List<String> get attachedCapabilities => List<String>.unmodifiable(_attachedCapabilities);

  @override
  int get version => _version;

  @override
  void onAttach(String nodeId) {
    _attachedNodeId = nodeId;
  }

  @override
  void onDetach(String nodeId) {
    _attachedNodeId = null;
  }

  void _notify() {
    _version += 1;
    final snap = readMetadata();
    for (final listener in List<KernelRuntimeMetadataChangeListener>.of(_listeners)) {
      listener(snap);
    }
  }

  @override
  void setLabel(String? label) {
    if (_label == label) return;
    _label = label;
    _notify();
  }

  @override
  void setPrompt(String? prompt) {
    if (_prompt == prompt) return;
    _prompt = prompt;
    _notify();
  }

  @override
  void setSourceRef(String? sourceRef) {
    if (_sourceRef == sourceRef) return;
    _sourceRef = sourceRef;
    _notify();
  }

  @override
  void setBindKey(String? bindKey) {
    if (_bindKey == bindKey) return;
    _bindKey = bindKey;
    _notify();
  }

  @override
  bool addTag(String tag) {
    if (tag.isEmpty || !_tags.add(tag)) return false;
    _notify();
    return true;
  }

  @override
  bool removeTag(String tag) {
    if (!_tags.remove(tag)) return false;
    _notify();
    return true;
  }

  @override
  bool hasTag(String tag) => _tags.contains(tag);

  @override
  void setAnnotation(String key, Object? value) {
    if (key.isEmpty) return;
    _annotations[key] = value;
    _notify();
  }

  @override
  bool removeAnnotation(String key) {
    if (!_annotations.containsKey(key)) return false;
    _annotations.remove(key);
    _notify();
    return true;
  }

  @override
  KernelNodeCommentRecord addComment(String comment, {String? author}) {
    _commentSeq += 1;
    final record = KernelNodeCommentRecord(
      id: 'cmt_$_commentSeq',
      comment: comment,
      author: author,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    _comments.add(record);
    _notify();
    return record;
  }

  @override
  bool resolveComment(String commentId) {
    final idx = _comments.indexWhere((c) => c.id == commentId);
    if (idx < 0 || _comments[idx].resolved) return false;
    _comments[idx] = _comments[idx].copyWith(resolved: true);
    _notify();
    return true;
  }

  @override
  void syncCapabilities(Iterable<String> capabilities) {
    final next = capabilities.toSet().toList()..sort();
    if (next.length == _attachedCapabilities.length) {
      var same = true;
      for (var i = 0; i < next.length; i += 1) {
        if (next[i] != _attachedCapabilities[i]) {
          same = false;
          break;
        }
      }
      if (same) return;
    }
    _attachedCapabilities = next;
    _notify();
  }

  @override
  void Function() subscribe(KernelRuntimeMetadataChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelRuntimeMetadataSnapshot readMetadata() => KernelRuntimeMetadataSnapshot(
        nodeId: nodeId,
        component: component,
        role: role,
        label: _label,
        prompt: _prompt,
        sourceRef: _sourceRef,
        bindKey: _bindKey,
        tags: List<String>.unmodifiable(_tags),
        annotations: Map<String, Object?>.unmodifiable(_annotations),
        comments: List<KernelNodeCommentRecord>.unmodifiable(_comments),
        attachedCapabilities: List<String>.unmodifiable(_attachedCapabilities),
        version: _version,
      );
}

/// Factory creating an `IRuntimeMetadata` without coupling callers to the concrete class.
IRuntimeMetadata createKernelRuntimeMetadata({
  required String nodeId,
  required String component,
  KernelNodeRole? role,
  String? label,
  String? prompt,
  String? sourceRef,
  String? bindKey,
  Iterable<String> tags = const <String>[],
  Map<String, Object?> annotations = const <String, Object?>{},
  Iterable<String> attachedCapabilities = const <String>[],
}) =>
    KernelRuntimeMetadata(
      nodeId: nodeId,
      component: component,
      role: role,
      label: label,
      prompt: prompt,
      sourceRef: sourceRef,
      bindKey: bindKey,
      tags: tags,
      annotations: annotations,
      attachedCapabilities: attachedCapabilities,
    );
