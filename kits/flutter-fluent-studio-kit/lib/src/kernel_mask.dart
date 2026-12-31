import 'kernel_runtime_types.dart';

/// Canonical mask / border contour geometry kinds shared across TypeScript and Flutter.
enum KernelMaskShapeKind {
  sharp('sharp'),
  round('round'),
  pill('pill'),
  circle('circle'),
  squircle('squircle'),
  bevel('bevel'),
  asymmetricChamfer('asymmetric_chamfer'),
  skewed('skewed'),
  scoop('scoop'),
  notch('notch'),
  steppedDeco('stepped_deco'),
  steppedPixel('stepped_pixel'),
  scallopStamp('scallop_stamp'),
  organicDeckle('organic_deckle'),
  customPath('custom_path');

  const KernelMaskShapeKind(this.wireValue);
  final String wireValue;
}

/// Border closure topology controlling stroke weight and visual focus.
enum KernelMaskBorderTopology {
  closed('closed'),
  brackets('brackets'),
  singleEdge('single_edge'),
  doubleHairline('double_hairline'),
  lost('lost');

  const KernelMaskBorderTopology(this.wireValue);
  final String wireValue;
}

/// Clipping policy applied to content masked against the contour path.
enum KernelMaskClipBehavior {
  none('none'),
  hardEdge('hardEdge'),
  antiAlias('antiAlias');

  const KernelMaskClipBehavior(this.wireValue);
  final String wireValue;
}

/// Serializable snapshot of an [IMask] contour descriptor.
class KernelMaskStateSnapshot {
  const KernelMaskStateSnapshot({
    required this.shape,
    required this.topology,
    required this.radius,
    required this.borderWidth,
    required this.skewRatio,
    required this.stepSize,
    required this.clipBehavior,
    required this.inverted,
    required this.enabled,
    this.customPathData,
  });

  final KernelMaskShapeKind shape;
  final KernelMaskBorderTopology topology;
  final double radius;
  final double borderWidth;
  final double skewRatio;
  final double stepSize;
  final KernelMaskClipBehavior clipBehavior;
  final bool inverted;
  final bool enabled;
  final String? customPathData;

  Map<String, Object?> toJson() => <String, Object?>{
        'shape': shape.wireValue,
        'topology': topology.wireValue,
        'radius': roundKernelMetric(radius),
        'borderWidth': roundKernelMetric(borderWidth),
        'skewRatio': skewRatio,
        'stepSize': roundKernelMetric(stepSize),
        'clipBehavior': clipBehavior.wireValue,
        'inverted': inverted,
        'enabled': enabled,
        'customPathData': ?customPathData,
      };
}

/// Immutable, shareable contour mask and border-topology descriptor.
abstract interface class IMask {
  KernelMaskShapeKind get shape;
  KernelMaskBorderTopology get topology;
  double get radius;
  double get borderWidth;
  double get skewRatio;
  double get stepSize;
  KernelMaskClipBehavior get clipBehavior;
  bool get inverted;
  bool get enabled;
  String? get customPathData;

  IMask copyWith({
    KernelMaskShapeKind? shape,
    KernelMaskBorderTopology? topology,
    double? radius,
    double? borderWidth,
    double? skewRatio,
    double? stepSize,
    KernelMaskClipBehavior? clipBehavior,
    bool? inverted,
    bool? enabled,
    String? customPathData,
  });

  KernelMaskStateSnapshot readMaskState();
}

/// Default `const`-constructible immutable [IMask] value object.
class KernelMask implements IMask {
  const KernelMask({
    this.shape = KernelMaskShapeKind.round,
    this.topology = KernelMaskBorderTopology.closed,
    double radius = 8.0,
    double borderWidth = 0.0,
    double skewRatio = 0.08,
    double stepSize = 4.0,
    this.clipBehavior = KernelMaskClipBehavior.antiAlias,
    this.inverted = false,
    this.enabled = true,
    this.customPathData,
  })  : radius = (radius >= 0.0 && radius < double.infinity)
            ? radius
            : (radius > double.negativeInfinity && radius < 0.0 ? 0.0 : 8.0),
        borderWidth = (borderWidth > 0.0 && borderWidth < double.infinity)
            ? borderWidth
            : 0.0,
        skewRatio = (skewRatio >= 0.0 && skewRatio <= 0.45)
            ? skewRatio
            : (skewRatio > 0.45 && skewRatio < double.infinity
                ? 0.45
                : (skewRatio < 0.0 && skewRatio > double.negativeInfinity ? 0.0 : 0.08)),
        stepSize = (stepSize >= 1.0 && stepSize < double.infinity)
            ? stepSize
            : (stepSize > double.negativeInfinity && stepSize < 1.0 ? 1.0 : 4.0);

  @override
  final KernelMaskShapeKind shape;
  @override
  final KernelMaskBorderTopology topology;
  @override
  final double radius;
  @override
  final double borderWidth;
  @override
  final double skewRatio;
  @override
  final double stepSize;
  @override
  final KernelMaskClipBehavior clipBehavior;
  @override
  final bool inverted;
  @override
  final bool enabled;
  @override
  final String? customPathData;

  @override
  KernelMask copyWith({
    KernelMaskShapeKind? shape,
    KernelMaskBorderTopology? topology,
    double? radius,
    double? borderWidth,
    double? skewRatio,
    double? stepSize,
    KernelMaskClipBehavior? clipBehavior,
    bool? inverted,
    bool? enabled,
    String? customPathData,
  }) =>
      KernelMask(
        shape: shape ?? this.shape,
        topology: topology ?? this.topology,
        radius: radius ?? this.radius,
        borderWidth: borderWidth ?? this.borderWidth,
        skewRatio: skewRatio ?? this.skewRatio,
        stepSize: stepSize ?? this.stepSize,
        clipBehavior: clipBehavior ?? this.clipBehavior,
        inverted: inverted ?? this.inverted,
        enabled: enabled ?? this.enabled,
        customPathData: customPathData ?? this.customPathData,
      );

  @override
  KernelMaskStateSnapshot readMaskState() => KernelMaskStateSnapshot(
        shape: shape,
        topology: topology,
        radius: radius,
        borderWidth: borderWidth,
        skewRatio: skewRatio,
        stepSize: stepSize,
        clipBehavior: clipBehavior,
        inverted: inverted,
        enabled: enabled,
        customPathData: customPathData,
      );
}
