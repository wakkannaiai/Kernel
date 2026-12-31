/// Pure-Dart offline Mermaid-to-SVG compiler and SVG sanitizer compatible with `flutter_svg`.
///
/// Emits self-contained SVG with explicit `<polygon>` arrowheads and hex colors only
/// (no `<marker>`, `<style>`, `<foreignObject>`, or `rgba()` CSS).
library;

import 'dart:math' as math;

/// Returns true when [content] represents an SVG document (allowing optional XML/comment prolog).
bool looksLikeStudioSvg(String content) {
  var s = content.trim();
  if (s.isEmpty) return false;
  while (true) {
    if (s.startsWith('<?')) {
      final end = s.indexOf('?>');
      if (end < 0) return false;
      s = s.substring(end + 2).trimLeft();
      continue;
    }
    if (s.startsWith('<!--')) {
      final end = s.indexOf('-->');
      if (end < 0) return false;
      s = s.substring(end + 3).trimLeft();
      continue;
    }
    if (RegExp(r'^<!doctype\b', caseSensitive: false).hasMatch(s)) {
      final end = s.indexOf('>');
      if (end < 0) return false;
      s = s.substring(end + 1).trimLeft();
      continue;
    }
    break;
  }
  if (!RegExp(r'^<svg(?=[\s>/])', caseSensitive: false).hasMatch(s)) return false;
  return RegExp(r'</svg\s*>', caseSensitive: false).hasMatch(s) ||
      RegExp(r'^<svg\b[^>]*/>', caseSensitive: false).hasMatch(s);
}

final RegExp _kSvgOpenTagRe = RegExp(r'<svg\b([^>]*)>', caseSensitive: false);
final RegExp _kViewBoxRe = RegExp(
  r'''\bviewBox\s*=\s*["']\s*([-\d.]+)[,\s]+([-\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)\s*["']''',
  caseSensitive: false,
);
final RegExp _kWidthAttrRe = RegExp(r'''\s+\bwidth\s*=\s*["']([^"']*)["']''', caseSensitive: false);
final RegExp _kHeightAttrRe = RegExp(r'''\s+\bheight\s*=\s*["']([^"']*)["']''', caseSensitive: false);
final RegExp _kPositiveDimRe = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*(?:px)?\s*$', caseSensitive: false);

/// Sanitizes raw SVG markup and ensures `xmlns`, resolved `currentColor`, and numeric size from `viewBox`.
String sanitizeStudioSvg(String raw, {String currentColorHex = '#1A1A1A'}) {
  var out = raw
      .replaceAll(RegExp(r'<script\b[\s\S]*?</script\s*>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<script\b[^>]*\/?>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<foreignObject\b[\s\S]*?</foreignObject\s*>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<foreignObject\b[^>]*\/?>', caseSensitive: false), '')
      .replaceAll(
        RegExp(
          r'<(iframe|object|embed|link)\b[^>]*>[\s\S]*?</\1\s*>',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'<(?:iframe|object|embed|link)\b[^>]*\/?>', caseSensitive: false), '')
      .replaceAll(RegExp(r'''\s+on[a-z]+\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]+)''', caseSensitive: false), '')
      .replaceAll(
        RegExp(r'''(?:href|xlink:href)\s*=\s*(?:"\s*javascript:[^"]*"|'\s*javascript:[^']*')''', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'javascript\s*:', caseSensitive: false), '')
      .replaceAll(RegExp(r'\bcurrentColor\b', caseSensitive: false), currentColorHex)
      .trim();

  out = out.replaceFirstMapped(_kSvgOpenTagRe, (m) {
    var attrs = m.group(1) ?? '';
    final selfClosing = attrs.trimRight().endsWith('/');
    if (selfClosing) {
      final trimmed = attrs.trimRight();
      attrs = trimmed.substring(0, trimmed.length - 1);
    }
    if (!RegExp(r'\bxmlns\s*=', caseSensitive: false).hasMatch(attrs)) {
      attrs = ' xmlns="http://www.w3.org/2000/svg"$attrs';
    }
    final vb = _kViewBoxRe.firstMatch(attrs);
    if (vb != null) {
      final vw = double.tryParse(vb.group(3) ?? '');
      final vh = double.tryParse(vb.group(4) ?? '');
      if (vw != null && vw > 0 && vh != null && vh > 0) {
        final wMatch = _kWidthAttrRe.firstMatch(attrs);
        final hMatch = _kHeightAttrRe.firstMatch(attrs);
        final hasGoodW = wMatch != null &&
            _kPositiveDimRe.hasMatch(wMatch.group(1) ?? '') &&
            (double.tryParse(_kPositiveDimRe.firstMatch(wMatch.group(1)!)!.group(1)!) ?? 0) > 0;
        final hasGoodH = hMatch != null &&
            _kPositiveDimRe.hasMatch(hMatch.group(1) ?? '') &&
            (double.tryParse(_kPositiveDimRe.firstMatch(hMatch.group(1)!)!.group(1)!) ?? 0) > 0;
        if (!hasGoodW) {
          attrs = attrs.replaceAll(_kWidthAttrRe, '');
          attrs = '$attrs width="${_fmtNum(vw)}"';
        }
        if (!hasGoodH) {
          attrs = attrs.replaceAll(_kHeightAttrRe, '');
          attrs = '$attrs height="${_fmtNum(vh)}"';
        }
      }
    }
    return selfClosing ? '<svg$attrs/>' : '<svg$attrs>';
  });

  return out;
}

class _DiagramPalette {
  const _DiagramPalette({
    required this.nodeFill,
    required this.diamondFill,
    required this.dbCapFill,
    required this.stroke,
    required this.diamondStroke,
    required this.dbStroke,
    required this.edgeStroke,
    required this.text,
    required this.mutedText,
    required this.pillFill,
    required this.pillStroke,
    required this.noteFill,
    required this.noteStroke,
    required this.noteText,
    required this.startFill,
    required this.lifeline,
  });

