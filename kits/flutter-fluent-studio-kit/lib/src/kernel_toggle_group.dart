import 'kernel_behaviors.dart';
import 'kernel_group.dart';

/// Serializable snapshot of an [IToggleGroup] selection and registered toggle state.
class KernelToggleGroupStateSnapshot extends KernelGroupStateSnapshot {
  const KernelToggleGroupStateSnapshot({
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
    required this.selectedIds,
    required this.allowSwitchOff,
    required this.allowMultiple,
    required this.minSelected,
    this.maxSelected,
    required this.registeredToggleIds,
  });

  final List<String> selectedIds;
  final bool allowSwitchOff;
  final bool allowMultiple;
  final int minSelected;
  final int? maxSelected;
  final List<String> registeredToggleIds;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        ...super.toJson(),
        'selectedIds': selectedIds,
        'allowSwitchOff': allowSwitchOff,
        'allowMultiple': allowMultiple,
        'minSelected': minSelected,
        'maxSelected': ?maxSelected,
        'registeredToggleIds': registeredToggleIds,
      };
}

/// Listener notified whenever an [IToggleGroup] selection, policy, or membership mutates.
typedef KernelToggleGroupChangeListener = void Function(
  KernelToggleGroupStateSnapshot snapshot,
);

/// Classic orthogonal toggle group coordinating single- or multi-select [IToggleable] members.
abstract interface class IToggleGroup implements IGroup {
  bool get allowSwitchOff;
  bool get allowMultiple;
  int get minSelected;
  int? get maxSelected;
  List<String> get selectedIds;
  List<String> get registeredToggleIds;

  void Function() registerToggle(String memberId, IToggleable toggle);
  bool unregisterToggle(String memberId);
  bool isSelected(String memberId);
  bool selectToggle(String memberId);
  bool deselectToggle(String memberId);
  bool toggleMember(String memberId);
  bool syncFromToggle(String memberId, bool checked);
  void selectAll();
  bool clearSelection([bool force = false]);
  void setAllowSwitchOff(bool allow);
  void setAllowMultiple(bool allow);
  void Function() subscribeToggle(KernelToggleGroupChangeListener listener);
  KernelToggleGroupStateSnapshot readToggleGroupState();
}

int _normalizeMin(int raw) => raw < 0 ? 0 : raw;

int? _normalizeMax(int? raw, int minSelected) {
  if (raw == null) return null;
  final floor = minSelected < 1 ? 1 : minSelected;
  return raw < floor ? floor : raw;
}

/// Default orthogonal [IToggleGroup] coordinating single/multi selection across [IToggleable]s.
class KernelToggleGroup implements IToggleGroup {
  KernelToggleGroup({
    required String groupId,
    KernelGroupSemanticKind? semanticKind,
    String? label,
    List<String> memberIds = const <String>[],
    String? activeMemberId,
    List<String>? selectedIds,
    bool? exclusiveSelection,
    bool visible = true,
    bool enabled = true,
    double opacity = 1.0,
    bool allowSwitchOff = false,
    bool allowMultiple = false,
    int minSelected = 0,
    int? maxSelected,
  })  : _allowSwitchOff = allowSwitchOff,
        _allowMultiple = allowMultiple,
        _minSelected = _normalizeMin(minSelected),
        _maxSelected = _normalizeMax(maxSelected, _normalizeMin(minSelected)),
        _group = createKernelGroup(
          groupId: groupId,
          semanticKind: semanticKind ??
              (allowMultiple
                  ? KernelGroupSemanticKind.selection
                  : KernelGroupSemanticKind.radio),
          label: label,
          memberIds: memberIds,
          exclusiveSelection: exclusiveSelection ?? !allowMultiple,
          visible: visible,
          enabled: enabled,
          opacity: opacity,
        ) {
    final seed = selectedIds ??
        (activeMemberId != null ? <String>[activeMemberId] : const <String>[]);
    final seen = <String>{};
    for (final id in seed) {
      if (id.isEmpty || !seen.add(id)) continue;
      if (_group.count > 0 && !_group.hasMember(id)) continue;
      _selectedIds.add(id);
      if (!_allowMultiple) break;
      if (_maxSelected != null && _selectedIds.length >= _maxSelected) break;
    }
    _syncActiveMember();
    _group.subscribe((_) {
      if (!_syncing) _emitChange(false);
    });
  }

