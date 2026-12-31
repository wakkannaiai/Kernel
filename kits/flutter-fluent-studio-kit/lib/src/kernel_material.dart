import 'kernel_shader.dart';
import 'kernel_texture.dart';

/// Semantic surface material role decoupled from concrete palettes, shaders, and spatial boxes.
enum KernelMaterialSurfaceRole {
  transparent('transparent'),
  canvas('canvas'),
  surface('surface'),
  well('well'),
  card('card'),
  accent('accent'),
  danger('danger');

  const KernelMaterialSurfaceRole(this.wireValue);
  final String wireValue;
}

/// Semantic color tokens decoupled from concrete palettes and themes.
enum KernelMaterialColorToken {
  transparent('transparent'),
  canvas('canvas'),
  surface('surface'),
  wellSurface('wellSurface'),
  border('border'),
  ink('ink'),
  inkSecondary('inkSecondary'),
  muted('muted'),
  accent('accent'),
  positive('positive'),
  warning('warning'),
  danger('danger'),
  onAccent('onAccent');

  const KernelMaterialColorToken(this.wireValue);
  final String wireValue;
}

/// Named texture channels composable inside a single [IMaterial].
enum KernelMaterialTextureSlotKind {
  albedo('albedo'),
  surface('surface'),
  backdrop('backdrop'),
  normal('normal'),
  roughness('roughness'),
  mask('mask'),
  ornament('ornament'),
  custom('custom');

  const KernelMaterialTextureSlotKind(this.wireValue);
  final String wireValue;
}

/// Slot binding pairing a semantic channel name with an [ITexture].
class KernelMaterialTextureEntry {
  const KernelMaterialTextureEntry({
    required this.slot,
    required this.texture,
  });

  final KernelMaterialTextureSlotKind slot;
  final ITexture texture;
}

/// Serializable snapshot entry for one bound [ITexture] channel.
class KernelMaterialTextureSlotSnapshot {
  const KernelMaterialTextureSlotSnapshot({
    required this.slot,
    required this.texture,
  });

  final KernelMaterialTextureSlotKind slot;
  final KernelTextureSnapshot texture;

  Map<String, Object?> toJson() => <String, Object?>{
        'slot': slot.wireValue,
        'texture': texture.toJson(),
      };
}

double _clampRange(double value, double min, double max, double fallback) =>
    value.isFinite ? value.clamp(min, max).toDouble() : fallback;

double _clampMin0(double value) => value.isFinite && value > 0 ? value : 0.0;

/// Physical/semantic appearance properties independent of shader implementation.
class KernelMaterialProperties {
  KernelMaterialProperties({
    this.surfaceRole,
    this.artStyle,
    this.colorStyle,
    this.svgFinish,
    this.backgroundColorToken,
    this.foregroundColorToken,
    this.borderColorToken,
    double? opacity,
    double? elevation,
    double? scale,
    double? borderWidth,
    double? roughness,
    double? metallic,
    double? blurSigma,
    double? glowIntensity,
    int? transitionDurationMs,
    this.ignoreDefaultMaterial,
  })  : opacity = opacity == null ? null : _clampRange(opacity, 0.0, 1.0, 1.0),
        elevation = elevation == null ? null : _clampMin0(elevation),
        scale = scale == null ? null : _clampRange(scale, 0.1, 4.0, 1.0),
        borderWidth = borderWidth == null ? null : _clampMin0(borderWidth),
        roughness = roughness == null ? null : _clampRange(roughness, 0.0, 1.0, 0.5),
        metallic = metallic == null ? null : _clampRange(metallic, 0.0, 1.0, 0.0),
        blurSigma = blurSigma == null ? null : _clampMin0(blurSigma),
        glowIntensity =
            glowIntensity == null ? null : _clampRange(glowIntensity, 0.0, 1.0, 0.0),
        transitionDurationMs =
            transitionDurationMs == null ? null : (transitionDurationMs < 0 ? 0 : transitionDurationMs);

  final KernelMaterialSurfaceRole? surfaceRole;
  final String? artStyle;
  final String? colorStyle;
  final String? svgFinish;
  final KernelMaterialColorToken? backgroundColorToken;
  final KernelMaterialColorToken? foregroundColorToken;
  final KernelMaterialColorToken? borderColorToken;
  final double? opacity;
  final double? elevation;
  final double? scale;
  final double? borderWidth;
  final double? roughness;
  final double? metallic;
  final double? blurSigma;
  final double? glowIntensity;
  final int? transitionDurationMs;
  final bool? ignoreDefaultMaterial;

