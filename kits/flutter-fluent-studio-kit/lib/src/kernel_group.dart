import 'kernel_behaviors.dart';
import 'kernel_box.dart';
import 'kernel_runtime_types.dart';

/// Semantic grouping intent describing what an [IGroup] represents.
enum KernelGroupSemanticKind {
  logical('logical'),
  selection('selection'),
  radio('radio'),
  list('list'),
  toolbar('toolbar'),
  section('section'),
  overlay('overlay');

  const KernelGroupSemanticKind(this.wireValue);
  final String wireValue;
}

/// Primary flow axis for linear layout groups.
enum KernelLayoutDirection {
  vertical('vertical'),
  horizontal('horizontal');

  const KernelLayoutDirection(this.wireValue);
  final String wireValue;
}

double _clampUnit(double value) {
  if (!value.isFinite) return 1.0;
  return value.clamp(0.0, 1.0).toDouble();
}

double _clampMin0(double value) => value.isFinite && value > 0 ? value : 0;

int _clampIndex(int index, int max) {
  if (index < 0) return 0;
  if (index > max) return max;
  return index;
}

/// Serializable snapshot of an [IGroup] logical collection state.
class KernelGroupStateSnapshot {
  const KernelGroupStateSnapshot({
    required this.groupId,
    required this.semanticKind,
    this.label,
    required this.memberIds,
    this.activeMemberId,
    required this.exclusiveSelection,
    required this.visible,
    required this.enabled,
    required this.opacity,
    required this.version,
  });

  final String groupId;
  final KernelGroupSemanticKind semanticKind;
  final String? label;
  final List<String> memberIds;
  final String? activeMemberId;
  final bool exclusiveSelection;
  final bool visible;
  final bool enabled;
  final double opacity;
  final int version;

  Map<String, Object?> toJson() => <String, Object?>{
        'groupId': groupId,
        'semanticKind': semanticKind.wireValue,
        'label': ?label,
        'memberIds': memberIds,
        'activeMemberId': ?activeMemberId,
        'exclusiveSelection': exclusiveSelection,
        'visible': visible,
        'enabled': enabled,
        'opacity': opacity,
        'version': version,
      };
}

/// Listener notified whenever an [IGroup] membership or property mutates.
typedef KernelGroupChangeListener = void Function(KernelGroupStateSnapshot snapshot);

/// Orthogonal logical collection capability managing an ordered set of member node IDs.
abstract interface class IGroup implements IAttachable {
  String get groupId;
  KernelGroupSemanticKind get semanticKind;
  String? get label;
  List<String> get memberIds;
  int get count;
  bool get isEmpty;
  bool get exclusiveSelection;
  String? get activeMemberId;
  bool get visible;
  bool get enabled;
  double get opacity;
  int get version;

  bool addMember(String memberId, [int? index]);
  bool removeMember(String memberId);
  bool moveMember(String memberId, int toIndex);
  void reorderMembers(List<String> memberIds);
  bool hasMember(String memberId);
  void clearMembers();
  bool setActiveMember(String? memberId);
  void setVisible(bool visible);
  void setEnabled(bool enabled);
  void setOpacity(double opacity);
  void Function() subscribe(KernelGroupChangeListener listener);
  KernelGroupStateSnapshot readGroupState();
}

/// Per-member spatial placement override inside an [ILayoutGroup].
class KernelLayoutGroupItemSpec {
  const KernelLayoutGroupItemSpec({
    this.flex,
    this.columnSpan,
    this.slot,
    this.alignSelf,
    this.order,
  });

  final int? flex;
  final int? columnSpan;
  final String? slot;
  final KernelBoxCrossAxisAlignment? alignSelf;
  final int? order;

  Map<String, Object?> toJson() => <String, Object?>{
        'flex': ?flex,
        'columnSpan': ?columnSpan,
        'slot': ?slot,
        if (alignSelf != null) 'alignSelf': alignSelf!.wireValue,
        'order': ?order,
      };
}