  final IGroup _group;
  bool _allowSwitchOff;
  bool _allowMultiple;
  final int _minSelected;
  final int? _maxSelected;
  final List<String> _selectedIds = <String>[];
  final Map<String, IToggleable> _toggles = <String, IToggleable>{};
  int _toggleVersion = 0;
  bool _syncing = false;
  final Set<KernelGroupChangeListener> _groupListeners = <KernelGroupChangeListener>{};
  final Set<KernelToggleGroupChangeListener> _toggleListeners =
      <KernelToggleGroupChangeListener>{};

  @override
  String get attachmentKind => 'toggle_group';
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
  bool get exclusiveSelection => !_allowMultiple;
  @override
  String? get activeMemberId => _group.activeMemberId;
  @override
  bool get visible => _group.visible;
  @override
  bool get enabled => _group.enabled;
  @override
  double get opacity => _group.opacity;
  @override
  int get version => _group.version + _toggleVersion;

  @override
  bool get allowSwitchOff => _allowSwitchOff;
  @override
  bool get allowMultiple => _allowMultiple;
  @override
  int get minSelected => _minSelected;
  @override
  int? get maxSelected => _maxSelected;
  @override
  List<String> get selectedIds => List<String>.unmodifiable(_selectedIds);
  @override
  List<String> get registeredToggleIds => List<String>.unmodifiable(_toggles.keys);

  @override
  void onAttach(String nodeId) => _group.onAttach(nodeId);
  @override
  void onDetach(String nodeId) => _group.onDetach(nodeId);

  int _effectiveMin() {
    if (_group.isEmpty) return 0;
    final base = _allowSwitchOff ? 0 : 1;
    final target = _minSelected > base ? _minSelected : base;
    return target > _group.count ? _group.count : target;
  }

  int? _effectiveMax() => _allowMultiple ? _maxSelected : 1;

  void _syncActiveMember() {
    _syncing = true;
    try {
      _group.setActiveMember(_selectedIds.isEmpty ? null : _selectedIds.first);
    } finally {
      _syncing = false;
    }
  }

  void _applyToggleChecked(String memberId, bool checked) {
    final toggle = _toggles[memberId];
    if (toggle == null || toggle.checked == checked) return;
    toggle.setChecked(checked);
  }

  void _emitChange(bool bumpToggle) {
    if (bumpToggle) _toggleVersion += 1;
    final groupSnap = readGroupState();
    for (final listener in List<KernelGroupChangeListener>.of(_groupListeners)) {
      listener(groupSnap);
    }
    final toggleSnap = readToggleGroupState();
    for (final listener in List<KernelToggleGroupChangeListener>.of(_toggleListeners)) {
      listener(toggleSnap);
    }
  }

  @override
  bool addMember(String memberId, [int? index]) => _group.addMember(memberId, index);

  @override
  bool removeMember(String memberId) {
    _toggles.remove(memberId);
    final hadSelected = _selectedIds.remove(memberId);
    final removed = _group.removeMember(memberId);
    if (removed && !_allowSwitchOff && _selectedIds.isEmpty && _group.count > 0) {
      final fallback = _group.memberIds.first;
      _selectedIds.add(fallback);
      _applyToggleChecked(fallback, true);
      _syncActiveMember();
      _emitChange(true);
    } else if (hadSelected) {
      _syncActiveMember();
      _emitChange(true);
    }
    return removed;
  }

  @override
  bool moveMember(String memberId, int toIndex) => _group.moveMember(memberId, toIndex);