  final String nodeFill;
  final String diamondFill;
  final String dbCapFill;
  final String stroke;
  final String diamondStroke;
  final String dbStroke;
  final String edgeStroke;
  final String text;
  final String mutedText;
  final String pillFill;
  final String pillStroke;
  final String noteFill;
  final String noteStroke;
  final String noteText;
  final String startFill;
  final String lifeline;

  static const dark = _DiagramPalette(
    nodeFill: '#131D35',
    diamondFill: '#0F2942',
    dbCapFill: '#1E2A4A',
    stroke: '#64748B',
    diamondStroke: '#38BDF8',
    dbStroke: '#A78BFA',
    edgeStroke: '#7DD3FC',
    text: '#E2E8F0',
    mutedText: '#CBD5E1',
    pillFill: '#0B1020',
    pillStroke: '#334155',
    noteFill: '#2E2612',
    noteStroke: '#F59E0B',
    noteText: '#FDE68A',
    startFill: '#38BDF8',
    lifeline: '#334155',
  );

  static const light = _DiagramPalette(
    nodeFill: '#FFFFFF',
    diamondFill: '#EEF6FF',
    dbCapFill: '#F1ECFE',
    stroke: '#94A3B8',
    diamondStroke: '#0284C7',
    dbStroke: '#7C3AED',
    edgeStroke: '#0369A1',
    text: '#0F172A',
    mutedText: '#334155',
    pillFill: '#F8FAFC',
    pillStroke: '#CBD5E1',
    noteFill: '#FEF3C7',
    noteStroke: '#D97706',
    noteText: '#78350F',
    startFill: '#0284C7',
    lifeline: '#CBD5E1',
  );
}

const List<String> _kBranchColorsDark = ['#38BDF8', '#34D399', '#A78BFA', '#FBBF24', '#FB7185', '#2DD4BF'];
const List<String> _kBranchColorsLight = ['#0284C7', '#059669', '#7C3AED', '#D97706', '#E11D48', '#0D9488'];

String _escapeXml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

String _cleanLabel(String raw) => _stripOuterQuotes(raw.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' '));

String _stripOuterQuotes(String text) {
  final s = text.trim();
  if (s.length >= 2) {
    final f = s[0];
    final l = s[s.length - 1];
    if ((f == '"' && l == '"') || (f == "'" && l == "'")) {
      return s.substring(1, s.length - 1).trim();
    }
  }
  return s;
}

double _displayWidth(String s) {
  var total = 0.0;
  for (final r in s.runes) {
    if (r > 0x7F) {
      total += 1.95;
    } else if (r >= 65 && r <= 90) {
      total += 1.08;
    } else {
      total += 1.0;
    }
  }
  return total;
}

String _fmtNum(double v) {
  final rounded = v.roundToDouble();
  if ((v - rounded).abs() < 0.05) return rounded.toInt().toString();
  return v.toStringAsFixed(1);
}

String _arrowPolygon(double tx, double ty, double fx, double fy, String color, {double size = 8.5}) {
  var dx = tx - fx;
  var dy = ty - fy;
  var len = math.sqrt(dx * dx + dy * dy);
  if (len < 0.001) {
    dx = 1;
    dy = 0;
    len = 1;
  }
  final ux = dx / len;
  final uy = dy / len;
  final bx = tx - ux * size;
  final by = ty - uy * size;
  final half = size * 0.48;
  final px = -uy * half;
  final py = ux * half;
  return '<polygon points="${_fmtNum(tx)},${_fmtNum(ty)} ${_fmtNum(bx + px)},${_fmtNum(by + py)} ${_fmtNum(bx - px)},${_fmtNum(by - py)}" fill="$color"/>';
}

String _stripFence(String source) {
  var s = source.trim();
  final m = RegExp(r'^```(?:mermaid|mmd)?\s*\r?\n([\s\S]*?)\r?\n?```$', caseSensitive: false).exec(s);
  if (m != null) s = m.group(1)!.trim();
  return s;
}

/// Compiles Mermaid diagram source into self-contained `flutter_svg`-safe SVG, or `null` if unsupported.
String? renderStudioMermaidToSvg(String source, {bool isDark = false}) {
  final cleaned = _stripFence(source).replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final rawLines = cleaned
      .split('\n')
      .where((l) {
        final t = l.trim();
        return t.isNotEmpty && !t.startsWith('%%');
      })
      .toList();
  if (rawLines.isEmpty) return null;

  final pal = isDark ? _DiagramPalette.dark : _DiagramPalette.light;
  final first = rawLines.first.trim();
  final body = rawLines.sublist(1);

  final flowMatch = RegExp(r'^(?:flowchart|graph)(?:\s+(LR|RL|TD|TB|BT))?\b', caseSensitive: false).firstMatch(first);
  if (flowMatch != null) {
    final dir = (flowMatch.group(1) ?? 'TD').toUpperCase();
    return _renderFlowchart(body, dir, pal);
  }
  if (RegExp(r'^stateDiagram(?:-v2)?\b', caseSensitive: false).hasMatch(first)) {
    return _renderStateDiagram(body, pal);
  }
  if (RegExp(r'^sequenceDiagram\b', caseSensitive: false).hasMatch(first)) {
    return _renderSequenceDiagram(body, pal);
  }
  if (RegExp(r'^mindmap\b', caseSensitive: false).hasMatch(first)) {
    return _renderMindmap(body, isDark: isDark, pal: pal);
  }
  if (RegExp(r'^pie\b', caseSensitive: false).hasMatch(first)) {
    final titleInline = RegExp(r'^pie(?:\s+showData)?\s+title\s+(.+)$', caseSensitive: false).firstMatch(first);
    return _renderPie(body, titleInline?.group(1)?.trim() ?? '', isDark: isDark, pal: pal);
  }
  return null;
}

extension _RegExpExec on RegExp {
  RegExpMatch? exec(String input) => firstMatch(input);
}

// ---------------------------------------------------------------------------
// Flowchart & State Diagram
// ---------------------------------------------------------------------------

enum _FlowShape { rect, round, diamond, pill, db, circle, hexagon, end }

class _FlowNode {
  _FlowNode({required this.id, required this.label, required this.shape});

  final String id;
  String label;
  _FlowShape shape;
  int layer = 0;
  double x = 0;
  double y = 0;
  double w = 0;
  double h = 0;
}