/// Serializable snapshot of an [ILayoutGroup] combining membership and layout state.
class KernelLayoutGroupStateSnapshot extends KernelGroupStateSnapshot {
  const KernelLayoutGroupStateSnapshot({
    required super.groupId,
    required super.semanticKind,
    super.label,
    required super.memberIds,
    super.activeMemberId,
    required super.exclusiveSelection,
    required super.visible,
    required super.enabled,
    required super.opacity,
    required super.version,
    required this.layout,
    required this.direction,
    required this.gap,
    required this.runGap,
    required this.padding,
    required this.mainAxisAlignment,
    required this.crossAxisAlignment,
    this.columns,
    required this.reverse,
    required this.childControlWidth,
    required this.childControlHeight,
    required this.itemSlots,
  });

  final KernelBoxLayoutKind layout;
  final KernelLayoutDirection direction;
  final double gap;
  final double runGap;
  final KernelBoxEdges padding;
  final KernelBoxMainAxisAlignment mainAxisAlignment;
  final KernelBoxCrossAxisAlignment crossAxisAlignment;
  final int? columns;
  final bool reverse;
  final bool childControlWidth;
  final bool childControlHeight;
  final Map<String, KernelLayoutGroupItemSpec> itemSlots;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        ...super.toJson(),
        'layout': layout.wireValue,
        'direction': direction.wireValue,
        'gap': roundKernelMetric(gap),
        'runGap': roundKernelMetric(runGap),
        'padding': padding.toJson(),
        'mainAxisAlignment': mainAxisAlignment.wireValue,
        'crossAxisAlignment': crossAxisAlignment.wireValue,
        'columns': ?columns,
        'reverse': reverse,
        'childControlWidth': childControlWidth,
        'childControlHeight': childControlHeight,
        'itemSlots': <String, Object?>{
          for (final entry in itemSlots.entries) entry.key: entry.value.toJson(),
        },
      };
}

/// Listener notified whenever an [ILayoutGroup] membership or layout mutates.
typedef KernelLayoutGroupChangeListener = void Function(
  KernelLayoutGroupStateSnapshot snapshot,
);

/// Orthogonal multi-child layout capability extending [IGroup] with spatial arrangement rules.
abstract interface class ILayoutGroup implements IGroup {
  KernelBoxLayoutKind get layout;
  KernelLayoutDirection get direction;
  double get gap;
  double get runGap;
  KernelBoxEdges get padding;
  KernelBoxMainAxisAlignment get mainAxisAlignment;
  KernelBoxCrossAxisAlignment get crossAxisAlignment;
  int? get columns;
  bool get reverse;
  bool get childControlWidth;
  bool get childControlHeight;
  Map<String, KernelLayoutGroupItemSpec> get itemSlots;

  void setLayout(KernelBoxLayoutKind layout);
  void setDirection(KernelLayoutDirection direction);
  void setGap(double gap);
  void setRunGap(double runGap);
  void setPadding(KernelBoxEdges padding);
  void setMainAxisAlignment(KernelBoxMainAxisAlignment alignment);
  void setCrossAxisAlignment(KernelBoxCrossAxisAlignment alignment);
  void setColumns(int? columns);
  void setReverse(bool reverse);
  void setItemSpec(String memberId, KernelLayoutGroupItemSpec spec);
  bool removeItemSpec(String memberId);
  KernelLayoutGroupItemSpec? getItemSpec(String memberId);
  void Function() subscribeLayout(KernelLayoutGroupChangeListener listener);
  KernelLayoutGroupStateSnapshot readLayoutGroupState();
}

/// Default orthogonal [IGroup] managing an ordered member set and group-level flags.
class KernelGroup implements IGroup {
  KernelGroup({
    required this.groupId,
    this.semanticKind = KernelGroupSemanticKind.logical,
    this.label,
    List<String> memberIds = const <String>[],
    String? activeMemberId,
    bool? exclusiveSelection,
    bool visible = true,
    bool enabled = true,
    double opacity = 1.0,
  })  : exclusiveSelection = exclusiveSelection ?? semanticKind == KernelGroupSemanticKind.radio,
        _memberIds = <String>[],
        _visible = visible,
        _enabled = enabled,
        _opacity = _clampUnit(opacity) {
    final seen = <String>{};
    for (final id in memberIds) {
      if (id.isNotEmpty && seen.add(id)) {
        _memberIds.add(id);
      }
    }
    if (activeMemberId != null &&
        (_memberIds.isEmpty || _memberIds.contains(activeMemberId))) {
      _activeMemberId = activeMemberId;
    }
  }

  @override
  final String groupId;
  @override
  final KernelGroupSemanticKind semanticKind;
  @override
  final String? label;
  @override
  final bool exclusiveSelection;

