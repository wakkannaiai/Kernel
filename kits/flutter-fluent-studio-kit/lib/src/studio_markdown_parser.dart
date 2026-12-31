import 'dart:convert';
import 'studio_markdown_mermaid.dart';
export 'studio_markdown_math_parser.dart';
export 'studio_markdown_mermaid.dart';

/// Top-level block kinds parsed by [parseStudioMarkdownDocument].
enum StudioMarkdownBlockKind {
  heading,
  paragraph,
  divider,
  code,
  table,
  orderedList,
  unorderedList,
  taskList,
  alert,
  quote,
  details,
  image,
  thinking,
  math,
}

/// Specialized rendering categories for fenced code blocks.
enum StudioCodeBlockKind { code, diff, command, config, tree, svg, mermaid }

/// Supported GFM Alert callout severities.
enum StudioAlertKind { note, tip, important, warning, caution }

/// Horizontal column alignment parsed from GFM table separator rows.
enum StudioTableAlign { left, center, right }

/// Inline span kinds produced by [parseStudioInlineSpans].
enum StudioInlineSpanKind {
  plain,
  bold,
  italic,
  boldItalic,
  strikethrough,
  code,
  kbd,
  link,
  image,
  footnoteRef,
  math,
}

/// One inline formatting token inside headings, paragraphs, lists, or callouts.
class StudioInlineSpan {
  const StudioInlineSpan({
    required this.kind,
    required this.text,
    this.url = '',
    this.alt = '',
  });

  final StudioInlineSpanKind kind;
  final String text;
  final String url;
  final String alt;
}

/// One checkbox entry inside a GFM task list.
class StudioMarkdownTaskItem {
  const StudioMarkdownTaskItem({required this.text, required this.checked});

  final String text;
  final bool checked;
}

/// Extracted GFM task checklist with completion summary counters.
class StudioMarkdownTaskList {
  const StudioMarkdownTaskList({
    required this.items,
    this.title = '',
  });

  final String title;
  final List<StudioMarkdownTaskItem> items;

  int get totalCount => items.length;
  int get doneCount => items.where((item) => item.checked).length;

  /// Index of the first unchecked item, or `-1` when all items are completed.
  int get currentStepIndex => items.indexWhere((item) => !item.checked);

  /// First unchecked item representing the active step, or `null` when completed.
  StudioMarkdownTaskItem? get currentStep {
    final idx = currentStepIndex;
    return idx >= 0 ? items[idx] : null;
  }
}

/// Top-level Markdown block storing unparsed `rawContent` for lazy modal rendering.
class StudioMarkdownBlock {
  const StudioMarkdownBlock({
    required this.kind,
    required this.rawContent,
    this.explicitTitle,
    this.nativeTitle,
    this.headingLevel = 0,
    this.language = '',
    this.codeKind = StudioCodeBlockKind.code,
    this.isHighRiskCommand = false,
    this.alertKind = StudioAlertKind.note,
    this.previewSnippet = '',
    this.imageUrl = '',
    this.imageAlt = '',
    this.taskList,
  });

  final StudioMarkdownBlockKind kind;
  final String rawContent;
  final String? explicitTitle;
  final String? nativeTitle;
  final int headingLevel;
  final String language;
  final StudioCodeBlockKind codeKind;
  final bool isHighRiskCommand;
  final StudioAlertKind alertKind;
  final String previewSnippet;
  final String imageUrl;
  final String imageAlt;
  final StudioMarkdownTaskList? taskList;

  bool get isCollapsible => switch (kind) {
        StudioMarkdownBlockKind.code ||
        StudioMarkdownBlockKind.table ||
        StudioMarkdownBlockKind.orderedList ||
        StudioMarkdownBlockKind.unorderedList ||
        StudioMarkdownBlockKind.alert ||
        StudioMarkdownBlockKind.quote ||
        StudioMarkdownBlockKind.details ||
        StudioMarkdownBlockKind.image ||
        StudioMarkdownBlockKind.thinking ||
        StudioMarkdownBlockKind.math =>
          true,
        StudioMarkdownBlockKind.heading ||
        StudioMarkdownBlockKind.paragraph ||
        StudioMarkdownBlockKind.divider ||
        StudioMarkdownBlockKind.taskList =>
          false,
      };
}

/// Parsed top-level Markdown document separating lifted task checklists.
class StudioMarkdownDocument {
  const StudioMarkdownDocument({
    required this.blocks,
    required this.taskLists,
    this.footnotes = const {},
  });

  final List<StudioMarkdownBlock> blocks;
  final List<StudioMarkdownTaskList> taskLists;
  final Map<String, String> footnotes;
}

/// Lazily parsed GFM pipe table payload.
class StudioTableData {
  const StudioTableData({
    required this.headers,
    required this.alignments,
    required this.rows,
  });

  final List<String> headers;
  final List<StudioTableAlign> alignments;
  final List<List<String>> rows;
}

/// Line classification for lazily parsed unified diffs.
enum StudioDiffLineKind { fileHeader, hunk, added, removed, context }

/// One typed line inside a lazily parsed diff view.
class StudioDiffLine {
  const StudioDiffLine({required this.kind, required this.text});

  final StudioDiffLineKind kind;
  final String text;
}

/// Lazily parsed diff summary and typed lines.
class StudioDiffData {
  const StudioDiffData({
    required this.lines,
    required this.addedCount,
    required this.removedCount,
  });

  final List<StudioDiffLine> lines;
  final int addedCount;
  final int removedCount;
}

/// Value type tag for structured configuration entries.
enum StudioConfigValueKind { string, number, boolValue, nullValue, section }

/// One flattened key-value row inside a lazily parsed config file.
class StudioConfigEntry {
  const StudioConfigEntry({
    required this.depth,
    required this.key,
    required this.value,
    required this.kind,
    this.isSecretKey = false,
  });

  final int depth;
  final String key;
  final String value;
  final StudioConfigValueKind kind;
  final bool isSecretKey;
}

/// One node parsed lazily from an ASCII/Unicode directory tree block.
class StudioTreeNode {
  const StudioTreeNode({
    required this.depth,
    required this.name,
    required this.isFolder,
    this.comment = '',
  });

  final int depth;
  final String name;
  final bool isFolder;
  final String comment;
}

/// One item parsed lazily from an ordered or unordered list block.
class StudioListItem {
  const StudioListItem({
    required this.depth,
    required this.marker,
    required this.text,
  });

  final int depth;
  final String marker;
  final String text;
}

