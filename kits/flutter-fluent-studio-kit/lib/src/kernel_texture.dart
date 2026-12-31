/// Backing origin of an [ITexture] resource.
enum KernelTextureSourceKind {
  asset('asset'),
  procedural('procedural'),
  svg('svg'),
  memory('memory');

  const KernelTextureSourceKind(this.wireValue);
  final String wireValue;
}

/// Coordinate wrap behavior applied when tiling an [ITexture].
enum KernelTextureWrapMode {
  repeat('repeat'),
  clamp('clamp'),
  mirror('mirror');

  const KernelTextureWrapMode(this.wireValue);
  final String wireValue;
}

/// Sampling filter quality applied when scaling an [ITexture].
enum KernelTextureFilterMode {
  nearest('nearest'),
  bilinear('bilinear'),
  trilinear('trilinear');

  const KernelTextureFilterMode(this.wireValue);
  final String wireValue;
}

/// Layer blend mode used when compositing a texture over a surface.
enum KernelTextureBlendMode {
  normal('normal'),
  multiply('multiply'),
  overlay('overlay'),
  screen('screen'),
  softLight('softLight');

  const KernelTextureBlendMode(this.wireValue);
  final String wireValue;
}

double _clampRange(double value, double min, double max, double fallback) =>
    value.isFinite ? value.clamp(min, max).toDouble() : fallback;

double _finiteOrZero(double value) => value.isFinite ? value : 0.0;

/// Serializable snapshot of an [ITexture] resource and its sampling parameters.
class KernelTextureSnapshot {
  const KernelTextureSnapshot({
    required this.textureId,
    required this.sourceKind,
    this.assetPath,
    required this.wrapMode,
    required this.filterMode,
    required this.strength,
    required this.tileScale,
    required this.offsetX,
    required this.offsetY,
    required this.useRelief,
    required this.blendMode,
    required this.opacity,
    required this.enabled,
  });

  final String textureId;
  final KernelTextureSourceKind sourceKind;
  final String? assetPath;
  final KernelTextureWrapMode wrapMode;
  final KernelTextureFilterMode filterMode;
  final double strength;
  final double tileScale;
  final double offsetX;
  final double offsetY;
  final bool useRelief;
  final KernelTextureBlendMode blendMode;
  final double opacity;
  final bool enabled;

  Map<String, Object?> toJson() => <String, Object?>{
        'textureId': textureId,
        'sourceKind': sourceKind.wireValue,
        'assetPath': ?assetPath,
        'wrapMode': wrapMode.wireValue,
        'filterMode': filterMode.wireValue,
        'strength': strength,
        'tileScale': tileScale,
        'offsetX': offsetX,
        'offsetY': offsetY,
        'useRelief': useRelief,
        'blendMode': blendMode.wireValue,
        'opacity': opacity,
        'enabled': enabled,
      };
}

/// Listener notified when texture sampling or visibility properties change.
typedef KernelTextureChangeListener = void Function(KernelTextureSnapshot snapshot);

/// Shareable reactive texture asset encapsulating source, sampling, transform, and blend settings.
abstract interface class ITexture {
  String get textureId;
  KernelTextureSourceKind get sourceKind;
  String? get assetPath;
  KernelTextureWrapMode get wrapMode;
  KernelTextureFilterMode get filterMode;
  double get strength;
  double get tileScale;
  double get offsetX;
  double get offsetY;
  bool get useRelief;
  KernelTextureBlendMode get blendMode;
  double get opacity;
  bool get enabled;

  void setStrength(double strength);
  void setTileScale(double tileScale);
  void setOffset(double x, double y);
  void setUseRelief(bool useRelief);
  void setBlendMode(KernelTextureBlendMode mode);
  void setOpacity(double opacity);
  void setEnabled(bool enabled);
  void Function() subscribe(KernelTextureChangeListener listener);
  KernelTextureSnapshot readTextureState();
}

/// Default orthogonal [ITexture] implementation with clamped sampling parameters.
class KernelTexture implements ITexture {
  KernelTexture({
    required this.textureId,
    this.sourceKind = KernelTextureSourceKind.asset,
    this.assetPath,
    this.wrapMode = KernelTextureWrapMode.repeat,
    this.filterMode = KernelTextureFilterMode.bilinear,
    double strength = 0.06,
    double tileScale = 1.0,
    double offsetX = 0.0,
    double offsetY = 0.0,
    bool useRelief = false,
    KernelTextureBlendMode blendMode = KernelTextureBlendMode.normal,
    double opacity = 1.0,
    bool enabled = true,
  })  : _strength = _clampRange(strength, 0.0, 1.0, 0.06),
        _tileScale = _clampRange(tileScale, 0.1, 16.0, 1.0),
        _offsetX = _finiteOrZero(offsetX),
        _offsetY = _finiteOrZero(offsetY),
        _useRelief = useRelief,
        _blendMode = blendMode,
        _opacity = _clampRange(opacity, 0.0, 1.0, 1.0),
        _enabled = enabled;

  @override
  final String textureId;
  @override
  final KernelTextureSourceKind sourceKind;
  @override
  final String? assetPath;
  @override
  final KernelTextureWrapMode wrapMode;
  @override
  final KernelTextureFilterMode filterMode;
  double _strength;
  double _tileScale;
  double _offsetX;
  double _offsetY;
  bool _useRelief;
  KernelTextureBlendMode _blendMode;
  double _opacity;
  bool _enabled;
  final Set<KernelTextureChangeListener> _listeners = <KernelTextureChangeListener>{};

  @override
  double get strength => _strength;
  @override
  double get tileScale => _tileScale;
  @override
  double get offsetX => _offsetX;
  @override
  double get offsetY => _offsetY;
  @override
  bool get useRelief => _useRelief;
  @override
  KernelTextureBlendMode get blendMode => _blendMode;
  @override
  double get opacity => _opacity;
  @override
  bool get enabled => _enabled;

  void _notifyListeners() {
    final snap = readTextureState();
    for (final listener in List<KernelTextureChangeListener>.of(_listeners)) {
      listener(snap);
    }
  }

  @override
  void setStrength(double strength) {
    _strength = _clampRange(strength, 0.0, 1.0, _strength);
    _notifyListeners();
  }

  @override
  void setTileScale(double tileScale) {
    _tileScale = _clampRange(tileScale, 0.1, 16.0, _tileScale);
    _notifyListeners();
  }

  @override
  void setOffset(double x, double y) {
    _offsetX = _finiteOrZero(x);
    _offsetY = _finiteOrZero(y);
    _notifyListeners();
  }

  @override
  void setUseRelief(bool useRelief) {
    _useRelief = useRelief;
    _notifyListeners();
  }

  @override
  void setBlendMode(KernelTextureBlendMode mode) {
    _blendMode = mode;
    _notifyListeners();
  }

  @override
  void setOpacity(double opacity) {
    _opacity = _clampRange(opacity, 0.0, 1.0, _opacity);
    _notifyListeners();
  }

  @override
  void setEnabled(bool enabled) {
    _enabled = enabled;
    _notifyListeners();
  }

  @override
  void Function() subscribe(KernelTextureChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelTextureSnapshot readTextureState() => KernelTextureSnapshot(
        textureId: textureId,
        sourceKind: sourceKind,
        assetPath: assetPath,
        wrapMode: wrapMode,
        filterMode: filterMode,
        strength: _strength,
        tileScale: _tileScale,
        offsetX: _offsetX,
        offsetY: _offsetY,
        useRelief: _useRelief,
        blendMode: _blendMode,
        opacity: _opacity,
        enabled: _enabled,
      );
}
