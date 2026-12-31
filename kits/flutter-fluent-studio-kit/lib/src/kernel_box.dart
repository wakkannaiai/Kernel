import 'kernel_runtime_types.dart';

/// Container layout modes supported by an [IBox].
enum KernelBoxLayoutKind {
  auto('auto'),
  stack('stack'),
  row('row'),
  wrap('wrap'),
  grid('grid'),
  bento('bento'),
  split('split'),
  supporting('supporting'),
  overlay('overlay'),
  hudStage('hud_stage');

  const KernelBoxLayoutKind(this.wireValue);
  final String wireValue;
}

/// Relative visual prominence of a box inside its parent container.
enum KernelBoxEmphasis {
  hero('hero'),
  primary('primary'),
  normal('normal'),
  quiet('quiet');

  const KernelBoxEmphasis(this.wireValue);
  final String wireValue;
}

/// Sizing negotiation strategy along a single box axis.
enum KernelBoxSizePolicy {
  hug('hug'),
  fill('fill'),
  fixed('fixed'),
  ratio('ratio');

  const KernelBoxSizePolicy(this.wireValue);
  final String wireValue;
}

/// Main-axis child distribution alignment for stack/row containers.
enum KernelBoxMainAxisAlignment {
  start('start'),
  center('center'),
  end('end'),
  spaceBetween('spaceBetween'),
  spaceAround('spaceAround'),
  spaceEvenly('spaceEvenly');

  const KernelBoxMainAxisAlignment(this.wireValue);
  final String wireValue;
}

/// Cross-axis child alignment for stack/row containers.
enum KernelBoxCrossAxisAlignment {
  start('start'),
  center('center'),
  end('end'),
  stretch('stretch');

  const KernelBoxCrossAxisAlignment(this.wireValue);
  final String wireValue;
}

/// Four-sided inset/outset spacing measurements in logical pixels.
class KernelBoxEdges {
  const KernelBoxEdges({
    double top = 0,
    double right = 0,
    double bottom = 0,
    double left = 0,
  })  : top = (top > 0 && top < double.infinity) ? top : 0,
        right = (right > 0 && right < double.infinity) ? right : 0,
        bottom = (bottom > 0 && bottom < double.infinity) ? bottom : 0,
        left = (left > 0 && left < double.infinity) ? left : 0;

  static const KernelBoxEdges zero = KernelBoxEdges();

  const KernelBoxEdges.all(double value)
      : top = (value > 0 && value < double.infinity) ? value : 0,
        right = (value > 0 && value < double.infinity) ? value : 0,
        bottom = (value > 0 && value < double.infinity) ? value : 0,
        left = (value > 0 && value < double.infinity) ? value : 0;

  const KernelBoxEdges.symmetric({double horizontal = 0, double vertical = 0})
      : top = (vertical > 0 && vertical < double.infinity) ? vertical : 0,
        right = (horizontal > 0 && horizontal < double.infinity) ? horizontal : 0,
        bottom = (vertical > 0 && vertical < double.infinity) ? vertical : 0,
        left = (horizontal > 0 && horizontal < double.infinity) ? horizontal : 0;

  const KernelBoxEdges.only({
    double top = 0,
    double right = 0,
    double bottom = 0,
    double left = 0,
  })  : top = (top > 0 && top < double.infinity) ? top : 0,
        right = (right > 0 && right < double.infinity) ? right : 0,
        bottom = (bottom > 0 && bottom < double.infinity) ? bottom : 0,
        left = (left > 0 && left < double.infinity) ? left : 0;

  final double top;
  final double right;
  final double bottom;
  final double left;

  bool get isZero => top == 0 && right == 0 && bottom == 0 && left == 0;

  Map<String, Object?> toJson() => <String, Object?>{
        'top': roundKernelMetric(top),
        'right': roundKernelMetric(right),
        'bottom': roundKernelMetric(bottom),
        'left': roundKernelMetric(left),
      };
}

/// Declarative box sizing rules and constraint bounds.
class KernelBoxSizing {
  const KernelBoxSizing({
    this.widthPolicy = KernelBoxSizePolicy.hug,
    this.heightPolicy = KernelBoxSizePolicy.hug,
    this.flex,
    this.aspectRatio,
    this.minWidth,
    this.maxWidth,
    this.minHeight,
    this.maxHeight,
    this.preferredWidth,
    this.preferredHeight,
  });

  final KernelBoxSizePolicy widthPolicy;
  final KernelBoxSizePolicy heightPolicy;
  final double? flex;
  final double? aspectRatio;
  final double? minWidth;
  final double? maxWidth;
  final double? minHeight;
  final double? maxHeight;
  final double? preferredWidth;
  final double? preferredHeight;

  Map<String, Object?> toJson() => <String, Object?>{
        'widthPolicy': widthPolicy.wireValue,
        'heightPolicy': heightPolicy.wireValue,
        'flex': ?flex,
        'aspectRatio': ?aspectRatio,
        'minWidth': ?minWidth,
        'maxWidth': ?maxWidth,
        'minHeight': ?minHeight,
        'maxHeight': ?maxHeight,
        'preferredWidth': ?preferredWidth,
        'preferredHeight': ?preferredHeight,
      };
}

/// Serializable snapshot of an [IBox] spatial descriptor.
class KernelBoxStateSnapshot {
  const KernelBoxStateSnapshot({
    required this.layout,
    required this.emphasis,
    this.slot,
    required this.columnSpan,
    required this.visible,
    required this.opacity,
    required this.gap,
    required this.padding,
    required this.margin,
    required this.mainAxisAlignment,
    required this.crossAxisAlignment,
    required this.sizing,
  });