class _FlowEdge {
  const _FlowEdge({
    required this.from,
    required this.to,
    this.label,
    this.dashed = false,
    this.thick = false,
    this.hasArrow = true,
  });

  final String from;
  final String to;
  final String? label;
  final bool dashed;
  final bool thick;
  final bool hasArrow;
}

final RegExp _kFlowSkipRe = RegExp(r'^(?:%%|subgraph\b|end\b|classDef\b|class\s|style\s|linkStyle\b|click\s|direction\s)', caseSensitive: false);
final RegExp _kEdgeSplitRe = RegExp(
  r'(\s*(?:-\.->|-->|==>|---|->|-\.-)\s*(?:\|[^|]*\|\s*)?|\s+--\s+[^-]+\s+-->\s*|\s+-\.\s+[^.]+\s+\.->\s*|\s+==\s+[^=]+\s+==>\s*)',
);

({String id, String label, _FlowShape shape})? _parseFlowNode(String rawToken, {bool isTo = false}) {
  final tok = rawToken.trim();
  if (tok.isEmpty) return null;
  if (tok == '[*]') {
    return (
      id: isTo ? '__end__' : '__start__',
      label: '',
      shape: isTo ? _FlowShape.end : _FlowShape.circle,
    );
  }
  final patterns = <(RegExp, _FlowShape)>[
    (RegExp(r'^([A-Za-z0-9_.-]+)\(\[([\s\S]*)\]\)$'), _FlowShape.pill),
    (RegExp(r'^([A-Za-z0-9_.-]+)\[\(([\s\S]*)\)\]$'), _FlowShape.db),
    (RegExp(r'^([A-Za-z0-9_.-]+)\(\(([\s\S]*)\)\)$'), _FlowShape.circle),
    (RegExp(r'^([A-Za-z0-9_.-]+)\{\{([\s\S]*)\}\}$'), _FlowShape.hexagon),
    (RegExp(r'^([A-Za-z0-9_.-]+)\{([\s\S]*)\}$'), _FlowShape.diamond),
    (RegExp(r'^([A-Za-z0-9_.-]+)\(([\s\S]*)\)$'), _FlowShape.round),
    (RegExp(r'^([A-Za-z0-9_.-]+)\[([\s\S]*)\]$'), _FlowShape.rect),
  ];
  for (final (re, shape) in patterns) {
    final m = re.firstMatch(tok);
    if (m != null) {
      final lbl = _cleanLabel(m.group(2) ?? '');
      return (id: m.group(1)!, label: lbl.isNotEmpty ? lbl : m.group(1)!, shape: shape);
    }
  }
  if (RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(tok)) {
    return (id: tok, label: tok, shape: _FlowShape.rect);
  }
  final fallbackId = tok.replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_');
  return (id: fallbackId.isNotEmpty ? fallbackId : 'node', label: _cleanLabel(tok), shape: _FlowShape.rect);
}

({String? label, bool dashed, bool thick, bool hasArrow}) _parseEdgeConnector(String sep) {
  final t = sep.trim();
  final pipe = RegExp(r'\|([^|]*)\|').firstMatch(t);
  final inlineDash = RegExp(r'^--\s+(.+?)\s+-->$').firstMatch(t);
  final inlineDot = RegExp(r'^-\.\s+(.+?)\s+\.->$').firstMatch(t);
  final inlineThick = RegExp(r'^==\s+(.+?)\s+==>$').firstMatch(t);
  final rawLabel = pipe?.group(1) ?? inlineDash?.group(1) ?? inlineDot?.group(1) ?? inlineThick?.group(1);
  final label = rawLabel != null ? _cleanLabel(rawLabel) : null;
  final dashed = t.contains('-.');
  final thick = t.contains('==');
  final hasArrow = t.contains('>');
  return (label: (label != null && label.isNotEmpty) ? label : null, dashed: dashed, thick: thick, hasArrow: hasArrow);
}

_FlowNode _upsertFlowNode(Map<String, _FlowNode> nodes, ({String id, String label, _FlowShape shape}) parsed) {
  final existing = nodes[parsed.id];
  if (existing != null) {
    if (parsed.label != parsed.id && existing.label == existing.id) existing.label = parsed.label;
    if (parsed.shape != _FlowShape.rect && existing.shape == _FlowShape.rect) existing.shape = parsed.shape;
    return existing;
  }
  final created = _FlowNode(id: parsed.id, label: parsed.label, shape: parsed.shape);
  nodes[parsed.id] = created;
  return created;
}

String? _renderStateDiagram(List<String> lines, _DiagramPalette pal) {
  final converted = <String>[];
  for (final raw in lines) {
    final t = raw.trim();
    if (t.isEmpty || t.startsWith('state ') && t.contains('{') || t == '}') continue;
    final alias = RegExp(r'^state\s+"([^"]+)"\s+as\s+([A-Za-z0-9_.-]+)$', caseSensitive: false).firstMatch(t);
    if (alias != null) {
      converted.add('${alias.group(2)!}[${alias.group(1)!}]');
      continue;
    }
    final colonEdge = RegExp(r'^(\[\*\]|[A-Za-z0-9_.-]+)\s*-->\s*(\[\*\]|[A-Za-z0-9_.-]+)\s*:\s*(.+)$').firstMatch(t);
    if (colonEdge != null) {
      converted.add('${colonEdge.group(1)!} -->|${colonEdge.group(3)!.trim()}| ${colonEdge.group(2)!}');
      continue;
    }
    converted.add(t);
  }
  return _renderFlowchart(converted, 'TD', pal);
}