final RegExp _kTitleDirectiveRe = RegExp(r'^\s*<title(?:\s*=\s*(.+?)|\s+name\s*=\s*(.+?))>\s*$', caseSensitive: false);
final RegExp _kTitleCloseRe = RegExp(r'^\s*</title(?:\s*=\s*[^>]+)?\s*>\s*$', caseSensitive: false);
final RegExp _kIncompleteTitleRe = RegExp(r'^\s*</?title(?:\s*=|\s+|$)[^>]*$', caseSensitive: false);
final RegExp _kFenceOpenRe = RegExp(r'^\s*(`{3,}|~{3,})(.*)$');
final RegExp _kFenceTitleAttrRe = RegExp(r'''\btitle\s*=\s*(?:"([^"]+)"|'([^']+)')''', caseSensitive: false);
final RegExp _kHeadingRe = RegExp(r'^\s{0,3}(#{1,6})\s+(.*)$');
final RegExp _kDividerRe = RegExp(r'^\s{0,3}(?:-\s*){3,}$|^\s{0,3}(?:\*\s*){3,}$|^\s{0,3}(?:_\s*){3,}$');
final RegExp _kTaskItemRe = RegExp(r'^(\s*)[-*+]\s+\[([ xX])\]\s+(.*)$');
final RegExp _kOrderedItemRe = RegExp(r'^(\s*)(\d+)[.)]\s+(.*)$');
final RegExp _kUnorderedItemRe = RegExp(r'^(\s*)([-*+])\s+(.*)$');
final RegExp _kQuoteLineRe = RegExp(r'^\s*>\s?(.*)$');
final RegExp _kAlertHeaderRe = RegExp(r'^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*(.*)$', caseSensitive: false);
final RegExp _kDetailsOpenRe = RegExp(r'^\s*<details\b[^>]*>', caseSensitive: false);
final RegExp _kDetailsCloseRe = RegExp(r'</details\s*>', caseSensitive: false);
final RegExp _kSvgBlockOpenRe = RegExp(r'^\s*<svg\b[^>]*>', caseSensitive: false);
final RegExp _kSvgBlockCloseRe = RegExp(r'</svg\s*>', caseSensitive: false);
final RegExp _kSummaryRe = RegExp(r'<summary\b[^>]*>([\s\S]*?)</summary>', caseSensitive: false);
final RegExp _kTableSepRe = RegExp(r'^\s*\|?\s*:?-{1,}:?\s*(?:\|\s*:?-{1,}:?\s*)+\|?\s*$|^\s*\|\s*:?-{1,}:?\s*\|\s*$');
final RegExp _kStandaloneImageRe = RegExp(r'''^\s*!\[([^\]]*)\]\(([^)\s]+)(?:\s+["']([^"']*)["'])?\)\s*$''');
final RegExp _kTreeGlyphRe = RegExp(r'(?:├──|└──|├─|└─)');
final RegExp _kHighRiskCmdRe = RegExp(
  r'(?:^|[;&|]\s*|\s)(?:rm\s+-[a-zA-Z]*r[a-zA-Z]*f|rm\s+-[a-zA-Z]*f[a-zA-Z]*r|git\s+reset\s+--hard|git\s+push\s+(?:--force|-f)\b|sudo\s+|mkfs(?:\.\w+)?\b|dd\s+if=|drop\s+table\b|chmod\s+-R\s+777|:\(\)\s*\{)',
  caseSensitive: false,
);
final RegExp _kSecretKeyRe = RegExp(r'(?:api[_-]?key|token|secret|password|passwd|credential|private[_-]?key)', caseSensitive: false);
final RegExp _kHtmlTagRe = RegExp(r'<[^>]+>');
final RegExp _kMdMarkerStripRe = RegExp(r'[`*_~]+');

const Set<String> _kCommandLangs = {'bash', 'sh', 'zsh', 'shell', 'console', 'fish', 'powershell', 'pwsh', 'cmd'};
const Set<String> _kConfigLangs = {'json', 'jsonc', 'yaml', 'yml', 'toml', 'env', 'dotenv', 'ini'};
const Set<String> _kDiffLangs = {'diff', 'patch'};

