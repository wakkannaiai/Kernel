/// Interaction mode controlling whether gestures hit app widgets or pick nodes.
enum KernelRuntimeMode {
  operate,
  comment;

  String get wireValue => this == KernelRuntimeMode.comment ? 'comment' : 'operate';

  static KernelRuntimeMode fromWire(Object? raw) =>
      raw == 'comment' ? KernelRuntimeMode.comment : KernelRuntimeMode.operate;
}

/// Cross-platform semantic role inspired by ARIA / AccessibilityNodeInfo / AXUIElement.
enum KernelNodeRole {
  region,
  group,
  button,
  input,
  toggle,
  list,
  item,
  text,
  badge,
  alert,
  dialog,
  media;

  String get wireValue => name;
}

/// Declarative headless actions executable on a mounted node without coordinates.
enum KernelNodeActionKind {
  tap,
  input,
  toggle,
  select,
  scrollIntoView;

  String get wireValue => name;

  static KernelNodeActionKind? fromWire(Object? raw) {
    for (final value in KernelNodeActionKind.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// Deterministic pre-computed layout/visibility anomaly codes.
enum KernelLayoutAnomalyCode {
  overflowX('OVERFLOW_X'),
  overflowY('OVERFLOW_Y'),
  clipped('CLIPPED'),
  occluded('OCCLUDED'),
  zeroSize('ZERO_SIZE'),
  tinyHitTarget('TINY_HIT_TARGET'),
  unboundedConstraint('UNBOUNDED_CONSTRAINT');

  const KernelLayoutAnomalyCode(this.wireValue);
  final String wireValue;
}

/// Single pre-computed diagnostic warning or error attached to an inspected node.
class KernelLayoutAnomaly {
  const KernelLayoutAnomaly({
    required this.code,
    required this.severity,
    required this.message,
    this.overflowPx,
    this.occludedBy,
  });

  final KernelLayoutAnomalyCode code;
  final String severity;
  final String message;
  final double? overflowPx;
  final String? occludedBy;

  Map<String, Object?> toJson() => <String, Object?>{
        'code': code.wireValue,
        'severity': severity,
        'message': message,
        if (overflowPx != null) 'overflowPx': roundKernelMetric(overflowPx!),
        if (occludedBy != null) 'occludedBy': occludedBy,
      };
}

/// Compact ancestor reference used in breadcrumb parent paths.
class KernelNodeAncestorRef {
  const KernelNodeAncestorRef({
    required this.instanceId,
    required this.nodeId,
    required this.component,
    this.label,
    this.prompt,
  });

  final String instanceId;
  final String nodeId;
  final String component;
  final String? label;
  final String? prompt;

  Map<String, Object?> toJson() => <String, Object?>{
        'instanceId': instanceId,
        'nodeId': nodeId,
        'component': component,
        if (label != null) 'label': label,
        if (prompt != null && prompt!.isNotEmpty) 'prompt': prompt,
      };
}

/// Tier-0 thin event emitted when a user selects a widget in comment mode.
class KernelNodeSelectedEvent {
  const KernelNodeSelectedEvent({
    required this.sessionId,
    required this.instanceId,
    required this.nodeId,
    required this.component,
    this.label,
    this.prompt,
    this.sourceRef,
    required this.parentPath,
  });

  final String sessionId;
  final String instanceId;
  final String nodeId;
  final String component;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final List<KernelNodeAncestorRef> parentPath;

  Map<String, Object?> toJson() => <String, Object?>{
        'sessionId': sessionId,
        'instanceId': instanceId,
        'nodeId': nodeId,
        'component': component,
        if (label != null) 'label': label,
        if (prompt != null && prompt!.isNotEmpty) 'prompt': prompt,
        if (sourceRef != null && sourceRef!.isNotEmpty) 'sourceRef': sourceRef,
        'parentPath': parentPath.map((a) => a.toJson()).toList(growable: false),
      };
}

/// Live semantic state snapshot supplied by an optional `KernelNode.stateReader`.
class KernelNodeStateSnapshot {
  const KernelNodeStateSnapshot({
    this.visible,
    this.enabled,
    this.focused,
    this.checked,
    this.selected,
    this.expanded,
    this.busy,
    this.value,
    this.textPreview,
    this.overflowXPx,
    this.overflowYPx,
    this.clipped,
    this.scrollX,
    this.scrollY,
    this.maxScrollX,
    this.maxScrollY,
    this.forensicStyles,
  });

  final bool? visible;
  final bool? enabled;
  final bool? focused;
  final bool? checked;
  final bool? selected;
  final bool? expanded;
  final bool? busy;
  final String? value;
  final String? textPreview;
  final double? overflowXPx;
  final double? overflowYPx;
  final bool? clipped;
  final double? scrollX;
  final double? scrollY;
  final double? maxScrollX;
  final double? maxScrollY;
  final Map<String, String>? forensicStyles;
}

/// Logical pixel rectangle relative to the shell/viewport origin.
class KernelRect {
  const KernelRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  Map<String, Object?> toJson() => <String, Object?>{
        'x': roundKernelMetric(x),
        'y': roundKernelMetric(y),
        'width': roundKernelMetric(width),
        'height': roundKernelMetric(height),
      };
}

/// Serializable `BoxConstraints` snapshot (`null` max means unbounded / infinity).
class KernelBoxConstraints {
  const KernelBoxConstraints({
    required this.minWidth,
    this.maxWidth,
    required this.minHeight,
    this.maxHeight,
  });

  final double minWidth;
  final double? maxWidth;
  final double minHeight;
  final double? maxHeight;

  Map<String, Object?> toJson() => <String, Object?>{
        'minWidth': roundKernelMetric(minWidth),
        'maxWidth': maxWidth == null ? null : roundKernelMetric(maxWidth!),
        'minHeight': roundKernelMetric(minHeight),
        'maxHeight': maxHeight == null ? null : roundKernelMetric(maxHeight!),
      };
}

/// Scroll offset and extents reported only for scrollable containers.
class KernelScrollMetrics {
  const KernelScrollMetrics({
    required this.scrollX,
    required this.scrollY,
    required this.maxScrollX,
    required this.maxScrollY,
  });

  final double scrollX;
  final double scrollY;
  final double maxScrollX;
  final double maxScrollY;

  Map<String, Object?> toJson() => <String, Object?>{
        'scrollX': roundKernelMetric(scrollX),
        'scrollY': roundKernelMetric(scrollY),
        'maxScrollX': roundKernelMetric(maxScrollX),
        'maxScrollY': roundKernelMetric(maxScrollY),
      };
}

/// Session-level application context attached once at the root of snapshots/inspections.
class KernelAppContext {
  const KernelAppContext({
    required this.platform,
    this.route,
    this.sourceFile,
    this.stackDepth,
    this.title,
    required this.windowSizeClass,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.devicePixelRatio,
    required this.themePolarity,
    required this.timestamp,
  });

  final String platform;
  final String? route;
  final String? sourceFile;
  final int? stackDepth;
  final String? title;
  final String windowSizeClass;
  final double viewportWidth;
  final double viewportHeight;
  final double devicePixelRatio;
  final String themePolarity;
  final int timestamp;

  Map<String, Object?> toJson() => <String, Object?>{
        'platform': platform,
        if (route != null) 'route': route,
        if (sourceFile != null) 'sourceFile': sourceFile,
        if (stackDepth != null) 'stackDepth': stackDepth,
        if (title != null) 'title': title,
        'windowSizeClass': windowSizeClass,
        'viewport': <String, Object?>{
          'width': roundKernelMetric(viewportWidth),
          'height': roundKernelMetric(viewportHeight),
        },
        'devicePixelRatio': roundKernelMetric(devicePixelRatio),
        'themePolarity': themePolarity,
        'timestamp': timestamp,
      };
}

/// Tier-1 lazy depth-bounded semantic tree node.
class KernelTreeSnapshotNode {
  const KernelTreeSnapshotNode({
    required this.instanceId,
    required this.nodeId,
    required this.role,
    required this.component,
    this.label,
    this.prompt,
    this.value,
    this.actions,
    this.flags,
    this.childCount,
    this.children,
  });

  final String instanceId;
  final String nodeId;
  final KernelNodeRole role;
  final String component;
  final String? label;
  final String? prompt;
  final String? value;
  final List<KernelNodeActionKind>? actions;
  final List<String>? flags;
  final int? childCount;
  final List<KernelTreeSnapshotNode>? children;

  Map<String, Object?> toJson() => <String, Object?>{
        'instanceId': instanceId,
        'nodeId': nodeId,
        'role': role.wireValue,
        'component': component,
        if (label != null) 'label': label,
        if (prompt != null && prompt!.isNotEmpty) 'prompt': prompt,
        if (value != null) 'value': value,
        if (actions != null && actions!.isNotEmpty)
          'actions': actions!.map((a) => a.wireValue).toList(growable: false),
        if (flags != null && flags!.isNotEmpty) 'flags': flags,
        if (childCount != null) 'childCount': childCount,
        if (children != null)
          'children': children!.map((c) => c.toJson()).toList(growable: false),
      };
}

/// Canonical KUIP (KernelUI Protocol) version emitted by this runtime.
const String kKuipProtocolVersion = '1.0';

/// Tier-1 snapshot envelope returned by `Tree.snapshot`.
class KernelTreeSnapshot {
  const KernelTreeSnapshot({
    required this.sessionId,
    required this.mode,
    this.treeRevision = 1,
    this.selectedInstanceId,
    required this.context,
    required this.root,
  });

  final String sessionId;
  final KernelRuntimeMode mode;
  final int treeRevision;
  final String? selectedInstanceId;
  final KernelAppContext context;
  final KernelTreeSnapshotNode? root;

  Map<String, Object?> toJson() => <String, Object?>{
        'sessionId': sessionId,
        'mode': mode.wireValue,
        'treeRevision': treeRevision,
        if (selectedInstanceId != null) 'selectedInstanceId': selectedInstanceId,
        'context': context.toJson(),
        'root': root?.toJson(),
      };
}

/// Tier-2 atomic 6-facet inspection payload returned by `Tree.inspect`.
class KernelNodeInspection {
  const KernelNodeInspection({
    required this.identity,
    required this.semantics,
    required this.geometry,
    required this.anomalies,
    required this.visual,
    required this.context,
  });

  final Map<String, Object?> identity;
  final Map<String, Object?> semantics;
  final Map<String, Object?> geometry;
  final List<KernelLayoutAnomaly> anomalies;
  final Map<String, Object?> visual;
  final KernelAppContext context;

  Map<String, Object?> toJson() => <String, Object?>{
        'identity': identity,
        'semantics': semantics,
        'geometry': geometry,
        if (anomalies.isNotEmpty)
          'anomalies': anomalies.map((a) => a.toJson()).toList(growable: false),
        'visual': visual,
        'context': context.toJson(),
      };
}

/// Single-port configuration activating the local KUIP 1.0 HTTP/WebSocket runtime bridge.
class KernelBridgeConfig {
  const KernelBridgeConfig({
    required this.port,
    required this.token,
    this.host = '127.0.0.1',
    this.enabled = true,
    this.allowOperate = true,
    this.allowOverlay = true,
    this.sourceFile,
  });

  final String host;
  final int port;
  final String token;
  final bool enabled;
  final bool allowOperate;
  final bool allowOverlay;
  final String? sourceFile;
}

/// Rounds a logical pixel metric to at most 1 decimal place.
double roundKernelMetric(double value) {
  if (!value.isFinite) return 0;
  return (value * 10).roundToDouble() / 10;
}

/// Maps logical viewport width to the canonical Kernel window size class.
String classifyKernelWindowSizeClass(double widthPx) {
  if (widthPx < 600) return 'compact';
  if (widthPx < 840) return 'medium';
  if (widthPx < 1200) return 'expanded';
  return 'large';
}

/// Infers a canonical cross-platform semantic role from a Kernel component name.
KernelNodeRole inferKernelNodeRole(String? component) {
  final key = (component ?? '').toLowerCase();
  if (key.isEmpty) return KernelNodeRole.region;
  if (_containsAny(key, const <String>['toggle', 'checkbox', 'radio', 'switch'])) {
    return KernelNodeRole.toggle;
  }
  if (_containsAny(key, const <String>[
    'textbox',
    'textfield',
    'passwordbox',
    'passwordfield',
    'numberbox',
    'numberfield',
    'autosuggest',
    'input',
    'slider',
    'combobox',
    'select',
    'dropdown',
  ])) {
    return KernelNodeRole.input;
  }
  if (_containsAny(key, const <String>['button', 'cta', 'action', 'tab'])) {
    return KernelNodeRole.button;
  }
  if (_containsAny(key, const <String>['dialog', 'flyout', 'modal', 'menu'])) {
    return KernelNodeRole.dialog;
  }
  if (_containsAny(key, const <String>['infobar', 'alert', 'banner', 'toast'])) {
    return KernelNodeRole.alert;
  }
  if (_containsAny(key, const <String>['badge', 'chip', 'pill'])) {
    return KernelNodeRole.badge;
  }
  if (_containsAny(key, const <String>['tile', 'row', 'listitem'])) {
    return KernelNodeRole.item;
  }
  if (_containsAny(key, const <String>['list', 'grid', 'bento'])) {
    return KernelNodeRole.list;
  }
  if (_containsAny(key, const <String>['markdown', 'text', 'prose', 'heading', 'label'])) {
    return KernelNodeRole.text;
  }
  if (_containsAny(key, const <String>['image', 'svg', 'canvas', 'shader', 'stage', 'artwork'])) {
    return KernelNodeRole.media;
  }
  return KernelNodeRole.region;
}

/// Infers default declarative actions supported by a Kernel component.
List<KernelNodeActionKind> inferKernelSupportedActions(String? component) {
  final key = (component ?? '').toLowerCase();
  if (_containsAny(key, const <String>['toggle', 'checkbox', 'radio', 'switch'])) {
    return const <KernelNodeActionKind>[
      KernelNodeActionKind.toggle,
      KernelNodeActionKind.scrollIntoView,
    ];
  }
  if (_containsAny(key, const <String>['combobox', 'select', 'dropdown'])) {
    return const <KernelNodeActionKind>[
      KernelNodeActionKind.select,
      KernelNodeActionKind.scrollIntoView,
    ];
  }
  if (_containsAny(key, const <String>[
    'textbox',
    'textfield',
    'passwordbox',
    'passwordfield',
    'numberbox',
    'numberfield',
    'autosuggest',
    'input',
    'slider',
  ])) {
    return const <KernelNodeActionKind>[
      KernelNodeActionKind.input,
      KernelNodeActionKind.tap,
      KernelNodeActionKind.scrollIntoView,
    ];
  }
  if (_containsAny(key, const <String>['button', 'cta', 'action', 'tab', 'tile', 'row', 'listitem'])) {
    return const <KernelNodeActionKind>[
      KernelNodeActionKind.tap,
      KernelNodeActionKind.scrollIntoView,
    ];
  }
  return const <KernelNodeActionKind>[KernelNodeActionKind.scrollIntoView];
}

bool _containsAny(String haystack, List<String> needles) {
  for (final needle in needles) {
    if (haystack.contains(needle)) return true;
  }
  return false;
}