String? _renderFlowchart(List<String> lines, String dir, _DiagramPalette pal) {
  final nodes = <String, _FlowNode>{};
  final edges = <_FlowEdge>[];

  for (final raw in lines) {
    final line = raw.trim().replaceAll(RegExp(r';+$'), '');
    if (line.isEmpty || _kFlowSkipRe.hasMatch(line)) continue;
    final tokens = <String>[];
    var cursor = 0;
    for (final m in _kEdgeSplitRe.allMatches(line)) {
      if (m.start > cursor) tokens.add(line.substring(cursor, m.start));
      tokens.add(m.group(0)!);
      cursor = m.end;
    }
    if (cursor < line.length) tokens.add(line.substring(cursor));
    final parts = tokens.where((p) => p.trim().isNotEmpty).toList();
    if (parts.length == 1) {
      final single = _parseFlowNode(parts[0]);
      if (single != null) _upsertFlowNode(nodes, single);
      continue;
    }
    for (var i = 0; i + 2 < parts.length; i += 2) {
      final left = _parseFlowNode(parts[i], isTo: false);
      final conn = _parseEdgeConnector(parts[i + 1]);
      final right = _parseFlowNode(parts[i + 2], isTo: true);
      if (left == null || right == null) continue;
      final src = _upsertFlowNode(nodes, left);
      final dst = _upsertFlowNode(nodes, right);
      edges.add(_FlowEdge(
        from: src.id,
        to: dst.id,
        label: conn.label,
        dashed: conn.dashed,
        thick: conn.thick,
        hasArrow: conn.hasArrow,
      ));
    }
  }
  if (nodes.isEmpty) return null;

  final isHorizontal = dir == 'LR' || dir == 'RL';
  final isReversed = dir == 'RL' || dir == 'BT';

  // Size nodes with CJK-aware widths.
  for (final n in nodes.values) {
    if (n.shape == _FlowShape.circle || n.shape == _FlowShape.end) {
      n.w = 34;
      n.h = 34;
    } else if (n.shape == _FlowShape.diamond) {
      final tw = _displayWidth(n.label) * 7.6;
      n.w = math.max(136, math.min(280, tw + 64));
      n.h = 74;
    } else if (n.shape == _FlowShape.hexagon) {
      final tw = _displayWidth(n.label) * 7.6;
      n.w = math.max(122, math.min(280, tw + 50));
      n.h = 46;
    } else {
      final tw = _displayWidth(n.label) * 7.6;
      n.w = math.max(108, math.min(290, tw + 38));
      n.h = n.shape == _FlowShape.db ? 56 : 44;
    }
  }

  // Cycle-safe topological layering.
  final indeg = <String, int>{for (final id in nodes.keys) id: 0};
  final adj = <String, List<String>>{for (final id in nodes.keys) id: []};
  for (final e in edges) {
    if (e.from == e.to) continue;
    adj[e.from]!.add(e.to);
    indeg[e.to] = (indeg[e.to] ?? 0) + 1;
  }
  final queue = <String>[for (final id in nodes.keys) if ((indeg[id] ?? 0) == 0) id];
  if (queue.isEmpty) queue.add(nodes.keys.first);
  final visited = <String>{...queue};
  final maxLayer = math.max(0, nodes.length - 1);
  while (queue.isNotEmpty) {
    final cur = queue.removeAt(0);
    final curLayer = nodes[cur]!.layer;
    for (final nextId in adj[cur]!) {
      if (visited.contains(nextId)) continue;
      final next = nodes[nextId]!;
      next.layer = math.min(maxLayer, math.max(next.layer, curLayer + 1));
      visited.add(nextId);
      queue.add(nextId);
    }
  }
  final layerBuckets = <int, List<_FlowNode>>{};
  for (final n in nodes.values) {
    layerBuckets.putIfAbsent(n.layer, () => []).add(n);
  }
  final layerKeys = layerBuckets.keys.toList()..sort();
  final layers = [for (final k in layerKeys) layerBuckets[k]!];

  const pad = 32.0;
  const layerGap = 72.0;
  const itemGap = 32.0;
  final layerThickness = [
    for (final layer in layers)
      layer.fold<double>(0, (acc, n) => math.max(acc, isHorizontal ? n.w : n.h)),
  ];
  final layerSpans = [
    for (final layer in layers)
      layer.fold<double>(0, (acc, n) => acc + (isHorizontal ? n.h : n.w)) +
          itemGap * math.max(0, layer.length - 1),
  ];
  final crossMax = layerSpans.fold<double>(0, math.max);

  var mainCursor = pad;
  for (var li = 0; li < layers.length; li++) {
    final layer = layers[li];
    final thick = layerThickness[li];
    var crossCursor = pad + (crossMax - layerSpans[li]) / 2;
    for (final n in layer) {
      if (isHorizontal) {
        n.x = mainCursor + (thick - n.w) / 2;
        n.y = crossCursor;
        crossCursor += n.h + itemGap;
      } else {
        n.x = crossCursor;
        n.y = mainCursor + (thick - n.h) / 2;
        crossCursor += n.w + itemGap;
      }
    }
    mainCursor += thick + layerGap;
  }

  final mainTotal = math.max(120.0, mainCursor - layerGap + pad);
  final crossTotal = math.max(120.0, crossMax + pad * 2);
  final totalW = isHorizontal ? mainTotal : crossTotal;
  final totalH = isHorizontal ? crossTotal : mainTotal;

  if (isReversed) {
    for (final n in nodes.values) {
      if (isHorizontal) {
        n.x = totalW - n.x - n.w;
      } else {
        n.y = totalH - n.y - n.h;
      }
    }
  }

  final edgeSvgs = StringBuffer();
  for (final e in edges) {
    final src = nodes[e.from]!;
    final dst = nodes[e.to]!;
    edgeSvgs.write(_renderFlowEdge(src, dst, e, isHorizontal, pal));
  }
  final nodeSvgs = StringBuffer();
  for (final n in nodes.values) {
    nodeSvgs.write(_renderFlowNode(n, pal));
  }

  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${_fmtNum(totalW)} ${_fmtNum(totalH)}" '
      'width="${_fmtNum(totalW)}" height="${_fmtNum(totalH)}" role="img">'
      '$edgeSvgs$nodeSvgs</svg>';
}