String _stripTitleQuotes(String raw) {
  final trimmed = raw.trim();
  if (trimmed.length >= 2) {
    final first = trimmed[0];
    final last = trimmed[trimmed.length - 1];
    if ((first == '"' && last == '"') || (first == "'" && last == "'")) {
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
  }
  return trimmed;
}

String _makePreviewSnippet(String raw, {int maxChars = 16}) {
  final lines = raw.split('\n');
  for (final line in lines) {
    final cleaned = line
        .replaceAll(_kHtmlTagRe, '')
        .replaceAll(_kMdMarkerStripRe, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) continue;
    final runes = cleaned.runes.toList();
    if (runes.length <= maxChars) return cleaned;
    return '${String.fromCharCodes(runes.take(maxChars))}…';
  }
  return '';
}

StudioCodeBlockKind _classifyCodeBlock(String language, String content) {
  final norm = language.trim().toLowerCase();
  if (_kDiffLangs.contains(norm)) return StudioCodeBlockKind.diff;
  if (_kCommandLangs.contains(norm)) return StudioCodeBlockKind.command;
  if (_kConfigLangs.contains(norm)) return StudioCodeBlockKind.config;
  if (norm == 'mermaid' || norm == 'mmd') return StudioCodeBlockKind.mermaid;
  if (norm == 'svg' || ((norm.isEmpty || norm == 'xml' || norm == 'html') && looksLikeStudioSvg(content))) {
    return StudioCodeBlockKind.svg;
  }
  if (_kTreeGlyphRe.hasMatch(content)) return StudioCodeBlockKind.tree;
  return StudioCodeBlockKind.code;
}

StudioAlertKind _parseAlertKind(String token) => switch (token.toUpperCase()) {
      'TIP' => StudioAlertKind.tip,
      'IMPORTANT' => StudioAlertKind.important,
      'WARNING' => StudioAlertKind.warning,
      'CAUTION' => StudioAlertKind.caution,
      _ => StudioAlertKind.note,
    };

({int closeIdx, int nextOpenIdx}) _scanTitleClosingBounds(List<String> lines, int startIdx) {
  var fenceChar = '';
  var fenceLen = 0;
  for (var j = startIdx + 1; j < lines.length; j++) {
    final l = lines[j];
    if (fenceLen > 0) {
      final closeRe = RegExp('^\\s*${RegExp.escape(fenceChar)}{$fenceLen,}\\s*\$');
      if (closeRe.hasMatch(l)) {
        fenceChar = '';
        fenceLen = 0;
      }
      continue;
    }
    final openMatch = _kFenceOpenRe.firstMatch(l);
    if (openMatch != null) {
      final marker = openMatch.group(1)!;
      fenceChar = marker[0];
      fenceLen = marker.length;
      continue;
    }
    if (_kTitleCloseRe.hasMatch(l)) {
      return (closeIdx: j, nextOpenIdx: -1);
    }
    if (_kTitleDirectiveRe.hasMatch(l)) {
      return (closeIdx: -1, nextOpenIdx: j);
    }
  }
  return (closeIdx: -1, nextOpenIdx: lines.length);
}

StudioMarkdownBlock _withExplicitTitle(StudioMarkdownBlock block, String title) {
  final nextTaskList = block.taskList != null
      ? StudioMarkdownTaskList(items: block.taskList!.items, title: title)
      : null;
  return StudioMarkdownBlock(
    kind: block.kind,
    rawContent: block.rawContent,
    explicitTitle: title,
    nativeTitle: block.nativeTitle,
    headingLevel: block.headingLevel,
    language: block.language,
    codeKind: block.codeKind,
    isHighRiskCommand: block.isHighRiskCommand,
    alertKind: block.alertKind,
    previewSnippet: block.previewSnippet,
    imageUrl: block.imageUrl,
    imageAlt: block.imageAlt,
    taskList: nextTaskList,
  );
}

bool _isTableStart(List<String> lines, int idx) {
  if (idx + 1 >= lines.length) return false;
  return lines[idx].contains('|') && _kTableSepRe.hasMatch(lines[idx + 1]);
}

bool _isBlockStarter(List<String> lines, int idx) {
  final line = lines[idx];
  if (line.trim().isEmpty) return true;
  if (_kTitleDirectiveRe.hasMatch(line)) return true;
  if (_kTitleCloseRe.hasMatch(line)) return true;
  if (_kFenceOpenRe.hasMatch(line)) return true;
  if (_kDetailsOpenRe.hasMatch(line)) return true;
  if (_kSvgBlockOpenRe.hasMatch(line)) return true;
  if (_kHeadingRe.hasMatch(line)) return true;
  if (_kDividerRe.hasMatch(line)) return true;
  if (_kQuoteLineRe.hasMatch(line)) return true;
  if (_kTaskItemRe.hasMatch(line)) return true;
  if (_kOrderedItemRe.hasMatch(line)) return true;
  if (_kUnorderedItemRe.hasMatch(line)) return true;
  if (_kStandaloneImageRe.hasMatch(line)) return true;
  if (_kFootnoteDefRe.hasMatch(line)) return true;
  if (_kMathBlockOpenRe.hasMatch(line)) return true;
  if (_isTableStart(lines, idx)) return true;
  return false;
}

final RegExp _kFootnoteDefRe = RegExp(r'^\s*\[\^([^\]\s]+)\]:\s*(.*)$');
final RegExp _kMathBlockOpenRe = RegExp(r'^\s*(?:\$\$|\\\[)');

({String id, String body, int nextIdx}) _parseFootnoteDef(List<String> lines, int startIdx) {
  final first = _kFootnoteDefRe.firstMatch(lines[startIdx])!;
  final id = first.group(1)!.trim();
  final bodyLines = <String>[first.group(2)!.trim()];
  var i = startIdx + 1;
  while (i < lines.length && (lines[i].startsWith('  ') || lines[i].startsWith('\t'))) {
    bodyLines.add(lines[i].trim());
    i += 1;
  }
  return (id: id, body: bodyLines.where((l) => l.isNotEmpty).join('\n'), nextIdx: i);
}

({StudioMarkdownBlock block, int nextIdx}) _parseMathBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final first = lines[startIdx].trim();
  final isBracket = first.startsWith(r'\[');
  final openTok = isBracket ? r'\[' : r'$$';
  final closeTok = isBracket ? r'\]' : r'$$';
  final afterOpen = first.substring(openTok.length);

  if (afterOpen.contains(closeTok)) {
    final endIdx = afterOpen.indexOf(closeTok);
    return (
      block: StudioMarkdownBlock(
        kind: StudioMarkdownBlockKind.math,
        rawContent: afterOpen.substring(0, endIdx).trim(),
        explicitTitle: explicitTitle,
      ),
      nextIdx: startIdx + 1,
    );
  }

  final collected = <String>[if (afterOpen.trim().isNotEmpty) afterOpen];
  var i = startIdx + 1;
  while (i < lines.length) {
    final line = lines[i];
    final closePos = line.indexOf(closeTok);
    if (closePos >= 0) {
      final beforeClose = line.substring(0, closePos).trim();
      if (beforeClose.isNotEmpty) collected.add(beforeClose);
      i += 1;
      break;
    }
    collected.add(line);
    i += 1;
  }
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.math,
      rawContent: collected.join('\n').trim(),
      explicitTitle: explicitTitle,
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseFencedCodeBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final openMatch = _kFenceOpenRe.firstMatch(lines[startIdx])!;
  final marker = openMatch.group(1)!;
  final fenceChar = marker[0];
  final fenceLen = marker.length;
  final info = (openMatch.group(2) ?? '').trim();
  final titleMatch = _kFenceTitleAttrRe.firstMatch(info);
  final nativeTitle = titleMatch?.group(1)?.trim() ?? titleMatch?.group(2)?.trim();
  final langPart = info.split(RegExp(r'\s+')).firstWhere((p) => p.isNotEmpty && !p.contains('='), orElse: () => '');

  final closeRe = RegExp('^\\s*${RegExp.escape(fenceChar)}{$fenceLen,}\\s*\$');
  final codeLines = <String>[];
  var i = startIdx + 1;
  while (i < lines.length) {
    if (closeRe.hasMatch(lines[i])) {
      i += 1;
      break;
    }
    codeLines.add(lines[i]);
    i += 1;
  }
  final content = codeLines.join('\n');
  final codeKind = _classifyCodeBlock(langPart, content);
  final highRisk = codeKind == StudioCodeBlockKind.command && _kHighRiskCmdRe.hasMatch(content);
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.code,
      rawContent: content,
      explicitTitle: explicitTitle,
      nativeTitle: (nativeTitle != null && nativeTitle.isNotEmpty) ? nativeTitle : null,
      language: langPart,
      codeKind: codeKind,
      isHighRiskCommand: highRisk,
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseDetailsBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final collected = <String>[];
  var i = startIdx;
  while (i < lines.length) {
    final line = lines[i];
    collected.add(line);
    i += 1;
    if (_kDetailsCloseRe.hasMatch(line)) break;
  }
  var joined = collected.join('\n');
  final openEnd = joined.indexOf('>');
  if (openEnd >= 0) joined = joined.substring(openEnd + 1);
  final closeMatch = _kDetailsCloseRe.firstMatch(joined);
  if (closeMatch != null) joined = joined.substring(0, closeMatch.start);

  String? nativeTitle;
  final summaryMatch = _kSummaryRe.firstMatch(joined);
  if (summaryMatch != null) {
    final rawSummary = (summaryMatch.group(1) ?? '').replaceAll(_kHtmlTagRe, '').trim();
    if (rawSummary.isNotEmpty) nativeTitle = rawSummary;
    joined = joined.replaceRange(summaryMatch.start, summaryMatch.end, '');
  }
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.details,
      rawContent: joined.trim(),
      explicitTitle: explicitTitle,
      nativeTitle: nativeTitle,
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseRawSvgBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final first = lines[startIdx];
  final collected = <String>[first];
  var i = startIdx + 1;
  if (!_kSvgBlockCloseRe.hasMatch(first) && !RegExp(r'^\s*<svg\b[^>]*/>\s*$', caseSensitive: false).hasMatch(first)) {
    while (i < lines.length) {
      collected.add(lines[i]);
      final done = _kSvgBlockCloseRe.hasMatch(lines[i]);
      i += 1;
      if (done) break;
    }
  }
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.code,
      codeKind: StudioCodeBlockKind.svg,
      language: 'svg',
      rawContent: collected.join('\n').trim(),
      explicitTitle: explicitTitle,
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseTableBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final rows = <String>[lines[startIdx], lines[startIdx + 1]];
  var i = startIdx + 2;
  while (i < lines.length && lines[i].trim().isNotEmpty && lines[i].contains('|')) {
    rows.add(lines[i]);
    i += 1;
  }
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.table,
      rawContent: rows.join('\n'),
      explicitTitle: explicitTitle,
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseQuoteOrAlertBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final bodyLines = <String>[];
  var i = startIdx;
  while (i < lines.length) {
    final m = _kQuoteLineRe.firstMatch(lines[i]);
    if (m == null) break;
    bodyLines.add(m.group(1) ?? '');
    i += 1;
  }
  if (bodyLines.isNotEmpty) {
    final alertMatch = _kAlertHeaderRe.firstMatch(bodyLines.first.trim());
    if (alertMatch != null) {
      final alertKind = _parseAlertKind(alertMatch.group(1)!);
      final sameLineTitle = (alertMatch.group(2) ?? '').trim();
      final rest = bodyLines.skip(1).join('\n').trim();
      return (
        block: StudioMarkdownBlock(
          kind: StudioMarkdownBlockKind.alert,
          rawContent: rest,
          explicitTitle: explicitTitle,
          nativeTitle: sameLineTitle.isNotEmpty ? sameLineTitle : null,
          alertKind: alertKind,
          previewSnippet: _makePreviewSnippet(sameLineTitle.isNotEmpty ? sameLineTitle : rest),
        ),
        nextIdx: i,
      );
    }
  }
  final content = bodyLines.join('\n').trim();
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.quote,
      rawContent: content,
      explicitTitle: explicitTitle,
      previewSnippet: _makePreviewSnippet(content),
    ),
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, StudioMarkdownTaskList taskList, int nextIdx}) _parseTaskListBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle,
) {
  final items = <StudioMarkdownTaskItem>[];
  final rawLines = <String>[];
  var i = startIdx;
  while (i < lines.length) {
    final line = lines[i];
    final taskMatch = _kTaskItemRe.firstMatch(line);
    if (taskMatch != null) {
      rawLines.add(line);
      items.add(
        StudioMarkdownTaskItem(
          checked: taskMatch.group(2)!.toLowerCase() == 'x',
          text: taskMatch.group(3)!.trim(),
        ),
      );
      i += 1;
      continue;
    }
    if (line.trim().isEmpty) break;
    if ((line.startsWith('  ') || line.startsWith('\t')) && items.isNotEmpty) {
      rawLines.add(line);
      final prev = items.removeLast();
      items.add(StudioMarkdownTaskItem(checked: prev.checked, text: '${prev.text}\n${line.trim()}'));
      i += 1;
      continue;
    }
    break;
  }
  final taskList = StudioMarkdownTaskList(items: items, title: explicitTitle ?? '');
  return (
    block: StudioMarkdownBlock(
      kind: StudioMarkdownBlockKind.taskList,
      rawContent: rawLines.join('\n'),
      explicitTitle: explicitTitle,
      taskList: taskList,
    ),
    taskList: taskList,
    nextIdx: i,
  );
}