  String? _attachedNodeId;
  final List<String> _memberIds;
  String? _activeMemberId;
  bool _visible;
  bool _enabled;
  double _opacity;
  int _version = 0;
  final Set<KernelGroupChangeListener> _listeners = <KernelGroupChangeListener>{};

  @override
  String get attachmentKind => 'group';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  List<String> get memberIds => List<String>.unmodifiable(_memberIds);
  @override
  int get count => _memberIds.length;
  @override
  bool get isEmpty => _memberIds.isEmpty;
  @override
  String? get activeMemberId => _activeMemberId;
  @override
  bool get visible => _visible;
  @override
  bool get enabled => _enabled;
  @override
  double get opacity => _opacity;
  @override
  int get version => _version;

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  void _notify() {
    _version += 1;
    final snap = readGroupState();
    for (final listener in List<KernelGroupChangeListener>.of(_listeners)) {
      listener(snap);
    }
  }

  @override
  bool addMember(String memberId, [int? index]) {
    if (memberId.isEmpty || _memberIds.contains(memberId)) return false;
    if (index == null) {
      _memberIds.add(memberId);
    } else {
      _memberIds.insert(_clampIndex(index, _memberIds.length), memberId);
    }
    _notify();
    return true;
  }

  @override
  bool removeMember(String memberId) {
    final idx = _memberIds.indexOf(memberId);
    if (idx < 0) return false;
    _memberIds.removeAt(idx);
    if (_activeMemberId == memberId) {
      _activeMemberId = null;
    }
    _notify();
    return true;
  }

  @override
  bool moveMember(String memberId, int toIndex) {
    final fromIdx = _memberIds.indexOf(memberId);
    if (fromIdx < 0) return false;
    final targetIdx = _clampIndex(toIndex, _memberIds.length - 1);
    if (fromIdx == targetIdx) return false;
    _memberIds.removeAt(fromIdx);
    _memberIds.insert(targetIdx, memberId);
    _notify();
    return true;
  }

  @override
  void reorderMembers(List<String> memberIds) {
    final deduped = <String>[];
    final seen = <String>{};
    for (final id in memberIds) {
      if (id.isNotEmpty && seen.add(id)) {
        deduped.add(id);
      }
    }
    var same = deduped.length == _memberIds.length;
    if (same) {
      for (var i = 0; i < deduped.length; i += 1) {
        if (deduped[i] != _memberIds[i]) {
          same = false;
          break;
        }
      }
    }
    if (same) return;
    _memberIds
      ..clear()
      ..addAll(deduped);
    if (_activeMemberId != null && !_memberIds.contains(_activeMemberId)) {
      _activeMemberId = null;
    }
    _notify();
  }

  @override
  bool hasMember(String memberId) => _memberIds.contains(memberId);

  @override
  void clearMembers() {
    if (_memberIds.isEmpty && _activeMemberId == null) return;
    _memberIds.clear();
    _activeMemberId = null;
    _notify();
  }

  @override
  bool setActiveMember(String? memberId) {
    if (memberId != null && _memberIds.isNotEmpty && !_memberIds.contains(memberId)) {
      return false;
    }
    if (_activeMemberId == memberId) return true;
    _activeMemberId = memberId;
    _notify();
    return true;
  }

  @override
  void setVisible(bool visible) {
    if (_visible == visible) return;
    _visible = visible;
    _notify();
  }

  @override
  void setEnabled(bool enabled) {
    if (_enabled == enabled) return;
    _enabled = enabled;
    _notify();
  }

  @override
  void setOpacity(double opacity) {
    final next = _clampUnit(opacity);
    if (_opacity == next) return;
    _opacity = next;
    _notify();
  }