  @override
  void reorderMembers(List<String> memberIds) {
    final keep = memberIds.toSet();
    _toggles.removeWhere((id, _) => !keep.contains(id));
    _selectedIds.removeWhere((id) => !keep.contains(id));
    _group.reorderMembers(memberIds);
    _syncActiveMember();
  }

  @override
  bool hasMember(String memberId) => _group.hasMember(memberId);

  @override
  void clearMembers() {
    _toggles.clear();
    _selectedIds.clear();
    final prevVersion = _group.version;
    _group.clearMembers();
    if (_group.version == prevVersion) {
      _emitChange(true);
    }
  }

  @override
  bool setActiveMember(String? memberId) =>
      memberId == null ? clearSelection() : selectToggle(memberId);

  @override
  void setVisible(bool visible) => _group.setVisible(visible);
  @override
  void setEnabled(bool enabled) => _group.setEnabled(enabled);
  @override
  void setOpacity(double opacity) => _group.setOpacity(opacity);

  @override
  void Function() registerToggle(String memberId, IToggleable toggle) {
    if (memberId.isEmpty) return () {};
    if (!_group.hasMember(memberId)) {
      _syncing = true;
      try {
        _group.addMember(memberId);
      } finally {
        _syncing = false;
      }
    }
    _toggles[memberId] = toggle;
    if (toggle.checked) {
      selectToggle(memberId);
    } else if (!_allowSwitchOff && _selectedIds.isEmpty) {
      selectToggle(memberId);
    } else {
      toggle.setChecked(isSelected(memberId));
      _emitChange(true);
    }
    return () {
      if (_toggles[memberId] == toggle) {
        unregisterToggle(memberId);
      }
    };
  }

  @override
  bool unregisterToggle(String memberId) {
    if (_toggles.remove(memberId) == null) return false;
    _emitChange(true);
    return true;
  }

  @override
  bool isSelected(String memberId) => _selectedIds.contains(memberId);

  @override
  bool selectToggle(String memberId) {
    if (memberId.isEmpty) return false;
    if (_group.count > 0 && !_group.hasMember(memberId)) return false;
    if (isSelected(memberId)) {
      _applyToggleChecked(memberId, true);
      return true;
    }
    if (!_allowMultiple) {
      final prev = List<String>.of(_selectedIds);
      _selectedIds
        ..clear()
        ..add(memberId);
      for (final oldId in prev) {
        _applyToggleChecked(oldId, false);
      }
    } else {
      final max = _effectiveMax();
      if (max != null && _selectedIds.length >= max) {
        _applyToggleChecked(memberId, false);
        return false;
      }
      _selectedIds.add(memberId);
    }
    _applyToggleChecked(memberId, true);
    _syncActiveMember();
    _emitChange(true);
    return true;
  }

  @override
  bool deselectToggle(String memberId) {
    if (!_selectedIds.contains(memberId)) {
      _applyToggleChecked(memberId, false);
      return false;
    }
    final min = _effectiveMin();
    if (_selectedIds.length <= min || (!_allowSwitchOff && _selectedIds.length <= 1)) {
      _applyToggleChecked(memberId, true);
      return false;
    }
    _selectedIds.remove(memberId);
    _applyToggleChecked(memberId, false);
    _syncActiveMember();
    _emitChange(true);
    return true;
  }

  @override
  bool toggleMember(String memberId) =>
      isSelected(memberId) ? deselectToggle(memberId) : selectToggle(memberId);

  @override
  bool syncFromToggle(String memberId, bool checked) =>
      checked ? selectToggle(memberId) : deselectToggle(memberId);

  @override
  void selectAll() {
    if (!_allowMultiple) {
      if (_group.count > 0 && _selectedIds.isEmpty) {
        selectToggle(_group.memberIds.first);
      }
      return;
    }
    final max = _effectiveMax();
    var changed = false;
    for (final id in _group.memberIds) {
      if (isSelected(id)) continue;
      if (max != null && _selectedIds.length >= max) break;
      _selectedIds.add(id);
      _applyToggleChecked(id, true);
      changed = true;
    }
    if (changed) {
      _syncActiveMember();
      _emitChange(true);
    }
  }