({StudioMarkdownBlock block, int nextIdx}) _parseListBlock(
  List<String> lines,
  int startIdx,
  String? explicitTitle, {
  required bool ordered,
}) {
  final collected = <String>[];
  var i = startIdx;
  final itemRe = ordered ? _kOrderedItemRe : _kUnorderedItemRe;
  while (i < lines.length) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      // Allow a single blank line only if the next non-blank line continues the same list kind.
      if (i + 1 < lines.length && itemRe.hasMatch(lines[i + 1]) && !_kTaskItemRe.hasMatch(lines[i + 1])) {
        collected.add(line);
        i += 1;
        continue;
      }
      break;
    }
    if (_kTaskItemRe.hasMatch(line) && !ordered) break;
    final matchesSame = itemRe.hasMatch(line);
    final isIndented = line.startsWith('  ') || line.startsWith('\t');
    if (matchesSame || isIndented) {
      collected.add(line);
      i += 1;
      continue;
    }
    break;
  }
  return (
    block: StudioMarkdownBlock(
      kind: ordered ? StudioMarkdownBlockKind.orderedList : StudioMarkdownBlockKind.unorderedList,
      rawContent: collected.join('\n'),
      explicitTitle: explicitTitle,
    ),
    nextIdx: i,
  );
}

const List<String> _kThinkOpenTags = ['[think]', '<think>', '<thought>'];
const List<String> _kThinkCloseTags = ['[/think]', '</think>', '</thought>'];
final RegExp _kThinkFenceLineRe = RegExp(r'^\s*(`{3,}|~{3,})');

String? _matchThinkTagAt(String text, int pos, List<String> tags) {
  final ch = text[pos];
  if (ch != '[' && ch != '<') return null;
  for (final tag in tags) {
    if (text.length - pos < tag.length) continue;
    if (text.substring(pos, pos + tag.length).toLowerCase() == tag) return tag;
  }
  return null;
}

({String cleanContent, String? reasoning}) _extractInlineThinkFromMarkdown(String raw) {
  final lower = raw.toLowerCase();
  if (!lower.contains('think]') && !lower.contains('think>') && !lower.contains('thought>')) {
    return (cleanContent: raw, reasoning: null);
  }
  var inThink = false;
  var hadTag = false;
  var fenceChar = '';
  var fenceLen = 0;
  var atLineStart = true;

  final reasoningParts = <String>[];
  final contentBuf = StringBuffer();
  final thinkBuf = StringBuffer();

  void flushThink() {
    final trimmed = thinkBuf.toString().trim();
    if (trimmed.isNotEmpty) reasoningParts.add(trimmed);
    thinkBuf.clear();
  }

  var i = 0;
  while (i < raw.length) {
    if (!inThink) {
      if (atLineStart) {
        final nl = raw.indexOf('\n', i);
        final lineEnd = nl == -1 ? raw.length : nl;
        final line = raw.substring(i, lineEnd);
        final m = _kThinkFenceLineRe.firstMatch(line);
        if (m != null) {
          final marker = m.group(1)!;
          var toggled = false;
          if (fenceLen == 0) {
            fenceChar = marker[0];
            fenceLen = marker.length;
            toggled = true;
          } else if (marker[0] == fenceChar && marker.length >= fenceLen) {
            fenceChar = '';
            fenceLen = 0;
            toggled = true;
          }
          if (toggled) {
            contentBuf.write(nl == -1 ? line : '$line\n');
            i = nl == -1 ? raw.length : nl + 1;
            atLineStart = true;
            continue;
          }
        }
        atLineStart = false;
      }
      if (fenceLen == 0) {
        final openTag = _matchThinkTagAt(raw, i, _kThinkOpenTags);
        if (openTag != null) {
          hadTag = true;
          inThink = true;
          i += openTag.length;
          continue;
        }
        final closeTag = _matchThinkTagAt(raw, i, _kThinkCloseTags);
        if (closeTag != null) {
          hadTag = true;
          final prior = contentBuf.toString().trim();
          if (prior.isNotEmpty) reasoningParts.add(prior);
          contentBuf.clear();
          i += closeTag.length;
          atLineStart = i > 0 && raw[i - 1] == '\n';
          continue;
        }
      }
      final ch = raw[i];
      contentBuf.write(ch);
      if (ch == '\n') atLineStart = true;
      i += 1;
      continue;
    }

    final closeTag = _matchThinkTagAt(raw, i, _kThinkCloseTags);
    if (closeTag != null) {
      flushThink();
      inThink = false;
      i += closeTag.length;
      continue;
    }
    thinkBuf.write(raw[i]);
    i += 1;
  }

  if (inThink) flushThink();
  if (!hadTag) return (cleanContent: raw, reasoning: null);
  return (
    cleanContent: contentBuf.toString(),
    reasoning: reasoningParts.isNotEmpty ? reasoningParts.join('\n\n') : null,
  );
}

/// Parses raw Markdown into top-level blocks without eagerly parsing inner modal payloads.
StudioMarkdownDocument parseStudioMarkdownDocument(String raw) {
  if (raw.isEmpty) {
    return const StudioMarkdownDocument(blocks: [], taskLists: []);
  }
  final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final thinkSplit = _extractInlineThinkFromMarkdown(normalized);
  final lines = thinkSplit.cleanContent.split('\n');
  final blocks = <StudioMarkdownBlock>[
    if (thinkSplit.reasoning != null && thinkSplit.reasoning!.isNotEmpty)
      StudioMarkdownBlock(
        kind: StudioMarkdownBlockKind.thinking,
        rawContent: thinkSplit.reasoning!,
      ),
  ];
  final taskLists = <StudioMarkdownTaskList>[];
  final footnotes = <String, String>{};
  String? pendingTitle;

  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      i += 1;
      continue;
    }
    if (_kTitleCloseRe.hasMatch(line)) {
      pendingTitle = null;
      i += 1;
      continue;
    }
    final titleMatch = _kTitleDirectiveRe.firstMatch(line);
    if (titleMatch != null) {
      final candidate = _stripTitleQuotes(titleMatch.group(1) ?? titleMatch.group(2) ?? '');
      if (candidate.isEmpty) {
        i += 1;
        continue;
      }
      final scan = _scanTitleClosingBounds(lines, i);
      if (scan.closeIdx >= 0) {
        final innerRaw = lines.sublist(i + 1, scan.closeIdx).join('\n').trim();
        if (innerRaw.isNotEmpty) {
          final innerDoc = parseStudioMarkdownDocument(innerRaw);
          footnotes.addAll(innerDoc.footnotes);
          if (innerDoc.blocks.length == 1 &&
              (innerDoc.blocks.single.isCollapsible ||
                  innerDoc.blocks.single.kind == StudioMarkdownBlockKind.taskList)) {
            final titled = _withExplicitTitle(innerDoc.blocks.single, candidate);
            blocks.add(titled);
            if (titled.taskList != null) taskLists.add(titled.taskList!);
          } else {
            // `<title>` strictly names one element; unwrap multi-block or prose wrappers intact.
            blocks.addAll(innerDoc.blocks);
            taskLists.addAll(innerDoc.taskLists);
          }
        }
        pendingTitle = null;
        i = scan.closeIdx + 1;
        continue;
      }
      pendingTitle = candidate;
      i += 1;
      continue;
    }
    if (i == lines.length - 1 && _kIncompleteTitleRe.hasMatch(line)) {
      // Suppress incomplete trailing `<title=` tags during live streaming.
      break;
    }
    if (_kFenceOpenRe.hasMatch(line)) {
      final res = _parseFencedCodeBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kMathBlockOpenRe.hasMatch(line)) {
      final res = _parseMathBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kFootnoteDefRe.hasMatch(line)) {
      final res = _parseFootnoteDef(lines, i);
      footnotes[res.id] = res.body;
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kDetailsOpenRe.hasMatch(line)) {
      final res = _parseDetailsBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kSvgBlockOpenRe.hasMatch(line)) {
      final res = _parseRawSvgBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_isTableStart(lines, i)) {
      final res = _parseTableBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kHeadingRe.hasMatch(line)) {
      final m = _kHeadingRe.firstMatch(line)!;
      pendingTitle = null;
      blocks.add(
        StudioMarkdownBlock(
          kind: StudioMarkdownBlockKind.heading,
          headingLevel: m.group(1)!.length,
          rawContent: m.group(2)!.trim(),
        ),
      );
      i += 1;
      continue;
    }
    if (_kDividerRe.hasMatch(line)) {
      pendingTitle = null;
      blocks.add(const StudioMarkdownBlock(kind: StudioMarkdownBlockKind.divider, rawContent: ''));
      i += 1;
      continue;
    }
    if (_kQuoteLineRe.hasMatch(line)) {
      final res = _parseQuoteOrAlertBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kTaskItemRe.hasMatch(line)) {
      final res = _parseTaskListBlock(lines, i, pendingTitle);
      blocks.add(res.block);
      taskLists.add(res.taskList);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kOrderedItemRe.hasMatch(line)) {
      final res = _parseListBlock(lines, i, pendingTitle, ordered: true);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    if (_kUnorderedItemRe.hasMatch(line)) {
      final res = _parseListBlock(lines, i, pendingTitle, ordered: false);
      blocks.add(res.block);
      pendingTitle = null;
      i = res.nextIdx;
      continue;
    }
    final imgMatch = _kStandaloneImageRe.firstMatch(line);
    if (imgMatch != null) {
      final alt = (imgMatch.group(1) ?? '').trim();
      final url = (imgMatch.group(2) ?? '').trim();
      final titleAttr = (imgMatch.group(3) ?? '').trim();
      blocks.add(
        StudioMarkdownBlock(
          kind: StudioMarkdownBlockKind.image,
          rawContent: url,
          explicitTitle: pendingTitle,
          nativeTitle: titleAttr.isNotEmpty ? titleAttr : (alt.isNotEmpty ? alt : null),
          imageUrl: url,
          imageAlt: alt,
        ),
      );
      pendingTitle = null;
      i += 1;
      continue;
    }

    pendingTitle = null;
    final paraLines = <String>[];
    while (i < lines.length) {
      if (paraLines.isNotEmpty && _isBlockStarter(lines, i)) break;
      if (i == lines.length - 1 && _kIncompleteTitleRe.hasMatch(lines[i])) break;
      paraLines.add(lines[i]);
      i += 1;
    }
    final text = paraLines.join('\n').trim();
    if (text.isNotEmpty) {
      blocks.add(StudioMarkdownBlock(kind: StudioMarkdownBlockKind.paragraph, rawContent: text));
    }
  }
  return StudioMarkdownDocument(blocks: blocks, taskLists: taskLists, footnotes: footnotes);
}