String _renderFlowEdge(_FlowNode src, _FlowNode dst, _FlowEdge e, bool isHorizontal, _DiagramPalette pal) {
  final dash = e.dashed ? ' stroke-dasharray="6,4"' : '';
  final width = e.thick ? '2.4' : '1.6';
  late final String pathD;
  late final double tx, ty, fx, fy, mx, my;

  if (src.id == dst.id) {
    final x1 = src.x + src.w;
    final y1 = src.y + src.h / 2 - 8;
    final y2 = y1 + 18;
    final cx = x1 + 44;
    pathD = 'M ${_fmtNum(x1)} ${_fmtNum(y1)} C ${_fmtNum(cx)} ${_fmtNum(y1 - 22)}, ${_fmtNum(cx)} ${_fmtNum(y2 + 22)}, ${_fmtNum(x1)} ${_fmtNum(y2)}';
    tx = x1;
    ty = y2;
    fx = cx;
    fy = y2 + 22;
    mx = x1 + 36;
    my = (y1 + y2) / 2;
  } else if (isHorizontal) {
    final forward = dst.x >= src.x;
    final x1 = forward ? src.x + src.w : src.x;
    final y1 = src.y + src.h / 2;
    final x2 = forward ? dst.x : dst.x + dst.w;
    final y2 = dst.y + dst.h / 2;
    final midX = (x1 + x2) / 2;
    pathD = 'M ${_fmtNum(x1)} ${_fmtNum(y1)} C ${_fmtNum(midX)} ${_fmtNum(y1)}, ${_fmtNum(midX)} ${_fmtNum(y2)}, ${_fmtNum(x2)} ${_fmtNum(y2)}';
    tx = x2;
    ty = y2;
    fx = midX;
    fy = y2;
    mx = 0.125 * x1 + 0.375 * midX + 0.375 * midX + 0.125 * x2;
    my = 0.125 * y1 + 0.375 * y1 + 0.375 * y2 + 0.125 * y2;
  } else {
    final forward = dst.y >= src.y;
    final x1 = src.x + src.w / 2;
    final y1 = forward ? src.y + src.h : src.y;
    final x2 = dst.x + dst.w / 2;
    final y2 = forward ? dst.y : dst.y + dst.h;
    final midY = (y1 + y2) / 2;
    pathD = 'M ${_fmtNum(x1)} ${_fmtNum(y1)} C ${_fmtNum(x1)} ${_fmtNum(midY)}, ${_fmtNum(x2)} ${_fmtNum(midY)}, ${_fmtNum(x2)} ${_fmtNum(y2)}';
    tx = x2;
    ty = y2;
    fx = x2;
    fy = midY;
    mx = 0.125 * x1 + 0.375 * x1 + 0.375 * x2 + 0.125 * x2;
    my = 0.125 * y1 + 0.375 * midY + 0.375 * midY + 0.125 * y2;
  }

  final arrow = e.hasArrow ? _arrowPolygon(tx, ty, fx, fy, pal.edgeStroke) : '';
  var pill = '';
  if (e.label != null && e.label!.isNotEmpty) {
    final pw = math.max(32.0, _displayWidth(e.label!) * 7.4 + 14);
    pill = '<rect x="${_fmtNum(mx - pw / 2)}" y="${_fmtNum(my - 10)}" width="${_fmtNum(pw)}" height="20" rx="10" '
        'fill="${pal.pillFill}" stroke="${pal.pillStroke}" stroke-width="1"/>'
        '<text x="${_fmtNum(mx)}" y="${_fmtNum(my + 4)}" text-anchor="middle" fill="${pal.mutedText}" font-size="11">${_escapeXml(e.label!)}</text>';
  }
  return '<path d="$pathD" fill="none" stroke="${pal.edgeStroke}" stroke-width="$width"$dash/>$arrow$pill';
}

String _renderFlowNode(_FlowNode n, _DiagramPalette pal) {
  final cx = n.x + n.w / 2;
  final cy = n.y + n.h / 2;
  final lbl = _escapeXml(n.label);
  final text = '<text x="${_fmtNum(cx)}" y="${_fmtNum(cy + 4.5)}" text-anchor="middle" fill="${pal.text}" font-size="12.5">$lbl</text>';

  return switch (n.shape) {
    _FlowShape.circle =>
      '<circle cx="${_fmtNum(cx)}" cy="${_fmtNum(cy)}" r="12" fill="${pal.startFill}" stroke="${pal.pillFill}" stroke-width="2"/>',
    _FlowShape.end =>
      '<circle cx="${_fmtNum(cx)}" cy="${_fmtNum(cy)}" r="13" fill="none" stroke="${pal.startFill}" stroke-width="2"/>'
          '<circle cx="${_fmtNum(cx)}" cy="${_fmtNum(cy)}" r="7" fill="${pal.startFill}"/>',
    _FlowShape.diamond => () {
        final pts = '${_fmtNum(cx)},${_fmtNum(n.y)} ${_fmtNum(n.x + n.w)},${_fmtNum(cy)} '
            '${_fmtNum(cx)},${_fmtNum(n.y + n.h)} ${_fmtNum(n.x)},${_fmtNum(cy)}';
        return '<polygon points="$pts" fill="${pal.diamondFill}" stroke="${pal.diamondStroke}" stroke-width="1.6"/>$text';
      }(),
    _FlowShape.hexagon => () {
        final inset = 14.0;
        final pts = '${_fmtNum(n.x + inset)},${_fmtNum(n.y)} ${_fmtNum(n.x + n.w - inset)},${_fmtNum(n.y)} '
            '${_fmtNum(n.x + n.w)},${_fmtNum(cy)} ${_fmtNum(n.x + n.w - inset)},${_fmtNum(n.y + n.h)} '
            '${_fmtNum(n.x + inset)},${_fmtNum(n.y + n.h)} ${_fmtNum(n.x)},${_fmtNum(cy)}';
        return '<polygon points="$pts" fill="${pal.nodeFill}" stroke="${pal.stroke}" stroke-width="1.5"/>$text';
      }(),
    _FlowShape.db =>
      '<rect x="${_fmtNum(n.x)}" y="${_fmtNum(n.y)}" width="${_fmtNum(n.w)}" height="${_fmtNum(n.h)}" rx="10" '
          'fill="${pal.nodeFill}" stroke="${pal.dbStroke}" stroke-width="1.6"/>'
          '<ellipse cx="${_fmtNum(cx)}" cy="${_fmtNum(n.y + 8)}" rx="${_fmtNum(n.w / 2 - 2)}" ry="6" '
          'fill="${pal.dbCapFill}" stroke="${pal.dbStroke}" stroke-width="1.2"/>$text',
    _FlowShape.pill =>
      '<rect x="${_fmtNum(n.x)}" y="${_fmtNum(n.y)}" width="${_fmtNum(n.w)}" height="${_fmtNum(n.h)}" rx="${_fmtNum(n.h / 2)}" '
          'fill="${pal.nodeFill}" stroke="${pal.stroke}" stroke-width="1.5"/>$text',
    _FlowShape.round =>
      '<rect x="${_fmtNum(n.x)}" y="${_fmtNum(n.y)}" width="${_fmtNum(n.w)}" height="${_fmtNum(n.h)}" rx="12" '
          'fill="${pal.nodeFill}" stroke="${pal.stroke}" stroke-width="1.5"/>$text',
    _FlowShape.rect =>
      '<rect x="${_fmtNum(n.x)}" y="${_fmtNum(n.y)}" width="${_fmtNum(n.w)}" height="${_fmtNum(n.h)}" rx="7" '
          'fill="${pal.nodeFill}" stroke="${pal.stroke}" stroke-width="1.5"/>$text',
  };
}