  @override
  void Function() subscribe(KernelGroupChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelGroupStateSnapshot readGroupState() => KernelGroupStateSnapshot(
        groupId: groupId,
        semanticKind: semanticKind,
        label: label,
        memberIds: List<String>.unmodifiable(_memberIds),
        activeMemberId: _activeMemberId,
        exclusiveSelection: exclusiveSelection,
        visible: _visible,
        enabled: _enabled,
        opacity: _opacity,
        version: _version,
      );
}

/// Factory creating an [IGroup] without coupling callers to the concrete class.
IGroup createKernelGroup({
  required String groupId,
  KernelGroupSemanticKind semanticKind = KernelGroupSemanticKind.logical,
  String? label,
  List<String> memberIds = const <String>[],
  String? activeMemberId,
  bool? exclusiveSelection,
  bool visible = true,
  bool enabled = true,
  double opacity = 1.0,
}) =>
    KernelGroup(
      groupId: groupId,
      semanticKind: semanticKind,
      label: label,
      memberIds: memberIds,
      activeMemberId: activeMemberId,
      exclusiveSelection: exclusiveSelection,
      visible: visible,
      enabled: enabled,
      opacity: opacity,
    );

/// Default orthogonal [ILayoutGroup] composing [IGroup] membership with multi-child layout rules.
class KernelLayoutGroup implements ILayoutGroup {
  KernelLayoutGroup({
    required String groupId,
    KernelGroupSemanticKind semanticKind = KernelGroupSemanticKind.logical,
    String? label,
    List<String> memberIds = const <String>[],
    String? activeMemberId,
    bool? exclusiveSelection,
    bool visible = true,
    bool enabled = true,
    double opacity = 1.0,
    KernelBoxLayoutKind layout = KernelBoxLayoutKind.stack,
    KernelLayoutDirection? direction,
    double gap = 0,
    double? runGap,
    KernelBoxEdges padding = KernelBoxEdges.zero,
    KernelBoxMainAxisAlignment mainAxisAlignment = KernelBoxMainAxisAlignment.start,
    KernelBoxCrossAxisAlignment crossAxisAlignment = KernelBoxCrossAxisAlignment.start,
    int? columns,
    bool reverse = false,
    this.childControlWidth = false,
    this.childControlHeight = false,
    Map<String, KernelLayoutGroupItemSpec> itemSlots =
        const <String, KernelLayoutGroupItemSpec>{},
  })  : _group = createKernelGroup(
          groupId: groupId,
          semanticKind: semanticKind,
          label: label,
          memberIds: memberIds,
          activeMemberId: activeMemberId,
          exclusiveSelection: exclusiveSelection,
          visible: visible,
          enabled: enabled,
          opacity: opacity,
        ),
        _layout = layout,
        _direction = direction ??
            (layout == KernelBoxLayoutKind.row
                ? KernelLayoutDirection.horizontal
                : KernelLayoutDirection.vertical),
        _gap = _clampMin0(gap),
        _runGap = _clampMin0(runGap ?? gap),
        _padding = padding,
        _mainAxisAlignment = mainAxisAlignment,
        _crossAxisAlignment = crossAxisAlignment,
        _columns = columns == null ? null : (columns < 1 ? 1 : columns),
        _reverse = reverse,
        _itemSlots = Map<String, KernelLayoutGroupItemSpec>.from(itemSlots) {
    _group.subscribe((_) => _emitChange(false));
  }

  final IGroup _group;
  KernelBoxLayoutKind _layout;
  KernelLayoutDirection _direction;
  double _gap;
  double _runGap;
  KernelBoxEdges _padding;
  KernelBoxMainAxisAlignment _mainAxisAlignment;
  KernelBoxCrossAxisAlignment _crossAxisAlignment;
  int? _columns;
  bool _reverse;
  @override
  final bool childControlWidth;
  @override
  final bool childControlHeight;
  final Map<String, KernelLayoutGroupItemSpec> _itemSlots;
  int _layoutVersion = 0;
  final Set<KernelGroupChangeListener> _groupListeners = <KernelGroupChangeListener>{};
  final Set<KernelLayoutGroupChangeListener> _layoutListeners =
      <KernelLayoutGroupChangeListener>{};

  @override
  String get attachmentKind => 'layout_group';
  @override
  String? get attachedNodeId => _group.attachedNodeId;
  @override
  String get groupId => _group.groupId;
  @override
  KernelGroupSemanticKind get semanticKind => _group.semanticKind;
  @override
  String? get label => _group.label;
  @override
  List<String> get memberIds => _group.memberIds;
  @override
  int get count => _group.count;
  @override
  bool get isEmpty => _group.isEmpty;
  @override
  bool get exclusiveSelection => _group.exclusiveSelection;
  @override
  String? get activeMemberId => _group.activeMemberId;
  @override
  bool get visible => _group.visible;
  @override
  bool get enabled => _group.enabled;
  @override
  double get opacity => _group.opacity;
  @override
  int get version => _group.version + _layoutVersion;