final RegExp _kInlineTokenRe = RegExp(
  r'\\([\\`*_{}\[\]()#+\-.!~<>])'
  r'|<br\s*/?>'
  r'|<kbd>([\s\S]*?)</kbd>'
  r'|``([^`\n]+)``'
  r'|`([^`\n]+)`'
  r'|\\\(([^\n]+?)\\\)'
  r'|(?<!\\)\$\$(?!\s)([^\n]+?)(?<!\s)\$\$'
  r'|(?<!\\)\$(?!\s)([^$\n]+?)(?<!\s)\$(?!\d)'
  r'|\[\^([^\]\s]+)\]'
  r'''|!\[([^\]]*)\]\(([^)\s]+)(?:\s+["']([^"']*)["'])?\)'''
  r'''|\[([^\]]+)\]\(([^)\s]+)(?:\s+["'][^"']*["'])?\)'''
  r'|<(https?://[^>\s]+)>'
  r'|(?<![A-Za-z0-9/])(https?://[^\s<>()]+)'
  r'|\*\*\*([^*\n]+)\*\*\*'
  r'|\*\*([^*\n]+)\*\*'
  r'|__([^_\n]+)__'
  r'|~~([^~\n]+)~~'
  r'|\*([^*\n]+)\*'
  r'|(?<![A-Za-z0-9])_([^_\n]+)_(?![A-Za-z0-9])',
  caseSensitive: false,
);

bool _isLikelyCurrencySpan(String expr) {
  return RegExp(r'^\d').hasMatch(expr) &&
      expr.contains(' ') &&
      !RegExp(r'[=+\-*/^_\\<>]').hasMatch(expr);
}

String _trimTrailingUrlPunct(String url) {
  var end = url.length;
  while (end > 0) {
    final ch = url[end - 1];
    if ('.,;!?。，；！？）'.contains(ch)) {
      end -= 1;
    } else {
      break;
    }
  }
  return url.substring(0, end);
}

/// Parses inline font styling, code, `<kbd>`, math, footnote refs, links, autolinks, and inline images.
List<StudioInlineSpan> parseStudioInlineSpans(String text) {
  if (text.isEmpty) return const [];
  final spans = <StudioInlineSpan>[];
  var cursor = 0;

  void addPlain(String value) {
    if (value.isEmpty) return;
    if (spans.isNotEmpty && spans.last.kind == StudioInlineSpanKind.plain) {
      final prev = spans.removeLast();
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.plain, text: prev.text + value));
    } else {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.plain, text: value));
    }
  }

  for (final m in _kInlineTokenRe.allMatches(text)) {
    if (m.start > cursor) addPlain(text.substring(cursor, m.start));
    if (m.group(1) != null) {
      addPlain(m.group(1)!);
    } else if (m.group(0)!.toLowerCase().startsWith('<br')) {
      addPlain('\n');
    } else if (m.group(2) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.kbd, text: m.group(2)!.trim()));
    } else if (m.group(3) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.code, text: m.group(3)!));
    } else if (m.group(4) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.code, text: m.group(4)!));
    } else if (m.group(5) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.math, text: m.group(5)!.trim()));
    } else if (m.group(6) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.math, text: m.group(6)!.trim()));
    } else if (m.group(7) != null) {
      final expr = m.group(7)!;
      if (_isLikelyCurrencySpan(expr)) {
        addPlain(m.group(0)!);
      } else {
        spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.math, text: expr.trim()));
      }
    } else if (m.group(8) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.footnoteRef, text: m.group(8)!.trim()));
    } else if (m.group(10) != null) {
      final alt = (m.group(9) ?? '').trim();
      final url = m.group(10)!.trim();
      final title = (m.group(11) ?? '').trim();
      spans.add(
        StudioInlineSpan(
          kind: StudioInlineSpanKind.image,
          text: title.isNotEmpty ? title : alt,
          url: url,
          alt: alt,
        ),
      );
    } else if (m.group(12) != null && m.group(13) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.link, text: m.group(12)!, url: m.group(13)!.trim()));
    } else if (m.group(14) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.link, text: m.group(14)!, url: m.group(14)!));
    } else if (m.group(15) != null) {
      final rawUrl = m.group(15)!;
      final cleanUrl = _trimTrailingUrlPunct(rawUrl);
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.link, text: cleanUrl, url: cleanUrl));
      if (cleanUrl.length < rawUrl.length) addPlain(rawUrl.substring(cleanUrl.length));
    } else if (m.group(16) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.boldItalic, text: m.group(16)!));
    } else if (m.group(17) != null || m.group(18) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.bold, text: m.group(17) ?? m.group(18)!));
    } else if (m.group(19) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.strikethrough, text: m.group(19)!));
    } else if (m.group(20) != null || m.group(21) != null) {
      spans.add(StudioInlineSpan(kind: StudioInlineSpanKind.italic, text: m.group(20) ?? m.group(21)!));
    }
    cursor = m.end;
  }
  if (cursor < text.length) addPlain(text.substring(cursor));
  return spans;
}

const Map<String, String> _kCodeLangDisplayNames = {
  'ts': 'TypeScript',
  'tsx': 'TSX',
  'typescript': 'TypeScript',
  'js': 'JavaScript',
  'jsx': 'JSX',
  'javascript': 'JavaScript',
  'py': 'Python',
  'python': 'Python',
  'dart': 'Dart',
  'html': 'HTML',
  'css': 'CSS',
  'scss': 'SCSS',
  'sql': 'SQL',
  'rs': 'Rust',
  'rust': 'Rust',
  'go': 'Go',
  'cpp': 'C++',
  'c++': 'C++',
  'cs': 'C#',
  'csharp': 'C#',
  'java': 'Java',
  'kt': 'Kotlin',
  'kotlin': 'Kotlin',
  'swift': 'Swift',
  'rb': 'Ruby',
  'ruby': 'Ruby',
  'php': 'PHP',
  'md': 'Markdown',
  'markdown': 'Markdown',
  'xml': 'XML',
};