  KernelMaterialProperties merge(KernelMaterialProperties other) => KernelMaterialProperties(
        surfaceRole: other.surfaceRole ?? surfaceRole,
        artStyle: other.artStyle ?? artStyle,
        colorStyle: other.colorStyle ?? colorStyle,
        svgFinish: other.svgFinish ?? svgFinish,
        backgroundColorToken: other.backgroundColorToken ?? backgroundColorToken,
        foregroundColorToken: other.foregroundColorToken ?? foregroundColorToken,
        borderColorToken: other.borderColorToken ?? borderColorToken,
        opacity: other.opacity ?? opacity,
        elevation: other.elevation ?? elevation,
        scale: other.scale ?? scale,
        borderWidth: other.borderWidth ?? borderWidth,
        roughness: other.roughness ?? roughness,
        metallic: other.metallic ?? metallic,
        blurSigma: other.blurSigma ?? blurSigma,
        glowIntensity: other.glowIntensity ?? glowIntensity,
        transitionDurationMs: other.transitionDurationMs ?? transitionDurationMs,
        ignoreDefaultMaterial: other.ignoreDefaultMaterial ?? ignoreDefaultMaterial,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        if (surfaceRole != null) 'surfaceRole': surfaceRole!.wireValue,
        'artStyle': ?artStyle,
        'colorStyle': ?colorStyle,
        'svgFinish': ?svgFinish,
        if (backgroundColorToken != null) 'backgroundColorToken': backgroundColorToken!.wireValue,
        if (foregroundColorToken != null) 'foregroundColorToken': foregroundColorToken!.wireValue,
        if (borderColorToken != null) 'borderColorToken': borderColorToken!.wireValue,
        'opacity': ?opacity,
        'elevation': ?elevation,
        'scale': ?scale,
        'borderWidth': ?borderWidth,
        'roughness': ?roughness,
        'metallic': ?metallic,
        'blurSigma': ?blurSigma,
        'glowIntensity': ?glowIntensity,
        'transitionDurationMs': ?transitionDurationMs,
        'ignoreDefaultMaterial': ?ignoreDefaultMaterial,
      };
}

/// Serializable snapshot of an [IMaterial] composition.
class KernelMaterialSnapshot {
  const KernelMaterialSnapshot({
    required this.id,
    this.label,
    this.shader,
    required this.textures,
    required this.properties,
    this.parameters,
  });

  final String id;
  final String? label;
  final KernelShaderSnapshot? shader;
  final List<KernelMaterialTextureSlotSnapshot> textures;
  final KernelMaterialProperties properties;
  final Map<String, Object?>? parameters;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'label': ?label,
        if (shader != null) 'shader': shader!.toJson(),
        'textures': textures.map((t) => t.toJson()).toList(growable: false),
        'properties': properties.toJson(),
        'parameters': ?parameters,
      };
}

/// Listener notified when a material or any bound [IShader]/[ITexture] changes.
typedef KernelMaterialChangeListener = void Function(KernelMaterialSnapshot snapshot);

/// Shareable reactive material asset composing [IShader], multi-slot [ITexture]s, properties, and parameters.
abstract interface class IMaterial {
  String get id;
  String? get label;
  IShader? get shader;
  List<KernelMaterialTextureEntry> get textures;
  KernelMaterialProperties get properties;
  Map<String, Object?> get parameters;

  ITexture? getTexture(KernelMaterialTextureSlotKind slot);
  void setTexture(KernelMaterialTextureSlotKind slot, ITexture texture);
  bool removeTexture(KernelMaterialTextureSlotKind slot);
  void setShader(IShader? shader);
  void setShaderUniform(String name, Object? value);
  bool removeShaderUniform(String name);
  void setProperties(KernelMaterialProperties patch);
  Object? getParameter(String name);
  void setParameter(String name, Object? value);
  bool removeParameter(String name);
  IMaterial merge(IMaterial override);
  void Function() subscribe(KernelMaterialChangeListener listener);
  KernelMaterialSnapshot readMaterialState();
}

/// Default orthogonal [IMaterial] implementation composing [IShader] and multi-slot [ITexture]s.
class KernelMaterial implements IMaterial {
  KernelMaterial({
    this.id = 'material',
    this.label,
    IShader? shader,
    Map<KernelMaterialTextureSlotKind, ITexture> textures =
        const <KernelMaterialTextureSlotKind, ITexture>{},
    KernelMaterialProperties? properties,
    Map<String, Object?> parameters = const <String, Object?>{},
  })  : _shader = shader,
        _textures = Map<KernelMaterialTextureSlotKind, ITexture>.from(textures),
        _properties = properties ?? KernelMaterialProperties(),
        _parameters = Map<String, Object?>.from(parameters) {
    _syncShaderSubscription();
    _syncTextureSubscriptions();
  }

