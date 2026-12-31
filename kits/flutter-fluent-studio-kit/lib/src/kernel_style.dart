import 'kernel_material.dart';
import 'kernel_state.dart';

/// Serializable snapshot of an [IStylable] binding and its resolved [IMaterial].
class KernelStyleStateSnapshot {
  const KernelStyleStateSnapshot({
    this.attachedStateMachineNodeId,
    this.activeState,
    required this.activeTags,
    required this.definedStates,
    required this.definedTags,
    required this.resolvedMaterial,
  });

  final String? attachedStateMachineNodeId;
  final String? activeState;
  final List<String> activeTags;
  final List<String> definedStates;
  final List<String> definedTags;
  final KernelMaterialSnapshot resolvedMaterial;

  Map<String, Object?> toJson() => <String, Object?>{
        'attachedStateMachineNodeId': ?attachedStateMachineNodeId,
        'activeState': ?activeState,
        'activeTags': activeTags,
        'definedStates': definedStates,
        'definedTags': definedTags,
        'resolvedMaterial': resolvedMaterial.toJson(),
      };
}

/// Listener notified when the resolved [IMaterial] changes due to state or material updates.
typedef KernelStyleChangeListener = void Function(
  IMaterial resolved,
  KernelStyleStateSnapshot snapshot,
);

/// Shareable reactive styling asset mapping [IStatable] states/tags to [IMaterial] instances.
abstract interface class IStylable {
  IStatable? get targetStateMachine;
  IMaterial get baseMaterial;
  Map<String, IMaterial> get stateMaterials;
  Map<String, IMaterial> get tagMaterials;

  void bindStateMachine(IStatable? machine);
  void setBaseMaterial(IMaterial material);
  void setStateMaterial(String stateId, IMaterial material);
  bool removeStateMaterial(String stateId);
  void setTagMaterial(String tag, IMaterial material);
  bool removeTagMaterial(String tag);
  IMaterial resolveMaterial([IStatable? machine]);
  IMaterial resolveMaterialForState(
    String stateId, [
    List<String> tags = const <String>[],
  ]);
  void Function() subscribe(KernelStyleChangeListener listener);
  KernelStyleStateSnapshot readStyleState([IStatable? machine]);
}

/// Default orthogonal [IStylable] implementation composing [IMaterial] instances per [IStatable] state.
class KernelStyle implements IStylable {
  KernelStyle({
    IStatable? targetStateMachine,
    required IMaterial baseMaterial,
    Map<String, IMaterial> stateMaterials = const <String, IMaterial>{},
    Map<String, IMaterial> tagMaterials = const <String, IMaterial>{},
  })  : _baseMaterial = baseMaterial,
        _stateMaterials = Map<String, IMaterial>.from(stateMaterials),
        _tagMaterials = Map<String, IMaterial>.from(tagMaterials) {
    _syncMaterialSubscriptions();
    if (targetStateMachine != null) {
      bindStateMachine(targetStateMachine);
    }
  }

  IStatable? _targetStateMachine;
  void Function()? _unsubMachine;
  IMaterial _baseMaterial;
  final Map<String, IMaterial> _stateMaterials;
  final Map<String, IMaterial> _tagMaterials;
  final Map<IMaterial, void Function()> _materialUnsubs = <IMaterial, void Function()>{};
  final Set<KernelStyleChangeListener> _listeners = <KernelStyleChangeListener>{};

  @override
  IStatable? get targetStateMachine => _targetStateMachine;
  @override
  IMaterial get baseMaterial => _baseMaterial;
  @override
  Map<String, IMaterial> get stateMaterials => Map<String, IMaterial>.unmodifiable(_stateMaterials);
  @override
  Map<String, IMaterial> get tagMaterials => Map<String, IMaterial>.unmodifiable(_tagMaterials);

  Set<IMaterial> _collectReferencedMaterials() => <IMaterial>{
        _baseMaterial,
        ..._tagMaterials.values,
        ..._stateMaterials.values,
      };

