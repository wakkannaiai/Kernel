/// Six functional families organizing the UI shader library.
enum KernelShaderFamily {
  procedural('procedural'),
  physical('physical'),
  optics('optics'),
  sdf('sdf'),
  vfx('vfx'),
  lighting2d('lighting2d');

  const KernelShaderFamily(this.wireValue);
  final String wireValue;
}

/// Rendering pipeline used by a shader component.
enum KernelShaderPipelineKind {
  procedural('procedural'),
  sampler2d('sampler2d');

  const KernelShaderPipelineKind(this.wireValue);
  final String wireValue;
}

/// Serializable snapshot of an [IShader] instance and its live uniform values.
class KernelShaderSnapshot {
  const KernelShaderSnapshot({
    required this.shaderId,
    this.family,
    required this.pipeline,
    this.shaderMode,
    required this.animated,
    required this.enabled,
    required this.uniforms,
  });

  final String shaderId;
  final KernelShaderFamily? family;
  final KernelShaderPipelineKind pipeline;
  final int? shaderMode;
  final bool animated;
  final bool enabled;
  final Map<String, Object?> uniforms;

  Map<String, Object?> toJson() => <String, Object?>{
        'shaderId': shaderId,
        if (family != null) 'family': family!.wireValue,
        'pipeline': pipeline.wireValue,
        'shaderMode': ?shaderMode,
        'animated': animated,
        'enabled': enabled,
        'uniforms': uniforms,
      };
}

/// Listener notified when shader flags or uniforms change.
typedef KernelShaderChangeListener = void Function(KernelShaderSnapshot snapshot);

/// Shareable reactive shader program asset with typed uniforms.
abstract interface class IShader {
  String get shaderId;
  KernelShaderFamily? get family;
  KernelShaderPipelineKind get pipeline;
  int? get shaderMode;
  bool get animated;
  bool get enabled;
  Map<String, Object?> get uniforms;

  void setEnabled(bool enabled);
  void setAnimated(bool animated);
  void setShaderMode(int? mode);
  Object? getUniform(String name);
  void setUniform(String name, Object? value);
  void setUniforms(Map<String, Object?> patch);
  bool removeUniform(String name);
  IShader merge(IShader override);
  void Function() subscribe(KernelShaderChangeListener listener);
  KernelShaderSnapshot readShaderState();
}

/// Default orthogonal [IShader] implementation with reactive uniform mutations.
class KernelShader implements IShader {
  KernelShader({
    required this.shaderId,
    this.family,
    this.pipeline = KernelShaderPipelineKind.procedural,
    int? shaderMode,
    bool animated = false,
    bool enabled = true,
    Map<String, Object?> uniforms = const <String, Object?>{},
  })  : _shaderMode = shaderMode,
        _animated = animated,
        _enabled = enabled,
        _uniforms = Map<String, Object?>.from(uniforms);

  @override
  final String shaderId;
  @override
  final KernelShaderFamily? family;
  @override
  final KernelShaderPipelineKind pipeline;
  int? _shaderMode;
  bool _animated;
  bool _enabled;
  final Map<String, Object?> _uniforms;
  final Set<KernelShaderChangeListener> _listeners = <KernelShaderChangeListener>{};

  @override
  int? get shaderMode => _shaderMode;
  @override
  bool get animated => _animated;
  @override
  bool get enabled => _enabled;
  @override
  Map<String, Object?> get uniforms => Map<String, Object?>.unmodifiable(_uniforms);

  void _notifyListeners() {
    final snap = readShaderState();
    for (final listener in List<KernelShaderChangeListener>.of(_listeners)) {
      listener(snap);
    }
  }

  @override
  void setEnabled(bool enabled) {
    _enabled = enabled;
    _notifyListeners();
  }

  @override
  void setAnimated(bool animated) {
    _animated = animated;
    _notifyListeners();
  }

  @override
  void setShaderMode(int? mode) {
    _shaderMode = mode;
    _notifyListeners();
  }

  @override
  Object? getUniform(String name) => _uniforms[name];

  @override
  void setUniform(String name, Object? value) {
    _uniforms[name] = value;
    _notifyListeners();
  }

  @override
  void setUniforms(Map<String, Object?> patch) {
    _uniforms.addAll(patch);
    _notifyListeners();
  }

  @override
  bool removeUniform(String name) {
    if (!_uniforms.containsKey(name)) return false;
    _uniforms.remove(name);
    _notifyListeners();
    return true;
  }

  @override
  IShader merge(IShader override) {
    if (override.shaderId != shaderId) {
      return KernelShader(
        shaderId: override.shaderId,
        family: override.family,
        pipeline: override.pipeline,
        shaderMode: override.shaderMode,
        animated: override.animated,
        enabled: override.enabled,
        uniforms: override.uniforms,
      );
    }
    return KernelShader(
      shaderId: shaderId,
      family: override.family ?? family,
      pipeline: override.pipeline,
      shaderMode: override.shaderMode ?? _shaderMode,
      animated: override.animated,
      enabled: override.enabled,
      uniforms: <String, Object?>{..._uniforms, ...override.uniforms},
    );
  }

  @override
  void Function() subscribe(KernelShaderChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelShaderSnapshot readShaderState() => KernelShaderSnapshot(
        shaderId: shaderId,
        family: family,
        pipeline: pipeline,
        shaderMode: _shaderMode,
        animated: _animated,
        enabled: _enabled,
        uniforms: uniforms,
      );
}