// ---------------------------------------------------------------------------
// Sequence Diagram
// ---------------------------------------------------------------------------

class _SeqEvent {
  const _SeqEvent({required this.isNote, required this.from, this.to = '', required this.text, this.dashed = false});

  final bool isNote;
  final String from;
  final String to;
  final String text;
  final bool dashed;
}

String? _renderSequenceDiagram(List<String> lines, _DiagramPalette pal) {
  final participants = <String, String>{};
  final events = <_SeqEvent>[];
  void ensure(String id, [String? label]) {
    participants.putIfAbsent(id, () => label ?? id);
  }

  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('%%')) continue;
    final partM = RegExp(r'^(?:participant|actor)\s+([A-Za-z0-9_.-]+)(?:\s+as\s+(.+))?$', caseSensitive: false).firstMatch(line);
    if (partM != null) {
      ensure(partM.group(1)!, _cleanLabel(partM.group(2) ?? partM.group(1)!));
      continue;
    }
    final noteM = RegExp(r'^Note\s+(?:over|left of|right of)\s+([A-Za-z0-9_.-]+)(?:,[A-Za-z0-9_.-]+)?\s*:\s*(.+)$', caseSensitive: false).firstMatch(line);
    if (noteM != null) {
      ensure(noteM.group(1)!);
      events.add(_SeqEvent(isNote: true, from: noteM.group(1)!, text: noteM.group(2)!.trim()));
      continue;
    }
    final msgM = RegExp(r'^([A-Za-z0-9_.-]+)\s*(-->>|->>|-->|->|-x)\s*([A-Za-z0-9_.-]+)\s*:\s*(.*)$').firstMatch(line);
    if (msgM != null) {
      ensure(msgM.group(1)!);
      ensure(msgM.group(3)!);
      events.add(_SeqEvent(
        isNote: false,
        from: msgM.group(1)!,
        to: msgM.group(3)!,
        dashed: msgM.group(2)!.startsWith('--'),
        text: msgM.group(4)!.trim(),
      ));
    }
  }
  if (participants.isEmpty) return null;

  final ids = participants.keys.toList();
  const colW = 165.0;
  const startX = 95.0;
  const topY = 20.0;
  const headerH = 34.0;
  const eventOffset = 68.0;
  const stepH = 44.0;
  final xPos = <String, double>{for (var i = 0; i < ids.length; i++) ids[i]: startX + i * colW};
  final totalW = math.max(300.0, 110.0 + ids.length * colW);
  final bottomY = topY + 72.0 + events.length * stepH;

  final buf = StringBuffer();
  for (final id in ids) {
    final cx = xPos[id]!;
    final lbl = participants[id]!;
    final bw = math.max(92.0, _displayWidth(lbl) * 7.6 + 24);
    buf.write('<line x1="${_fmtNum(cx)}" y1="${_fmtNum(topY + headerH)}" x2="${_fmtNum(cx)}" y2="${_fmtNum(bottomY)}" stroke="${pal.lifeline}" stroke-dasharray="5,5"/>');
    buf.write('<rect x="${_fmtNum(cx - bw / 2)}" y="${_fmtNum(topY)}" width="${_fmtNum(bw)}" height="${_fmtNum(headerH)}" rx="7" fill="${pal.nodeFill}" stroke="${pal.diamondStroke}" stroke-width="1.4"/>');
    buf.write('<text x="${_fmtNum(cx)}" y="${_fmtNum(topY + 21)}" text-anchor="middle" fill="${pal.text}" font-size="12">${_escapeXml(lbl)}</text>');
  }

  for (var i = 0; i < events.length; i++) {
    final ev = events[i];
    final y = topY + eventOffset + i * stepH;
    if (ev.isNote) {
      final cx = xPos[ev.from]!;
      final nw = math.max(96.0, _displayWidth(ev.text) * 7.2 + 22);
      buf.write('<rect x="${_fmtNum(cx - nw / 2)}" y="${_fmtNum(y - 14)}" width="${_fmtNum(nw)}" height="24" rx="5" fill="${pal.noteFill}" stroke="${pal.noteStroke}" stroke-width="1.1"/>');
      buf.write('<text x="${_fmtNum(cx)}" y="${_fmtNum(y + 2)}" text-anchor="middle" fill="${pal.noteText}" font-size="11">${_escapeXml(ev.text)}</text>');
      continue;
    }
    final x1 = xPos[ev.from]!;
    final x2 = xPos[ev.to]!;
    final dash = ev.dashed ? ' stroke-dasharray="5,4"' : '';
    if (ev.from == ev.to) {
      buf.write('<path d="M ${_fmtNum(x1)} ${_fmtNum(y - 8)} C ${_fmtNum(x1 + 52)} ${_fmtNum(y - 18)}, ${_fmtNum(x1 + 52)} ${_fmtNum(y + 18)}, ${_fmtNum(x1)} ${_fmtNum(y + 8)}" fill="none" stroke="${pal.edgeStroke}" stroke-width="1.6"$dash/>');
      buf.write(_arrowPolygon(x1, y + 8, x1 + 52, y + 18, pal.edgeStroke, size: 7.5));
      buf.write('<text x="${_fmtNum(x1 + 48)}" y="${_fmtNum(y + 3)}" fill="${pal.mutedText}" font-size="11">${_escapeXml(ev.text)}</text>');
    } else {
      final mx = (x1 + x2) / 2;
      buf.write('<line x1="${_fmtNum(x1)}" y1="${_fmtNum(y)}" x2="${_fmtNum(x2)}" y2="${_fmtNum(y)}" stroke="${pal.edgeStroke}" stroke-width="1.6"$dash/>');
      buf.write(_arrowPolygon(x2, y, x1, y, pal.edgeStroke, size: 8));
      buf.write('<text x="${_fmtNum(mx)}" y="${_fmtNum(y - 7)}" text-anchor="middle" fill="${pal.text}" font-size="11">${_escapeXml(ev.text)}</text>');
    }
  }
  final totalH = bottomY + 18;
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${_fmtNum(totalW)} ${_fmtNum(totalH)}" '
      'width="${_fmtNum(totalW)}" height="${_fmtNum(totalH)}" role="img">$buf</svg>';
}