  @override
  final String id;
  @override
  final String? label;
  IShader? _shader;
  void Function()? _shaderUnsub;
  final Map<KernelMaterialTextureSlotKind, ITexture> _textures;
  final Map<ITexture, void Function()> _textureUnsubs = <ITexture, void Function()>{};
  KernelMaterialProperties _properties;
  final Map<String, Object?> _parameters;
  final Set<KernelMaterialChangeListener> _listeners = <KernelMaterialChangeListener>{};

  @override
  IShader? get shader => _shader;
  @override
  List<KernelMaterialTextureEntry> get textures => _textures.entries
      .map((e) => KernelMaterialTextureEntry(slot: e.key, texture: e.value))
      .toList(growable: false);
  @override
  KernelMaterialProperties get properties => _properties;
  @override
  Map<String, Object?> get parameters => Map<String, Object?>.unmodifiable(_parameters);

  void _syncShaderSubscription() {
    _shaderUnsub?.call();
    _shaderUnsub = null;
    if (_shader != null) {
      _shaderUnsub = _shader!.subscribe((_) => _notifyListeners());
    }
  }

  void _syncTextureSubscriptions() {
    final active = Set<ITexture>.of(_textures.values);
    final toRemove = _textureUnsubs.keys.where((t) => !active.contains(t)).toList(growable: false);
    for (final tex in toRemove) {
      _textureUnsubs.remove(tex)?.call();
    }
    for (final tex in active) {
      if (!_textureUnsubs.containsKey(tex)) {
        _textureUnsubs[tex] = tex.subscribe((_) => _notifyListeners());
      }
    }
  }

  void _notifyListeners() {
    final snap = readMaterialState();
    for (final listener in List<KernelMaterialChangeListener>.of(_listeners)) {
      listener(snap);
    }
  }

  @override
  ITexture? getTexture(KernelMaterialTextureSlotKind slot) => _textures[slot];

  @override
  void setTexture(KernelMaterialTextureSlotKind slot, ITexture texture) {
    _textures[slot] = texture;
    _syncTextureSubscriptions();
    _notifyListeners();
  }

  @override
  bool removeTexture(KernelMaterialTextureSlotKind slot) {
    if (_textures.remove(slot) == null) return false;
    _syncTextureSubscriptions();
    _notifyListeners();
    return true;
  }

  @override
  void setShader(IShader? shader) {
    _shader = shader;
    _syncShaderSubscription();
    _notifyListeners();
  }

  @override
  void setShaderUniform(String name, Object? value) {
    _shader?.setUniform(name, value);
  }

  @override
  bool removeShaderUniform(String name) => _shader?.removeUniform(name) ?? false;

  @override
  void setProperties(KernelMaterialProperties patch) {
    _properties = _properties.merge(patch);
    _notifyListeners();
  }

  @override
  Object? getParameter(String name) => _parameters[name];

  @override
  void setParameter(String name, Object? value) {
    _parameters[name] = value;
    _notifyListeners();
  }

  @override
  bool removeParameter(String name) {
    if (!_parameters.containsKey(name)) return false;
    _parameters.remove(name);
    _notifyListeners();
    return true;
  }

  @override
  IMaterial merge(IMaterial override) {
    final baseShader = _shader;
    final nextShader = override.shader;
    final mergedShader = nextShader == null
        ? baseShader
        : (baseShader != null ? baseShader.merge(nextShader) : nextShader);

    final mergedTextures = <KernelMaterialTextureSlotKind, ITexture>{..._textures};
    for (final entry in override.textures) {
      mergedTextures[entry.slot] = entry.texture;
    }

    return KernelMaterial(
      id: '$id+${override.id}',
      label: override.label ?? label,
      shader: mergedShader,
      textures: mergedTextures,
      properties: _properties.merge(override.properties),
      parameters: <String, Object?>{..._parameters, ...override.parameters},
    );
  }

  @override
  void Function() subscribe(KernelMaterialChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelMaterialSnapshot readMaterialState() => KernelMaterialSnapshot(
        id: id,
        label: label,
        shader: _shader?.readShaderState(),
        textures: _textures.entries
            .map(
              (e) => KernelMaterialTextureSlotSnapshot(
                slot: e.key,
                texture: e.value.readTextureState(),
              ),
            )
            .toList(growable: false),
        properties: _properties,
        parameters: _parameters.isEmpty ? null : parameters,
      );
}