/// Returns a clean user-facing display name for a code fence language identifier.
String formatStudioCodeLanguageLabel(String language) {
  final trimmed = language.trim();
  if (trimmed.isEmpty) return '';
  final mapped = _kCodeLangDisplayNames[trimmed.toLowerCase()];
  if (mapped != null) return mapped;
  return trimmed.length == 1
      ? trimmed.toUpperCase()
      : '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
}

List<String> _splitTableRow(String rawLine) {
  var line = rawLine.trim();
  if (line.startsWith('|')) line = line.substring(1);
  if (line.endsWith('|') && !line.endsWith(r'\|')) line = line.substring(0, line.length - 1);
  final cells = <String>[];
  final buf = StringBuffer();
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '\\' && i + 1 < line.length && line[i + 1] == '|') {
      buf.write('|');
      i += 1;
      continue;
    }
    if (ch == '|') {
      cells.add(buf.toString().trim());
      buf.clear();
      continue;
    }
    buf.write(ch);
  }
  cells.add(buf.toString().trim());
  return cells;
}

StudioTableAlign _parseAlignCell(String cell) {
  final c = cell.trim();
  final left = c.startsWith(':');
  final right = c.endsWith(':');
  if (left && right) return StudioTableAlign.center;
  if (right) return StudioTableAlign.right;
  return StudioTableAlign.left;
}

/// Lazily parses a GFM pipe table when its modal viewer opens.
StudioTableData parseStudioMarkdownTable(String raw) {
  final lines = raw.split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.length < 2) {
    return const StudioTableData(headers: [], alignments: [], rows: []);
  }
  final headers = _splitTableRow(lines[0]);
  final alignCells = _splitTableRow(lines[1]);
  final alignments = List.generate(
    headers.length,
    (idx) => idx < alignCells.length ? _parseAlignCell(alignCells[idx]) : StudioTableAlign.left,
  );
  final rows = <List<String>>[];
  for (var i = 2; i < lines.length; i++) {
    final parsed = _splitTableRow(lines[i]);
    if (parsed.length < headers.length) {
      rows.add([...parsed, ...List.filled(headers.length - parsed.length, '')]);
    } else if (parsed.length > headers.length) {
      rows.add(parsed.sublist(0, headers.length));
    } else {
      rows.add(parsed);
    }
  }
  return StudioTableData(headers: headers, alignments: alignments, rows: rows);
}

/// Lazily parses unified diff content when its modal viewer opens.
StudioDiffData parseStudioMarkdownDiff(String raw) {
  final lines = <StudioDiffLine>[];
  var added = 0;
  var removed = 0;
  for (final line in raw.split('\n')) {
    if (line.startsWith('+++') || line.startsWith('---') || line.startsWith('diff ') || line.startsWith('index ')) {
      lines.add(StudioDiffLine(kind: StudioDiffLineKind.fileHeader, text: line));
    } else if (line.startsWith('@@')) {
      lines.add(StudioDiffLine(kind: StudioDiffLineKind.hunk, text: line));
    } else if (line.startsWith('+')) {
      added += 1;
      lines.add(StudioDiffLine(kind: StudioDiffLineKind.added, text: line.substring(1)));
    } else if (line.startsWith('-')) {
      removed += 1;
      lines.add(StudioDiffLine(kind: StudioDiffLineKind.removed, text: line.substring(1)));
    } else {
      lines.add(
        StudioDiffLine(
          kind: StudioDiffLineKind.context,
          text: line.startsWith(' ') ? line.substring(1) : line,
        ),
      );
    }
  }
  return StudioDiffData(lines: lines, addedCount: added, removedCount: removed);
}

void _flattenJsonValue(String key, dynamic value, int depth, List<StudioConfigEntry> out) {
  final secret = key.isNotEmpty && _kSecretKeyRe.hasMatch(key);
  if (value is Map) {
    if (key.isNotEmpty) {
      out.add(
        StudioConfigEntry(
          depth: depth,
          key: key,
          value: '{${value.length}}',
          kind: StudioConfigValueKind.section,
        ),
      );
    }
    final nextDepth = key.isEmpty ? depth : depth + 1;
    value.forEach((k, v) => _flattenJsonValue(k.toString(), v, nextDepth, out));
  } else if (value is List) {
    if (key.isNotEmpty) {
      out.add(
        StudioConfigEntry(
          depth: depth,
          key: key,
          value: '[${value.length}]',
          kind: StudioConfigValueKind.section,
        ),
      );
    }
    final nextDepth = key.isEmpty ? depth : depth + 1;
    for (var i = 0; i < value.length; i++) {
      _flattenJsonValue('[$i]', value[i], nextDepth, out);
    }
  } else if (value is bool) {
    out.add(StudioConfigEntry(depth: depth, key: key, value: value.toString(), kind: StudioConfigValueKind.boolValue, isSecretKey: secret));
  } else if (value is num) {
    out.add(StudioConfigEntry(depth: depth, key: key, value: value.toString(), kind: StudioConfigValueKind.number, isSecretKey: secret));
  } else if (value == null) {
    out.add(StudioConfigEntry(depth: depth, key: key, value: 'null', kind: StudioConfigValueKind.nullValue, isSecretKey: secret));
  } else {
    out.add(StudioConfigEntry(depth: depth, key: key, value: value.toString(), kind: StudioConfigValueKind.string, isSecretKey: secret));
  }
}

StudioConfigValueKind _inferScalarKind(String val) {
  final lower = val.toLowerCase();
  if (lower == 'true' || lower == 'false') return StudioConfigValueKind.boolValue;
  if (lower == 'null' || lower == '~') return StudioConfigValueKind.nullValue;
  if (num.tryParse(val) != null) return StudioConfigValueKind.number;
  return StudioConfigValueKind.string;
}

/// Lazily parses JSON, YAML, TOML, or ENV config text into typed key-value rows.
List<StudioConfigEntry> parseStudioStructuredConfig(String raw, String language) {
  final norm = language.trim().toLowerCase();
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];
  if (norm == 'json' || norm == 'jsonc' || trimmed.startsWith('{') || trimmed.startsWith('[')) {
    try {
      final decoded = jsonDecode(trimmed);
      final out = <StudioConfigEntry>[];
      _flattenJsonValue('', decoded, 0, out);
      if (out.isNotEmpty) return out;
    } catch (_) {
      // Fall through to line-based parser when JSON is incomplete or contains comments.
    }
  }
  final out = <StudioConfigEntry>[];
  for (final rawLine in raw.split('\n')) {
    final t = rawLine.trim();
    if (t.isEmpty || t.startsWith('#') || t.startsWith('//')) continue;
    final leadingSpaces = rawLine.length - rawLine.trimLeft().length;
    final depth = leadingSpaces ~/ 2;
    if (t.startsWith('[') && t.endsWith(']')) {
      out.add(StudioConfigEntry(depth: 0, key: t.substring(1, t.length - 1).trim(), value: '', kind: StudioConfigValueKind.section));
      continue;
    }
    final sepIdx = (norm == 'env' || norm == 'dotenv' || norm == 'ini' || norm == 'toml')
        ? t.indexOf('=')
        : (t.contains(':') ? t.indexOf(':') : t.indexOf('='));
    if (sepIdx <= 0) continue;
    final key = t.substring(0, sepIdx).trim();
    final val = t.substring(sepIdx + 1).trim();
    if (val.isEmpty) {
      out.add(StudioConfigEntry(depth: depth, key: key, value: '', kind: StudioConfigValueKind.section));
    } else {
      out.add(
        StudioConfigEntry(
          depth: depth,
          key: key,
          value: _stripTitleQuotes(val),
          kind: _inferScalarKind(_stripTitleQuotes(val)),
          isSecretKey: _kSecretKeyRe.hasMatch(key),
        ),
      );
    }
  }
  return out;
}