// ---------------------------------------------------------------------------
// Mindmap
// ---------------------------------------------------------------------------

class _MindNode {
  _MindNode({required this.label, required this.depth, required this.color, required this.w, required this.h});

  final String label;
  final int depth;
  final String color;
  final double w;
  final double h;
  final List<_MindNode> children = [];
  double x = 0;
  double y = 0;
}

String _cleanMindLabel(String raw) {
  var s = raw.trim();
  final wrappers = [
    RegExp(r'^root\(\(([\s\S]*)\)\)$'),
    RegExp(r'^\(\(([\s\S]*)\)\)$'),
    RegExp(r'^\(\[([\s\S]*)\]\)$'),
    RegExp(r'^\[([\s\S]*)\]$'),
    RegExp(r'^\(([\s\S]*)\)$'),
    RegExp(r'^\{\{([\s\S]*)\}\}$'),
    RegExp(r'^\{([\s\S]*)\}$'),
  ];
  for (final re in wrappers) {
    final m = re.firstMatch(s);
    if (m != null) {
      s = m.group(1)!.trim();
      break;
    }
  }
  return _cleanLabel(s);
}

String? _renderMindmap(List<String> lines, {required bool isDark, required _DiagramPalette pal}) {
  final colors = isDark ? _kBranchColorsDark : _kBranchColorsLight;
  final entries = <({int indent, String label})>[];
  for (final raw in lines) {
    final t = raw.trim();
    if (t.isEmpty || t.startsWith('%%') || t.startsWith('::icon')) continue;
    final indent = raw.length - raw.trimLeft().length;
    entries.add((indent: indent, label: _cleanMindLabel(raw)));
  }
  if (entries.isEmpty) return null;

  double boxW(String lbl, bool isRoot) =>
      math.max(isRoot ? 116 : 86, math.min(240, _displayWidth(lbl) * 7.4 + (isRoot ? 46 : 28)));

  final root = _MindNode(label: entries.first.label, depth: 0, color: colors[0], w: boxW(entries.first.label, true), h: 46);
  final stack = <({int indent, _MindNode node})>[(indent: entries.first.indent, node: root)];
  for (var i = 1; i < entries.length; i++) {
    final entry = entries[i];
    while (stack.length > 1 && stack.last.indent >= entry.indent) {
      stack.removeLast();
    }
    final parent = stack.last.node;
    final color = parent.depth == 0 ? colors[parent.children.length % colors.length] : parent.color;
    final child = _MindNode(label: entry.label, depth: parent.depth + 1, color: color, w: boxW(entry.label, false), h: 34);
    parent.children.add(child);
    stack.add((indent: entry.indent, node: child));
  }

  const leafGap = 14.0;
  const colGap = 54.0;
  double subtreeH(_MindNode n) {
    if (n.children.isEmpty) return n.h;
    final sum = n.children.fold<double>(0, (acc, c) => acc + subtreeH(c));
    return math.max(n.h, sum + leafGap * (n.children.length - 1));
  }

  void layout(_MindNode n, double xEdge, double yCenter, int dir) {
    n.x = dir == 1 ? xEdge : xEdge - n.w;
    n.y = yCenter - n.h / 2;
    if (n.children.isEmpty) return;
    final hs = n.children.map(subtreeH).toList();
    final totalH = hs.fold<double>(0, (a, b) => a + b) + leafGap * (n.children.length - 1);
    var cursor = yCenter - totalH / 2;
    final nextEdge = dir == 1 ? xEdge + n.w + colGap : xEdge - n.w - colGap;
    for (var i = 0; i < n.children.length; i++) {
      layout(n.children[i], nextEdge, cursor + hs[i] / 2, dir);
      cursor += hs[i] + leafGap;
    }
  }

  final rightKids = <_MindNode>[];
  final leftKids = <_MindNode>[];
  for (var i = 0; i < root.children.length; i++) {
    (i.isEven ? rightKids : leftKids).add(root.children[i]);
  }
  double sideH(List<_MindNode> kids) => kids.isEmpty
      ? 0
      : kids.fold<double>(0, (a, c) => a + subtreeH(c)) + leafGap * (kids.length - 1);
  final totalSideH = math.max(root.h, math.max(sideH(rightKids), sideH(leftKids)));
  root.x = -root.w / 2;
  root.y = -root.h / 2;

  void placeSide(List<_MindNode> kids, int dir) {
    if (kids.isEmpty) return;
    final sh = sideH(kids);
    var cursor = -sh / 2;
    final startEdge = dir == 1 ? root.w / 2 + colGap : -root.w / 2 - colGap;
    for (final k in kids) {
      final kh = subtreeH(k);
      layout(k, startEdge, cursor + kh / 2, dir);
      cursor += kh + leafGap;
    }
  }

  placeSide(rightKids, 1);
  placeSide(leftKids, -1);

  final allNodes = <_MindNode>[];
  void collect(_MindNode n) {
    allNodes.add(n);
    for (final c in n.children) {
      collect(c);
    }
  }

  collect(root);
  var minX = allNodes.map((n) => n.x).reduce(math.min);
  var maxX = allNodes.map((n) => n.x + n.w).reduce(math.max);
  var minY = math.min(-totalSideH / 2, allNodes.map((n) => n.y).reduce(math.min));
  var maxY = math.max(totalSideH / 2, allNodes.map((n) => n.y + n.h).reduce(math.max));
  const padX = 32.0;
  const padY = 28.0;
  final dx = padX - minX;
  final dy = padY - minY;
  final totalW = (maxX - minX) + padX * 2;
  final totalH = (maxY - minY) + padY * 2;

  final edges = StringBuffer();
  final nodesBuf = StringBuffer();
  void draw(_MindNode n) {
    final cx = n.x + dx;
    final cy = n.y + dy;
    final rx = n.depth == 0 ? 14.0 : 9.0;
    nodesBuf.write('<rect x="${_fmtNum(cx)}" y="${_fmtNum(cy)}" width="${_fmtNum(n.w)}" height="${_fmtNum(n.h)}" rx="${_fmtNum(rx)}" fill="${pal.nodeFill}" stroke="${n.color}" stroke-width="${n.depth == 0 ? '2' : '1.4'}"/>');
    nodesBuf.write('<text x="${_fmtNum(cx + n.w / 2)}" y="${_fmtNum(cy + n.h / 2 + 4.5)}" text-anchor="middle" fill="${pal.text}" font-size="${n.depth == 0 ? '13' : '12'}">${_escapeXml(n.label)}</text>');
    for (final c in n.children) {
      final isRight = (c.x + c.w / 2) >= (n.x + n.w / 2);
      final x1 = cx + (isRight ? n.w : 0);
      final y1 = cy + n.h / 2;
      final x2 = c.x + dx + (isRight ? 0 : c.w);
      final y2 = c.y + dy + c.h / 2;
      final mx = (x1 + x2) / 2;
      edges.write('<path d="M ${_fmtNum(x1)} ${_fmtNum(y1)} C ${_fmtNum(mx)} ${_fmtNum(y1)}, ${_fmtNum(mx)} ${_fmtNum(y2)}, ${_fmtNum(x2)} ${_fmtNum(y2)}" fill="none" stroke="${c.color}" stroke-width="1.6"/>');
      draw(c);
    }
  }

  draw(root);
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${_fmtNum(totalW)} ${_fmtNum(totalH)}" '
      'width="${_fmtNum(totalW)}" height="${_fmtNum(totalH)}" role="img">$edges$nodesBuf</svg>';
}