  final KernelBoxLayoutKind layout;
  final KernelBoxEmphasis emphasis;
  final String? slot;
  final int columnSpan;
  final bool visible;
  final double opacity;
  final double gap;
  final KernelBoxEdges padding;
  final KernelBoxEdges margin;
  final KernelBoxMainAxisAlignment mainAxisAlignment;
  final KernelBoxCrossAxisAlignment crossAxisAlignment;
  final KernelBoxSizing sizing;

  Map<String, Object?> toJson() => <String, Object?>{
        'layout': layout.wireValue,
        'emphasis': emphasis.wireValue,
        'slot': ?slot,
        'columnSpan': columnSpan,
        'visible': visible,
        'opacity': opacity,
        'gap': roundKernelMetric(gap),
        'padding': padding.toJson(),
        'margin': margin.toJson(),
        'mainAxisAlignment': mainAxisAlignment.wireValue,
        'crossAxisAlignment': crossAxisAlignment.wireValue,
        'sizing': sizing.toJson(),
      };
}

/// Immutable, shareable pure spatial geometry and layout box descriptor.
///
/// Surface appearance lives on `IMaterial`; contour and border live on `IMask`;
/// live measured geometry lives on `KernelRuntimeController`.
abstract interface class IBox {
  KernelBoxLayoutKind get layout;
  KernelBoxEmphasis get emphasis;
  String? get slot;
  int get columnSpan;
  KernelBoxSizing get sizing;
  KernelBoxEdges get padding;
  KernelBoxEdges get margin;
  double get gap;
  KernelBoxMainAxisAlignment get mainAxisAlignment;
  KernelBoxCrossAxisAlignment get crossAxisAlignment;
  bool get visible;
  double get opacity;

  IBox copyWith({
    KernelBoxLayoutKind? layout,
    KernelBoxEmphasis? emphasis,
    String? slot,
    int? columnSpan,
    KernelBoxSizing? sizing,
    KernelBoxEdges? padding,
    KernelBoxEdges? margin,
    double? gap,
    KernelBoxMainAxisAlignment? mainAxisAlignment,
    KernelBoxCrossAxisAlignment? crossAxisAlignment,
    bool? visible,
    double? opacity,
  });

  KernelBoxStateSnapshot readBoxState();
}

/// Default `const`-constructible immutable [IBox] value object.
///
/// Surface appearance lives on `IMaterial`; contour and border live on `IMask`;
/// live measured geometry lives on `KernelRuntimeController`.
class KernelBox implements IBox {
  const KernelBox({
    this.layout = KernelBoxLayoutKind.auto,
    this.emphasis = KernelBoxEmphasis.normal,
    this.slot,
    int columnSpan = 1,
    this.sizing = const KernelBoxSizing(),
    this.padding = KernelBoxEdges.zero,
    this.margin = KernelBoxEdges.zero,
    double gap = 0,
    this.mainAxisAlignment = KernelBoxMainAxisAlignment.start,
    this.crossAxisAlignment = KernelBoxCrossAxisAlignment.start,
    this.visible = true,
    double opacity = 1.0,
  })  : columnSpan = columnSpan < 1 ? 1 : columnSpan,
        gap = (gap > 0 && gap < double.infinity) ? gap : 0,
        opacity = (opacity >= 0.0 && opacity <= 1.0)
            ? opacity
            : (opacity > 1.0 && opacity < double.infinity
                ? 1.0
                : (opacity < 0.0 && opacity > double.negativeInfinity ? 0.0 : 1.0));

  @override
  final KernelBoxLayoutKind layout;
  @override
  final KernelBoxEmphasis emphasis;
  @override
  final String? slot;
  @override
  final int columnSpan;
  @override
  final KernelBoxSizing sizing;
  @override
  final KernelBoxEdges padding;
  @override
  final KernelBoxEdges margin;
  @override
  final double gap;
  @override
  final KernelBoxMainAxisAlignment mainAxisAlignment;
  @override
  final KernelBoxCrossAxisAlignment crossAxisAlignment;
  @override
  final bool visible;
  @override
  final double opacity;

  @override
  KernelBox copyWith({
    KernelBoxLayoutKind? layout,
    KernelBoxEmphasis? emphasis,
    String? slot,
    int? columnSpan,
    KernelBoxSizing? sizing,
    KernelBoxEdges? padding,
    KernelBoxEdges? margin,
    double? gap,
    KernelBoxMainAxisAlignment? mainAxisAlignment,
    KernelBoxCrossAxisAlignment? crossAxisAlignment,
    bool? visible,
    double? opacity,
  }) =>
      KernelBox(
        layout: layout ?? this.layout,
        emphasis: emphasis ?? this.emphasis,
        slot: slot ?? this.slot,
        columnSpan: columnSpan ?? this.columnSpan,
        sizing: sizing ?? this.sizing,
        padding: padding ?? this.padding,
        margin: margin ?? this.margin,
        gap: gap ?? this.gap,
        mainAxisAlignment: mainAxisAlignment ?? this.mainAxisAlignment,
        crossAxisAlignment: crossAxisAlignment ?? this.crossAxisAlignment,
        visible: visible ?? this.visible,
        opacity: opacity ?? this.opacity,
      );

  @override
  KernelBoxStateSnapshot readBoxState() => KernelBoxStateSnapshot(
        layout: layout,
        emphasis: emphasis,
        slot: slot,
        columnSpan: columnSpan,
        visible: visible,
        opacity: opacity,
        gap: gap,
        padding: padding,
        margin: margin,
        mainAxisAlignment: mainAxisAlignment,
        crossAxisAlignment: crossAxisAlignment,
        sizing: sizing,
      );
}