/// Lazily parses ASCII/Unicode directory tree text into structured nodes.
List<StudioTreeNode> parseStudioDirectoryTree(String raw) {
  final lines = raw.split('\n').where((l) => l.trim().isNotEmpty).toList();
  final nodes = <StudioTreeNode>[];
  for (final line in lines) {
    final branchMatch = RegExp(r'^([│|\s]*)(?:├──|└──|├─|└─)\s*(.*)$').firstMatch(line);
    var depth = 0;
    var rest = line.trim();
    if (branchMatch != null) {
      final prefix = branchMatch.group(1) ?? '';
      depth = (prefix.replaceAll('│', ' ').replaceAll('|', ' ').length ~/ 4) + 1;
      rest = (branchMatch.group(2) ?? '').trim();
    }
    var comment = '';
    final commentIdx = rest.indexOf('  #');
    if (commentIdx >= 0) {
      comment = rest.substring(commentIdx + 3).trim();
      rest = rest.substring(0, commentIdx).trim();
    } else {
      final hashIdx = rest.indexOf(' # ');
      if (hashIdx >= 0) {
        comment = rest.substring(hashIdx + 3).trim();
        rest = rest.substring(0, hashIdx).trim();
      }
    }
    if (rest.isEmpty) continue;
    final isFolder = rest.endsWith('/');
    nodes.add(StudioTreeNode(depth: depth, name: rest, isFolder: isFolder, comment: comment));
  }
  // Any node whose next node has greater depth is a folder even without trailing '/'.
  for (var i = 0; i < nodes.length - 1; i++) {
    if (!nodes[i].isFolder && nodes[i + 1].depth > nodes[i].depth) {
      nodes[i] = StudioTreeNode(
        depth: nodes[i].depth,
        name: nodes[i].name,
        isFolder: true,
        comment: nodes[i].comment,
      );
    }
  }
  return nodes;
}

/// Lazily parses ordered or unordered list items with nesting depth.
List<StudioListItem> parseStudioMarkdownListItems(String raw, {required bool ordered}) {
  final re = ordered ? _kOrderedItemRe : _kUnorderedItemRe;
  final items = <StudioListItem>[];
  for (final line in raw.split('\n')) {
    if (line.trim().isEmpty) continue;
    final m = re.firstMatch(line);
    if (m != null) {
      final indent = (m.group(1) ?? '').replaceAll('\t', '  ').length;
      items.add(
        StudioListItem(
          depth: indent ~/ 2,
          marker: m.group(2)!,
          text: m.group(3)!.trim(),
        ),
      );
    } else if (items.isNotEmpty) {
      final prev = items.removeLast();
      items.add(StudioListItem(depth: prev.depth, marker: prev.marker, text: '${prev.text}\n${line.trim()}'));
    }
  }
  return items;
}

/// One inline diff segment marked as changed or unchanged between paired red/green lines.
class StudioDiffSpan {
  const StudioDiffSpan({required this.text, required this.changed});

  final String text;
  final bool changed;
}

/// Computes rune-safe common prefix/suffix to highlight exact changed substrings on paired diff lines.
({List<StudioDiffSpan> removed, List<StudioDiffSpan> added}) computeStudioDiffWordHighlight(
  String oldLine,
  String newLine,
) {
  final oldRunes = oldLine.runes.toList();
  final newRunes = newLine.runes.toList();
  final minLen = oldRunes.length < newRunes.length ? oldRunes.length : newRunes.length;
  var prefix = 0;
  while (prefix < minLen && oldRunes[prefix] == newRunes[prefix]) {
    prefix += 1;
  }
  var suffix = 0;
  while (suffix < (minLen - prefix) &&
      oldRunes[oldRunes.length - 1 - suffix] == newRunes[newRunes.length - 1 - suffix]) {
    suffix += 1;
  }
  if (prefix == 0 && suffix == 0) {
    return (
      removed: [StudioDiffSpan(text: oldLine, changed: true)],
      added: [StudioDiffSpan(text: newLine, changed: true)],
    );
  }
  List<StudioDiffSpan> buildSpans(List<int> runes) {
    final out = <StudioDiffSpan>[];
    if (prefix > 0) {
      out.add(StudioDiffSpan(text: String.fromCharCodes(runes.sublist(0, prefix)), changed: false));
    }
    final midEnd = runes.length - suffix;
    if (midEnd > prefix) {
      out.add(StudioDiffSpan(text: String.fromCharCodes(runes.sublist(prefix, midEnd)), changed: true));
    }
    if (suffix > 0) {
      out.add(StudioDiffSpan(text: String.fromCharCodes(runes.sublist(midEnd)), changed: false));
    }
    return out.isEmpty ? [const StudioDiffSpan(text: '', changed: false)] : out;
  }

  return (removed: buildSpans(oldRunes), added: buildSpans(newRunes));
}

final RegExp _kFilenameLikeRe = RegExp(r'^(?:\.[A-Za-z0-9_-]+|[A-Za-z0-9_.-]+\.[A-Za-z0-9]{1,8})$');

/// Suggests a default filename for saving a structured config block.
String suggestStudioConfigFilename(String? title, String language) {
  final candidate = (title ?? '').trim().replaceAll(RegExp(r'\s+'), '');
  if (candidate.isNotEmpty && _kFilenameLikeRe.hasMatch(candidate)) {
    return candidate;
  }
  return switch (language.trim().toLowerCase()) {
    'json' || 'jsonc' => 'config.json',
    'yaml' || 'yml' => 'config.yaml',
    'toml' => 'config.toml',
    'env' || 'dotenv' => '.env',
    'ini' => 'config.ini',
    _ => 'config.txt',
  };
}

dynamic _coerceConfigValue(StudioConfigEntry entry) {
  return switch (entry.kind) {
    StudioConfigValueKind.boolValue => entry.value.trim().toLowerCase() == 'true',
    StudioConfigValueKind.number => num.tryParse(entry.value.trim()) ?? entry.value,
    StudioConfigValueKind.nullValue => null,
    StudioConfigValueKind.string || StudioConfigValueKind.section => entry.value,
  };
}

bool _isListIndexKey(String key) => RegExp(r'^\[\d+\]$').hasMatch(key);

String _formatScalarYamlToml(StudioConfigEntry entry, {required bool toml}) {
  if (entry.kind == StudioConfigValueKind.boolValue ||
      entry.kind == StudioConfigValueKind.number ||
      entry.kind == StudioConfigValueKind.nullValue) {
    final v = entry.value.trim();
    if (entry.kind == StudioConfigValueKind.nullValue && toml) return '""';
    return v;
  }
  final s = entry.value;
  final needsQuote = toml ||
      s.isEmpty ||
      s.contains(':') ||
      s.contains('#') ||
      s.contains('\n') ||
      s.startsWith(' ') ||
      s.endsWith(' ') ||
      num.tryParse(s) != null ||
      s == 'true' ||
      s == 'false';
  if (!needsQuote) return s;
  return jsonEncode(s);
}