  void _syncMaterialSubscriptions() {
    final active = _collectReferencedMaterials();
    final toRemove = _materialUnsubs.keys.where((m) => !active.contains(m)).toList(growable: false);
    for (final mat in toRemove) {
      _materialUnsubs.remove(mat)?.call();
    }
    for (final mat in active) {
      if (!_materialUnsubs.containsKey(mat)) {
        _materialUnsubs[mat] = mat.subscribe((_) => _notifyListeners());
      }
    }
  }

  void _notifyListeners() {
    final resolved = resolveMaterial();
    final snapshot = _buildSnapshot(resolved, _targetStateMachine);
    for (final listener in List<KernelStyleChangeListener>.of(_listeners)) {
      listener(resolved, snapshot);
    }
  }

  @override
  void bindStateMachine(IStatable? machine) {
    if (_targetStateMachine == machine) return;
    _unsubMachine?.call();
    _unsubMachine = null;
    _targetStateMachine = machine;
    if (machine != null) {
      _unsubMachine = machine.subscribe((_, _) => _notifyListeners());
    }
    _notifyListeners();
  }

  @override
  void setBaseMaterial(IMaterial material) {
    _baseMaterial = material;
    _syncMaterialSubscriptions();
    _notifyListeners();
  }

  @override
  void setStateMaterial(String stateId, IMaterial material) {
    _stateMaterials[stateId] = material;
    _syncMaterialSubscriptions();
    _notifyListeners();
  }

  @override
  bool removeStateMaterial(String stateId) {
    if (_stateMaterials.remove(stateId) == null) return false;
    _syncMaterialSubscriptions();
    _notifyListeners();
    return true;
  }

  @override
  void setTagMaterial(String tag, IMaterial material) {
    _tagMaterials[tag] = material;
    _syncMaterialSubscriptions();
    _notifyListeners();
  }

  @override
  bool removeTagMaterial(String tag) {
    if (_tagMaterials.remove(tag) == null) return false;
    _syncMaterialSubscriptions();
    _notifyListeners();
    return true;
  }

  @override
  IMaterial resolveMaterialForState(
    String stateId, [
    List<String> tags = const <String>[],
  ]) {
    var resolved = _baseMaterial;
    for (final tag in tags) {
      final tagMat = _tagMaterials[tag];
      if (tagMat != null) resolved = resolved.merge(tagMat);
    }
    final stateMat = _stateMaterials[stateId];
    if (stateMat != null) resolved = resolved.merge(stateMat);
    return resolved;
  }

  @override
  IMaterial resolveMaterial([IStatable? machine]) {
    final effective = machine ?? _targetStateMachine;
    if (effective == null) return _baseMaterial;
    final spec = effective.getStateSpec(effective.currentState);
    return resolveMaterialForState(
      effective.currentState,
      spec?.tags ?? const <String>[],
    );
  }

  @override
  void Function() subscribe(KernelStyleChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  KernelStyleStateSnapshot _buildSnapshot(IMaterial resolved, IStatable? machine) {
    final activeState = machine?.currentState;
    final activeTags = activeState != null
        ? List<String>.unmodifiable(machine!.getStateSpec(activeState)?.tags ?? const <String>[])
        : const <String>[];
    return KernelStyleStateSnapshot(
      attachedStateMachineNodeId: machine?.attachedNodeId,
      activeState: activeState,
      activeTags: activeTags,
      definedStates: _stateMaterials.keys.toList(growable: false),
      definedTags: _tagMaterials.keys.toList(growable: false),
      resolvedMaterial: resolved.readMaterialState(),
    );
  }

  @override
  KernelStyleStateSnapshot readStyleState([IStatable? machine]) {
    final effective = machine ?? _targetStateMachine;
    return _buildSnapshot(resolveMaterial(effective), effective);
  }
}