// ---------------------------------------------------------------------------
// Pie Chart
// ---------------------------------------------------------------------------

String? _renderPie(List<String> lines, String inlineTitle, {required bool isDark, required _DiagramPalette pal}) {
  final colors = isDark ? _kBranchColorsDark : _kBranchColorsLight;
  var title = inlineTitle;
  final slices = <({String label, double value})>[];
  for (final raw in lines) {
    final t = raw.trim();
    if (t.isEmpty) continue;
    final tm = RegExp(r'^title\s+(.+)$', caseSensitive: false).firstMatch(t);
    if (tm != null) {
      title = tm.group(1)!.trim();
      continue;
    }
    final sm = RegExp(r'^"([^"]+)"\s*:\s*([\d.]+)$').firstMatch(t);
    if (sm != null) {
      final v = double.tryParse(sm.group(2)!);
      if (v != null && v > 0) slices.add((label: sm.group(1)!.trim(), value: v));
    }
  }
  if (slices.isEmpty) return null;
  final total = slices.fold<double>(0, (acc, s) => acc + s.value);
  const cx = 110.0;
  final cy = title.isNotEmpty ? 132.0 : 112.0;
  const r = 82.0;
  final buf = StringBuffer();
  if (title.isNotEmpty) {
    buf.write('<text x="200" y="26" text-anchor="middle" fill="${pal.text}" font-size="14">${_escapeXml(title)}</text>');
  }

  var angle = -math.pi / 2;
  for (var i = 0; i < slices.length; i++) {
    final s = slices[i];
    final color = colors[i % colors.length];
    final sweep = (s.value / total) * math.pi * 2;
    if (slices.length == 1 || sweep >= math.pi * 1.999) {
      buf.write('<circle cx="${_fmtNum(cx)}" cy="${_fmtNum(cy)}" r="${_fmtNum(r)}" fill="$color"/>');
    } else {
      final x1 = cx + r * math.cos(angle);
      final y1 = cy + r * math.sin(angle);
      final x2 = cx + r * math.cos(angle + sweep);
      final y2 = cy + r * math.sin(angle + sweep);
      final largeArc = sweep > math.pi ? 1 : 0;
      buf.write('<path d="M ${_fmtNum(cx)} ${_fmtNum(cy)} L ${_fmtNum(x1)} ${_fmtNum(y1)} A ${_fmtNum(r)} ${_fmtNum(r)} 0 $largeArc 1 ${_fmtNum(x2)} ${_fmtNum(y2)} Z" fill="$color" stroke="${pal.pillFill}" stroke-width="1.5"/>');
    }
    angle += sweep;
    final ly = (title.isNotEmpty ? 64.0 : 44.0) + i * 24.0;
    final pct = (s.value * 100 / total).toStringAsFixed(1);
    buf.write('<rect x="224" y="${_fmtNum(ly - 10)}" width="12" height="12" rx="3" fill="$color"/>');
    buf.write('<text x="242" y="${_fmtNum(ly)}" fill="${pal.text}" font-size="12">${_escapeXml('${s.label} ($pct%)')}</text>');
  }

  final totalH = math.max(cy + r + 28, (title.isNotEmpty ? 64.0 : 44.0) + slices.length * 24.0 + 20);
  const totalW = 420.0;
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${_fmtNum(totalW)} ${_fmtNum(totalH)}" '
      'width="${_fmtNum(totalW)}" height="${_fmtNum(totalH)}" role="img">$buf</svg>';
}