/// Serializes edited config entries back into their target format, or returns [originalRaw] verbatim if unmodified.
String serializeStudioConfigEntries(
  List<StudioConfigEntry> entries,
  String language,
  String originalRaw, {
  required bool modified,
}) {
  if (!modified) return originalRaw;
  final norm = language.trim().toLowerCase();
  if (norm == 'json' || norm == 'jsonc') {
    final rootIsArray = entries.isNotEmpty && _isListIndexKey(entries.first.key) && entries.first.depth == 0;
    final dynamic root = rootIsArray ? <dynamic>[] : <String, dynamic>{};
    final stack = <({int depth, dynamic container})>[(depth: -1, container: root)];
    for (final e in entries) {
      while (stack.length > 1 && stack.last.depth >= e.depth) {
        stack.removeLast();
      }
      final parent = stack.last.container;
      final isSection = e.kind == StudioConfigValueKind.section;
      if (isSection) {
        final dynamic child = e.value.startsWith('[') ? <dynamic>[] : <String, dynamic>{};
        if (parent is List) {
          parent.add(child);
        } else if (parent is Map<String, dynamic>) {
          parent[e.key] = child;
        }
        stack.add((depth: e.depth, container: child));
      } else {
        final val = _coerceConfigValue(e);
        if (parent is List) {
          parent.add(val);
        } else if (parent is Map<String, dynamic>) {
          parent[e.key] = val;
        }
      }
    }
    return '${const JsonEncoder.withIndent('  ').convert(root)}\n';
  }
  if (norm == 'env' || norm == 'dotenv' || norm == 'ini') {
    final out = <String>[];
    for (final e in entries) {
      if (e.kind == StudioConfigValueKind.section) {
        if (norm == 'ini') out.add('[${e.key}]');
        continue;
      }
      final v = e.value;
      final formatted = (v.contains(' ') || v.contains('#') || v.contains('=')) ? jsonEncode(v) : v;
      out.add('${e.key}=$formatted');
    }
    return '${out.join('\n')}\n';
  }
  if (norm == 'toml') {
    final out = <String>[];
    for (final e in entries) {
      if (e.kind == StudioConfigValueKind.section) {
        if (out.isNotEmpty) out.add('');
        out.add('[${e.key}]');
      } else {
        out.add('${e.key} = ${_formatScalarYamlToml(e, toml: true)}');
      }
    }
    return '${out.join('\n')}\n';
  }
  // YAML / generic indented key-value fallback.
  final out = <String>[];
  for (final e in entries) {
    final indent = '  ' * e.depth;
    if (e.kind == StudioConfigValueKind.section) {
      out.add('$indent${e.key}:');
    } else {
      out.add('$indent${e.key}: ${_formatScalarYamlToml(e, toml: false)}');
    }
  }
  return '${out.join('\n')}\n';
}

/// Strips lightweight inline Markdown delimiters for plain summaries, TSV, and CSV export.
String stripStudioInlineMarkers(String text) {
  return parseStudioInlineSpans(text).map((s) => s.kind == StudioInlineSpanKind.image ? s.alt : s.text).join('').trim();
}

/// Serializes a parsed table as tab-separated values suitable for pasting into spreadsheets.
String serializeStudioTableTsv(StudioTableData data) {
  String clean(String cell) => stripStudioInlineMarkers(cell).replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  final lines = <String>[
    data.headers.map(clean).join('\t'),
    for (final row in data.rows) row.map(clean).join('\t'),
  ];
  return lines.join('\n');
}

String _csvQuote(String raw) {
  final cleaned = stripStudioInlineMarkers(raw);
  if (cleaned.contains(',') || cleaned.contains('"') || cleaned.contains('\n') || cleaned.contains('\r')) {
    return '"${cleaned.replaceAll('"', '""')}"';
  }
  return cleaned;
}

/// Serializes a parsed table as UTF-8 BOM CSV so Excel opens CJK text cleanly.
String serializeStudioTableCsv(StudioTableData data) {
  final lines = <String>[
    data.headers.map(_csvQuote).join(','),
    for (final row in data.rows) row.map(_csvQuote).join(','),
  ];
  return '\uFEFF${lines.join('\r\n')}\r\n';
}

final RegExp _kTitledListItemRe = RegExp(r'^\*\*([^*\n]+)\*\*\s*(?:：|:|—|-)\s*([\s\S]+)$');

/// Splits a `**Title**: Description` bullet into prominent title and body text.
({String title, String body}) splitStudioTitledListItem(String text) {
  final trimmed = text.trim();
  final m = _kTitledListItemRe.firstMatch(trimmed);
  if (m == null) return (title: '', body: trimmed);
  return (title: m.group(1)!.trim(), body: m.group(2)!.trim());
}

/// Lexical token kinds for offline lightweight code syntax highlighting.
enum StudioCodeTokenKind { plain, comment, keyword, string, number }

/// One syntax-highlighted token emitted by [tokenizeStudioCodeLine].
class StudioCodeToken {
  const StudioCodeToken({required this.kind, required this.text});

  final StudioCodeTokenKind kind;
  final String text;
}

const Set<String> _kCodeKeywords = {
  'abstract', 'as', 'async', 'await', 'bool', 'break', 'case', 'catch', 'class', 'const',
  'continue', 'def', 'default', 'do', 'double', 'elif', 'else', 'enum', 'export', 'extends',
  'false', 'final', 'finally', 'fn', 'for', 'from', 'func', 'function', 'go', 'if', 'impl',
  'implements', 'import', 'in', 'int', 'interface', 'is', 'late', 'let', 'match', 'module',
  'new', 'none', 'null', 'nil', 'override', 'package', 'private', 'protected', 'pub', 'public',
  'readonly', 'required', 'return', 'select', 'static', 'struct', 'super', 'switch', 'this',
  'throw', 'true', 'try', 'type', 'typedef', 'typeof', 'undefined', 'use', 'var', 'void',
  'while', 'with', 'yield', 'where', 'create', 'table', 'insert', 'update', 'delete',
};

const Set<String> _kHashCommentLangs = {
  'py', 'python', 'rb', 'ruby', 'sh', 'bash', 'zsh', 'shell', 'yaml', 'yml', 'toml', 'env', 'dotenv', 'ini', 'perl', 'r',
};
const Set<String> _kDashCommentLangs = {'sql', 'lua', 'haskell', 'hs'};

final RegExp _kCodeTokenRe = RegExp(
  r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`|\b0[xX][0-9A-Fa-f]+\b|\b\d+(?:\.\d+)?\b|\b[A-Za-z_][A-Za-z0-9_]*\b''',
);

/// Performs fast single-line lexical tokenization for offline code highlighting.
List<StudioCodeToken> tokenizeStudioCodeLine(String line, String language) {
  if (line.isEmpty) return const [];
  final norm = language.trim().toLowerCase();
  final useHash = _kHashCommentLangs.contains(norm);
  final useDash = _kDashCommentLangs.contains(norm);

  // Locate line comment outside quotes.
  var commentIdx = -1;
  String? inQuote;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (inQuote != null) {
      if (ch == '\\') {
        i += 1;
      } else if (ch == inQuote) {
        inQuote = null;
      }
      continue;
    }
    if (ch == '"' || ch == "'" || ch == '`') {
      inQuote = ch;
      continue;
    }
    if (useHash && ch == '#') {
      commentIdx = i;
      break;
    }
    if (useDash && ch == '-' && i + 1 < line.length && line[i + 1] == '-') {
      commentIdx = i;
      break;
    }
    if (!useHash && !useDash && ch == '/' && i + 1 < line.length && line[i + 1] == '/') {
      commentIdx = i;
      break;
    }
    if ((norm == 'html' || norm == 'xml' || norm == 'svg') &&
        ch == '<' &&
        line.startsWith('<!--', i)) {
      commentIdx = i;
      break;
    }
  }

  final codePart = commentIdx >= 0 ? line.substring(0, commentIdx) : line;
  final commentPart = commentIdx >= 0 ? line.substring(commentIdx) : '';
  final tokens = <StudioCodeToken>[];
  var cursor = 0;
  for (final m in _kCodeTokenRe.allMatches(codePart)) {
    if (m.start > cursor) {
      tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.plain, text: codePart.substring(cursor, m.start)));
    }
    final lexeme = m.group(0)!;
    final first = lexeme[0];
    if (first == '"' || first == "'" || first == '`') {
      tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.string, text: lexeme));
    } else if (first.codeUnitAt(0) >= 48 && first.codeUnitAt(0) <= 57) {
      tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.number, text: lexeme));
    } else if (_kCodeKeywords.contains(lexeme) || _kCodeKeywords.contains(lexeme.toLowerCase())) {
      tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.keyword, text: lexeme));
    } else {
      tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.plain, text: lexeme));
    }
    cursor = m.end;
  }
  if (cursor < codePart.length) {
    tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.plain, text: codePart.substring(cursor)));
  }
  if (commentPart.isNotEmpty) {
    tokens.add(StudioCodeToken(kind: StudioCodeTokenKind.comment, text: commentPart));
  }
  return tokens;
}