  @override
  KernelBoxLayoutKind get layout => _layout;
  @override
  KernelLayoutDirection get direction => _direction;
  @override
  double get gap => _gap;
  @override
  double get runGap => _runGap;
  @override
  KernelBoxEdges get padding => _padding;
  @override
  KernelBoxMainAxisAlignment get mainAxisAlignment => _mainAxisAlignment;
  @override
  KernelBoxCrossAxisAlignment get crossAxisAlignment => _crossAxisAlignment;
  @override
  int? get columns => _columns;
  @override
  bool get reverse => _reverse;
  @override
  Map<String, KernelLayoutGroupItemSpec> get itemSlots =>
      Map<String, KernelLayoutGroupItemSpec>.unmodifiable(_itemSlots);

  @override
  void onAttach(String nodeId) => _group.onAttach(nodeId);
  @override
  void onDetach(String nodeId) => _group.onDetach(nodeId);

  void _emitChange(bool bumpLayout) {
    if (bumpLayout) _layoutVersion += 1;
    final groupSnap = readGroupState();
    for (final listener in List<KernelGroupChangeListener>.of(_groupListeners)) {
      listener(groupSnap);
    }
    final layoutSnap = readLayoutGroupState();
    for (final listener in List<KernelLayoutGroupChangeListener>.of(_layoutListeners)) {
      listener(layoutSnap);
    }
  }

  @override
  bool addMember(String memberId, [int? index]) => _group.addMember(memberId, index);

  @override
  bool removeMember(String memberId) {
    final hadSlot = _itemSlots.remove(memberId) != null;
    final removed = _group.removeMember(memberId);
    if (!removed && hadSlot) {
      _emitChange(true);
    }
    return removed;
  }

  @override
  bool moveMember(String memberId, int toIndex) => _group.moveMember(memberId, toIndex);

  @override
  void reorderMembers(List<String> memberIds) {
    final keep = memberIds.toSet();
    _itemSlots.removeWhere((key, _) => !keep.contains(key));
    _group.reorderMembers(memberIds);
  }

  @override
  bool hasMember(String memberId) => _group.hasMember(memberId);

  @override
  void clearMembers() {
    final hadSlots = _itemSlots.isNotEmpty;
    _itemSlots.clear();
    final prevVersion = _group.version;
    _group.clearMembers();
    if (hadSlots && _group.version == prevVersion) {
      _emitChange(true);
    }
  }

  @override
  bool setActiveMember(String? memberId) => _group.setActiveMember(memberId);
  @override
  void setVisible(bool visible) => _group.setVisible(visible);
  @override
  void setEnabled(bool enabled) => _group.setEnabled(enabled);
  @override
  void setOpacity(double opacity) => _group.setOpacity(opacity);

  @override
  void setLayout(KernelBoxLayoutKind layout) {
    if (_layout == layout) return;
    _layout = layout;
    if (layout == KernelBoxLayoutKind.row) {
      _direction = KernelLayoutDirection.horizontal;
    } else if (layout == KernelBoxLayoutKind.stack) {
      _direction = KernelLayoutDirection.vertical;
    }
    _emitChange(true);
  }

  @override
  void setDirection(KernelLayoutDirection direction) {
    if (_direction == direction) return;
    _direction = direction;
    _emitChange(true);
  }

  @override
  void setGap(double gap) {
    final next = _clampMin0(gap);
    if (_gap == next) return;
    _gap = next;
    _emitChange(true);
  }

  @override
  void setRunGap(double runGap) {
    final next = _clampMin0(runGap);
    if (_runGap == next) return;
    _runGap = next;
    _emitChange(true);
  }

  @override
  void setPadding(KernelBoxEdges padding) {
    _padding = KernelBoxEdges.only(
      top: padding.top,
      right: padding.right,
      bottom: padding.bottom,
      left: padding.left,
    );
    _emitChange(true);
  }

  @override
  void setMainAxisAlignment(KernelBoxMainAxisAlignment alignment) {
    if (_mainAxisAlignment == alignment) return;
    _mainAxisAlignment = alignment;
    _emitChange(true);
  }

  @override
  void setCrossAxisAlignment(KernelBoxCrossAxisAlignment alignment) {
    if (_crossAxisAlignment == alignment) return;
    _crossAxisAlignment = alignment;
    _emitChange(true);
  }