  @override
  bool clearSelection([bool force = false]) {
    if (_selectedIds.isEmpty) return true;
    if (!force && (!_allowSwitchOff || _effectiveMin() > 0)) {
      return false;
    }
    final prev = List<String>.of(_selectedIds);
    _selectedIds.clear();
    for (final id in prev) {
      _applyToggleChecked(id, false);
    }
    _syncActiveMember();
    _emitChange(true);
    return true;
  }

  @override
  void setAllowSwitchOff(bool allow) {
    if (_allowSwitchOff == allow) return;
    _allowSwitchOff = allow;
    if (!allow && _selectedIds.isEmpty && _group.count > 0) {
      final first = _group.memberIds.first;
      _selectedIds.add(first);
      _applyToggleChecked(first, true);
      _syncActiveMember();
    }
    _emitChange(true);
  }

  @override
  void setAllowMultiple(bool allow) {
    if (_allowMultiple == allow) return;
    _allowMultiple = allow;
    if (!allow && _selectedIds.length > 1) {
      final dropped = _selectedIds.sublist(1);
      _selectedIds.removeRange(1, _selectedIds.length);
      for (final id in dropped) {
        _applyToggleChecked(id, false);
      }
      _syncActiveMember();
    }
    _emitChange(true);
  }

  @override
  void Function() subscribe(KernelGroupChangeListener listener) {
    _groupListeners.add(listener);
    return () => _groupListeners.remove(listener);
  }

  @override
  void Function() subscribeToggle(KernelToggleGroupChangeListener listener) {
    _toggleListeners.add(listener);
    return () => _toggleListeners.remove(listener);
  }

  @override
  KernelGroupStateSnapshot readGroupState() => KernelGroupStateSnapshot(
        groupId: groupId,
        semanticKind: semanticKind,
        label: label,
        memberIds: memberIds,
        activeMemberId: activeMemberId,
        exclusiveSelection: !_allowMultiple,
        visible: visible,
        enabled: enabled,
        opacity: opacity,
        version: version,
      );

  @override
  KernelToggleGroupStateSnapshot readToggleGroupState() =>
      KernelToggleGroupStateSnapshot(
        groupId: groupId,
        semanticKind: semanticKind,
        label: label,
        memberIds: memberIds,
        activeMemberId: activeMemberId,
        exclusiveSelection: !_allowMultiple,
        visible: visible,
        enabled: enabled,
        opacity: opacity,
        version: version,
        selectedIds: List<String>.unmodifiable(_selectedIds),
        allowSwitchOff: _allowSwitchOff,
        allowMultiple: _allowMultiple,
        minSelected: _minSelected,
        maxSelected: _maxSelected,
        registeredToggleIds: List<String>.unmodifiable(_toggles.keys),
      );
}

/// Factory creating an [IToggleGroup] without coupling callers to the concrete class.
IToggleGroup createKernelToggleGroup({
  required String groupId,
  KernelGroupSemanticKind? semanticKind,
  String? label,
  List<String> memberIds = const <String>[],
  String? activeMemberId,
  List<String>? selectedIds,
  bool? exclusiveSelection,
  bool visible = true,
  bool enabled = true,
  double opacity = 1.0,
  bool allowSwitchOff = false,
  bool allowMultiple = false,
  int minSelected = 0,
  int? maxSelected,
}) =>
    KernelToggleGroup(
      groupId: groupId,
      semanticKind: semanticKind,
      label: label,
      memberIds: memberIds,
      activeMemberId: activeMemberId,
      selectedIds: selectedIds,
      exclusiveSelection: exclusiveSelection,
      visible: visible,
      enabled: enabled,
      opacity: opacity,
      allowSwitchOff: allowSwitchOff,
      allowMultiple: allowMultiple,
      minSelected: minSelected,
      maxSelected: maxSelected,
    );