  @override
  void setColumns(int? columns) {
    final next = columns == null ? null : (columns < 1 ? 1 : columns);
    if (_columns == next) return;
    _columns = next;
    _emitChange(true);
  }

  @override
  void setReverse(bool reverse) {
    if (_reverse == reverse) return;
    _reverse = reverse;
    _emitChange(true);
  }

  @override
  void setItemSpec(String memberId, KernelLayoutGroupItemSpec spec) {
    if (memberId.isEmpty) return;
    _itemSlots[memberId] = spec;
    _emitChange(true);
  }

  @override
  bool removeItemSpec(String memberId) {
    if (_itemSlots.remove(memberId) == null) return false;
    _emitChange(true);
    return true;
  }

  @override
  KernelLayoutGroupItemSpec? getItemSpec(String memberId) => _itemSlots[memberId];

  @override
  void Function() subscribe(KernelGroupChangeListener listener) {
    _groupListeners.add(listener);
    return () => _groupListeners.remove(listener);
  }

  @override
  void Function() subscribeLayout(KernelLayoutGroupChangeListener listener) {
    _layoutListeners.add(listener);
    return () => _layoutListeners.remove(listener);
  }

  @override
  KernelGroupStateSnapshot readGroupState() => KernelGroupStateSnapshot(
        groupId: groupId,
        semanticKind: semanticKind,
        label: label,
        memberIds: memberIds,
        activeMemberId: activeMemberId,
        exclusiveSelection: exclusiveSelection,
        visible: visible,
        enabled: enabled,
        opacity: opacity,
        version: version,
      );

  @override
  KernelLayoutGroupStateSnapshot readLayoutGroupState() =>
      KernelLayoutGroupStateSnapshot(
        groupId: groupId,
        semanticKind: semanticKind,
        label: label,
        memberIds: memberIds,
        activeMemberId: activeMemberId,
        exclusiveSelection: exclusiveSelection,
        visible: visible,
        enabled: enabled,
        opacity: opacity,
        version: version,
        layout: _layout,
        direction: _direction,
        gap: _gap,
        runGap: _runGap,
        padding: _padding,
        mainAxisAlignment: _mainAxisAlignment,
        crossAxisAlignment: _crossAxisAlignment,
        columns: _columns,
        reverse: _reverse,
        childControlWidth: childControlWidth,
        childControlHeight: childControlHeight,
        itemSlots: Map<String, KernelLayoutGroupItemSpec>.unmodifiable(_itemSlots),
      );
}

/// Factory creating an [ILayoutGroup] without coupling callers to the concrete class.
ILayoutGroup createKernelLayoutGroup({
  required String groupId,
  KernelGroupSemanticKind semanticKind = KernelGroupSemanticKind.logical,
  String? label,
  List<String> memberIds = const <String>[],
  String? activeMemberId,
  bool? exclusiveSelection,
  bool visible = true,
  bool enabled = true,
  double opacity = 1.0,
  KernelBoxLayoutKind layout = KernelBoxLayoutKind.stack,
  KernelLayoutDirection? direction,
  double gap = 0,
  double? runGap,
  KernelBoxEdges padding = KernelBoxEdges.zero,
  KernelBoxMainAxisAlignment mainAxisAlignment = KernelBoxMainAxisAlignment.start,
  KernelBoxCrossAxisAlignment crossAxisAlignment = KernelBoxCrossAxisAlignment.start,
  int? columns,
  bool reverse = false,
  bool childControlWidth = false,
  bool childControlHeight = false,
  Map<String, KernelLayoutGroupItemSpec> itemSlots =
      const <String, KernelLayoutGroupItemSpec>{},
}) =>
    KernelLayoutGroup(
      groupId: groupId,
      semanticKind: semanticKind,
      label: label,
      memberIds: memberIds,
      activeMemberId: activeMemberId,
      exclusiveSelection: exclusiveSelection,
      visible: visible,
      enabled: enabled,
      opacity: opacity,
      layout: layout,
      direction: direction,
      gap: gap,
      runGap: runGap,
      padding: padding,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      columns: columns,
      reverse: reverse,
      childControlWidth: childControlWidth,
      childControlHeight: childControlHeight,
      itemSlots: itemSlots,
    );
