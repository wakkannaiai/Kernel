import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_buttons.dart';
import 'studio_feedback.dart';
import 'studio_form_inputs.dart';
import 'studio_markdown_math_view.dart';
import 'studio_markdown_parser.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';
import 'studio_toggles.dart';

/// Builder callback allowing app layers to supply SVG rendering without coupling UI kit to `flutter_svg`.
typedef StudioMarkdownSvgBuilder = Widget Function(BuildContext context, String svgSource);

/// Callback injecting recursive Markdown rendering into `<details>` / callout modals without import cycles.
typedef StudioMarkdownContentBuilder = Widget Function(BuildContext context, String markdownText);

/// Callback triggered when the user saves/exports a config file, CSV table, or SVG graphic.
typedef StudioMarkdownSaveFile = void Function(String filename, String content, {String mimeType});

/// Localized UI strings and prompt builders consumed by `StudioMarkdown` chips and modal viewers.
class StudioMarkdownLabels {
  const StudioMarkdownLabels({
    this.codeBlock = '代码块',
    this.diffBlock = '代码改动',
    this.commandBlock = '终端命令',
    this.configBlock = '配置数据',
    this.treeBlock = '树状结构',
    this.svgBlock = '矢量图',
    this.mermaidBlock = '流程示意图',
    this.tableBlock = '表格',
    this.orderedListBlock = '步骤列表',
    this.unorderedListBlock = '列表',
    this.detailsBlock = '折叠内容',
    this.imageBlock = '图片',
    this.quoteBlock = '引用',
    this.taskListBlock = '任务清单',
    this.thinkingBlock = '思考',
    this.mathBlock = '公式',
    this.footnoteLabel = '脚注',
    this.typedCodeBlock = _defaultTypedCodeBlock,
    this.footnoteTitle = _defaultFootnoteTitle,
    this.alertNote = '说明',
    this.alertTip = '建议',
    this.alertImportant = '重要',
    this.alertWarning = '注意',
    this.alertCaution = '警告',
    this.close = '关闭',
    this.copy = '复制',
    this.copied = '已复制',
    this.visualView = '结构视图',
    this.sourceView = '源码',
    this.highRiskCommandWarning = '此命令可能修改或删除文件，执行前请仔细确认',
    this.imageLoadFailed = '无法加载图片',
    this.revealSecrets = '显示敏感值',
    this.hideSecrets = '隐藏敏感值',
    this.copyUrl = '复制链接',
    this.explainTooltip = '解释',
    this.runCommandTooltip = '运行',
    this.saveAsFile = '另存为文件',
    this.saveFile = '保存文件',
    this.saved = '已保存',
    this.back = '返回',
    this.filenameLabel = '文件名',
    this.exportCsv = '导出 CSV',
    this.saveSvg = '保存 SVG',
    this.zoomIn = '放大',
    this.zoomOut = '缩小',
    this.zoomReset = '重置缩放',
    this.enabled = '启用',
    this.disabled = '关闭',
    this.currentStep = '当前',
    this.allCompleted = '已完成',
    this.completedProgress = _defaultCompletedProgress,
    this.explainBlockPrompt = _defaultExplainBlockPrompt,
    this.explainItemPrompt = _defaultExplainItemPrompt,
    this.runCommandPrompt = _defaultRunCommandPrompt,
    this.summarizeTablePrompt = _defaultSummarizeTablePrompt,
    this.explainAlertPrompt = _defaultExplainAlertPrompt,
    this.explainVisualPrompt = _defaultExplainVisualPrompt,
    this.explainMathPrompt = _defaultExplainMathPrompt,
  });

  final String codeBlock;
  final String diffBlock;
  final String commandBlock;
  final String configBlock;
  final String treeBlock;
  final String svgBlock;
  final String mermaidBlock;
  final String tableBlock;
  final String orderedListBlock;
  final String unorderedListBlock;
  final String detailsBlock;
  final String imageBlock;
  final String quoteBlock;
  final String taskListBlock;
  final String thinkingBlock;
  final String mathBlock;
  final String footnoteLabel;
  final String Function(String lang) typedCodeBlock;
  final String Function(String id) footnoteTitle;
  final String alertNote;
  final String alertTip;
  final String alertImportant;
  final String alertWarning;
  final String alertCaution;
  final String close;
  final String copy;
  final String copied;
  final String visualView;
  final String sourceView;
  final String highRiskCommandWarning;
  final String imageLoadFailed;
  final String revealSecrets;
  final String hideSecrets;
  final String copyUrl;
  final String explainTooltip;
  final String runCommandTooltip;
  final String saveAsFile;
  final String saveFile;
  final String saved;
  final String back;
  final String filenameLabel;
  final String exportCsv;
  final String saveSvg;
  final String zoomIn;
  final String zoomOut;
  final String zoomReset;
  final String enabled;
  final String disabled;
  final String currentStep;
  final String allCompleted;
  final String Function(int done, int total) completedProgress;
  final String Function(String kindLabel, String content) explainBlockPrompt;
  final String Function(String itemText) explainItemPrompt;
  final String Function(String command, {required bool highRisk}) runCommandPrompt;
  final String Function(String content) summarizeTablePrompt;
  final String Function(String content) explainAlertPrompt;
  final String Function(String title) explainVisualPrompt;
  final String Function(String latex) explainMathPrompt;

  static String _defaultTypedCodeBlock(String lang) => '$lang 代码';
  static String _defaultFootnoteTitle(String id) => '脚注 [$id]';
  static String _defaultExplainMathPrompt(String latex) =>
      '请用通俗易懂的语言解释这个公式中每个符号的含义和用途：\n$latex';

  static String _defaultCompletedProgress(int done, int total) => '已完成 $done / $total';
  static String _defaultExplainBlockPrompt(String kindLabel, String content) =>
      '请用通俗易懂的语言解释这段$kindLabel的含义和作用：\n$content';
  static String _defaultExplainItemPrompt(String itemText) =>
      '请用通俗易懂的语言具体解释这一点：$itemText';
  static String _defaultRunCommandPrompt(String command, {required bool highRisk}) => highRisk
      ? '请先评估风险再帮我在沙箱中运行以下命令：\n$command'
      : '请帮我在沙箱中运行以下命令并说明结果：\n$command';
  static String _defaultSummarizeTablePrompt(String content) =>
      '请用通俗易懂的语言总结这张表格的核心结论：\n$content';
  static String _defaultExplainAlertPrompt(String content) =>
      '请用通俗易懂的语言解释这条提醒对我有什么影响、我该怎么办：\n$content';
  static String _defaultExplainVisualPrompt(String title) =>
      '请用通俗易懂的语言解释这张图「$title」表达的内容。';

  String alertTitle(StudioAlertKind kind) => switch (kind) {
        StudioAlertKind.note => alertNote,
        StudioAlertKind.tip => alertTip,
        StudioAlertKind.important => alertImportant,
        StudioAlertKind.warning => alertWarning,
        StudioAlertKind.caution => alertCaution,
      };
}

/// Compact icon-only `?` button used uniformly to fill explanation prompts into the composer.
class StudioMarkdownHelpButton extends StatelessWidget {
  const StudioMarkdownHelpButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.compact = false,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final iconSize = compact ? 13.0 : 15.0;
    final pad = compact ? 4.0 : 7.0;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: HoverButton(
          onPressed: onPressed,
          builder: (_, states) {
            final hovered = states.contains(WidgetState.hovered);
            return Container(
              padding: EdgeInsets.all(pad),
              decoration: BoxDecoration(
                color: hovered ? p.accent.withValues(alpha: p.isDark ? 0.22 : 0.12) : (compact ? null : p.surface),
                borderRadius: BorderRadius.circular(6),
                border: compact && !hovered
                    ? null
                    : Border.all(color: hovered ? p.accent.withValues(alpha: 0.65) : p.border),
              ),
              child: Icon(
                LucideIcons.circleHelp,
                size: iconSize,
                color: hovered ? p.accent : p.inkSecondary,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Icon-only or labeled copy button with transient check-mark confirmation.
class StudioMarkdownCopyButton extends StatefulWidget {
  const StudioMarkdownCopyButton({
    super.key,
    required this.payload,
    required this.label,
    required this.copiedLabel,
    this.compact = false,
  });

  final String payload;
  final String label;
  final String copiedLabel;
  final bool compact;

  @override
  State<StudioMarkdownCopyButton> createState() => _StudioMarkdownCopyButtonState();
}

class _StudioMarkdownCopyButtonState extends State<StudioMarkdownCopyButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.payload));
    if (!mounted) return;
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    if (widget.compact) {
      return Tooltip(
        message: _copied ? widget.copiedLabel : widget.label,
        child: HoverButton(
          onPressed: _copy,
          builder: (_, states) => Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: states.contains(WidgetState.hovered) ? p.accent.withValues(alpha: 0.12) : null,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(
              _copied ? LucideIcons.check : LucideIcons.copy,
              size: 13,
              color: _copied ? p.positive : p.inkSecondary,
            ),
          ),
        ),
      );
    }
    return StudioButton(
      onPressed: _copy,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_copied ? LucideIcons.check : LucideIcons.copy, size: 13, color: _copied ? p.positive : p.ink),
          const SizedBox(width: 6),
          Text(_copied ? widget.copiedLabel : widget.label),
        ],
      ),
    );
  }
}

/// Visual vs raw source pill toggle shared across structured modal viewers.
class StudioMarkdownViewModeSwitch extends StatelessWidget {
  const StudioMarkdownViewModeSwitch({
    super.key,
    required this.showSource,
    required this.labels,
    required this.onChanged,
  });

  final bool showSource;
  final StudioMarkdownLabels labels;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StudioTogglePill(
          selected: !showSource,
          onPressed: () => onChanged(false),
          child: Text(labels.visualView, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 6),
        StudioTogglePill(
          selected: showSource,
          onPressed: () => onChanged(true),
          child: Text(labels.sourceView, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// Offline syntax-highlighted code viewer (#5) with line numbers and scroll support.
class StudioCodeModalView extends StatelessWidget {
  const StudioCodeModalView({
    super.key,
    required this.rawContent,
    this.language = '',
    this.monoFontFamily,
  });

  final String rawContent;
  final String language;
  final String? monoFontFamily;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final lines = rawContent.split('\n');
    final kwColor = p.accent;
    final strColor = p.positive;
    final numColor = p.warning;
    final commentColor = p.muted;

    return StudioWell(
      padding: const EdgeInsets.all(12),
      backgroundColor: p.wellSurface,
      borderColor: p.border,
      depth: 0.65,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectionArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < lines.length; i++)
                        Text(
                          '${i + 1}',
                          style: TextStyle(fontSize: 12, color: p.muted, height: 1.5, fontFamily: monoFontFamily),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines)
                      line.isEmpty
                          ? Text(' ', style: TextStyle(fontSize: 12, height: 1.5, fontFamily: monoFontFamily))
                          : Text.rich(
                              TextSpan(
                                style: TextStyle(fontSize: 12, color: p.ink, height: 1.5, fontFamily: monoFontFamily),
                                children: [
                                  for (final tok in tokenizeStudioCodeLine(line, language))
                                    TextSpan(
                                      text: tok.text,
                                      style: switch (tok.kind) {
                                        StudioCodeTokenKind.keyword => TextStyle(color: kwColor, fontWeight: FontWeight.w600),
                                        StudioCodeTokenKind.string => TextStyle(color: strColor),
                                        StudioCodeTokenKind.number => TextStyle(color: numColor),
                                        StudioCodeTokenKind.comment => TextStyle(color: commentColor, fontStyle: FontStyle.italic),
                                        StudioCodeTokenKind.plain => null,
                                      },
                                    ),
                                ],
                              ),
                            ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Unified red/green diff viewer (#1) with hidden Git noise and inline word-level change highlights.
class StudioDiffModalView extends StatefulWidget {
  const StudioDiffModalView({
    super.key,
    required this.rawContent,
    required this.labels,
    this.monoFontFamily,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final String? monoFontFamily;

  @override
  State<StudioDiffModalView> createState() => _StudioDiffModalViewState();
}

class _RenderedDiffRow {
  const _RenderedDiffRow({
    required this.kind,
    required this.spans,
  });

  final StudioDiffLineKind kind;
  final List<StudioDiffSpan> spans;
}

class _StudioDiffModalViewState extends State<StudioDiffModalView> {
  late final StudioDiffData _diff = parseStudioMarkdownDiff(widget.rawContent);
  late final List<_RenderedDiffRow> _visualRows = _buildVisualRows(_diff.lines);
  bool _showSource = false;

  static List<_RenderedDiffRow> _buildVisualRows(List<StudioDiffLine> lines) {
    final rows = <_RenderedDiffRow>[];
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      if (line.kind == StudioDiffLineKind.hunk) {
        i += 1;
        continue;
      }
      if (line.kind == StudioDiffLineKind.fileHeader) {
        if (line.text.startsWith('+++ ')) {
          final cleanName = line.text.substring(4).replaceFirst(RegExp(r'^b/'), '').trim();
          if (cleanName.isNotEmpty && cleanName != '/dev/null') {
            rows.add(_RenderedDiffRow(kind: StudioDiffLineKind.fileHeader, spans: [StudioDiffSpan(text: cleanName, changed: false)]));
          }
        }
        i += 1;
        continue;
      }
      if (line.kind == StudioDiffLineKind.removed) {
        final removedRun = <StudioDiffLine>[];
        while (i < lines.length && lines[i].kind == StudioDiffLineKind.removed) {
          removedRun.add(lines[i]);
          i += 1;
        }
        final addedRun = <StudioDiffLine>[];
        while (i < lines.length && lines[i].kind == StudioDiffLineKind.added) {
          addedRun.add(lines[i]);
          i += 1;
        }
        final paired = removedRun.length < addedRun.length ? removedRun.length : addedRun.length;
        final addedHighlight = <int, List<StudioDiffSpan>>{};
        for (var k = 0; k < removedRun.length; k++) {
          if (k < paired) {
            final hl = computeStudioDiffWordHighlight(removedRun[k].text, addedRun[k].text);
            rows.add(_RenderedDiffRow(kind: StudioDiffLineKind.removed, spans: hl.removed));
            addedHighlight[k] = hl.added;
          } else {
            rows.add(_RenderedDiffRow(kind: StudioDiffLineKind.removed, spans: [StudioDiffSpan(text: removedRun[k].text, changed: false)]));
          }
        }
        for (var k = 0; k < addedRun.length; k++) {
          rows.add(
            _RenderedDiffRow(
              kind: StudioDiffLineKind.added,
              spans: addedHighlight[k] ?? [StudioDiffSpan(text: addedRun[k].text, changed: false)],
            ),
          );
        }
        continue;
      }
      rows.add(_RenderedDiffRow(kind: line.kind, spans: [StudioDiffSpan(text: line.text, changed: false)]));
      i += 1;
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            StudioSurfaceBadge(
              accentColor: p.positive,
              radius: 5,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              child: Text('+${_diff.addedCount}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.positive, fontFamily: widget.monoFontFamily)),
            ),
            const SizedBox(width: 6),
            StudioSurfaceBadge(
              accentColor: p.danger,
              radius: 5,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              child: Text('-${_diff.removedCount}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.danger, fontFamily: widget.monoFontFamily)),
            ),
            const Spacer(),
            StudioMarkdownViewModeSwitch(
              showSource: _showSource,
              labels: widget.labels,
              onChanged: (v) => setState(() => _showSource = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Flexible(
          child: _showSource
              ? StudioCodeModalView(rawContent: widget.rawContent, monoFontFamily: widget.monoFontFamily)
              : StudioWell(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  backgroundColor: p.wellSurface,
                  borderColor: p.border,
                  depth: 0.5,
                  child: SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectionArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final row in _visualRows) _buildDiffRow(row, p),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildDiffRow(_RenderedDiffRow row, StudioSkinPalette p) {
    if (row.kind == StudioDiffLineKind.fileHeader) {
      return Container(
        margin: const EdgeInsets.fromLTRB(10, 6, 10, 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.fileCode, size: 12, color: p.accent),
            const SizedBox(width: 6),
            Text(
              row.spans.first.text,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink, fontFamily: widget.monoFontFamily),
            ),
          ],
        ),
      );
    }
    final (bg, emphBg, fg, prefix, strike) = switch (row.kind) {
      StudioDiffLineKind.added => (
          p.positive.withValues(alpha: p.isDark ? 0.16 : 0.10),
          p.positive.withValues(alpha: p.isDark ? 0.38 : 0.28),
          p.ink,
          '+ ',
          false,
        ),
      StudioDiffLineKind.removed => (
          p.danger.withValues(alpha: p.isDark ? 0.16 : 0.10),
          p.danger.withValues(alpha: p.isDark ? 0.38 : 0.28),
          p.inkSecondary,
          '- ',
          true,
        ),
      _ => (null, null, p.ink, '  ', false),
    };
    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Text.rich(
        TextSpan(
          style: TextStyle(
            fontSize: 12,
            color: fg,
            height: 1.45,
            fontFamily: widget.monoFontFamily,
          ),
          children: [
            TextSpan(text: prefix, style: TextStyle(fontWeight: FontWeight.w600, color: row.kind == StudioDiffLineKind.added ? p.positive : (row.kind == StudioDiffLineKind.removed ? p.danger : p.muted))),
            for (final span in row.spans)
              TextSpan(
                text: span.text,
                style: TextStyle(
                  backgroundColor: span.changed ? emphBg : null,
                  fontWeight: span.changed ? FontWeight.w600 : null,
                  decoration: strike ? TextDecoration.lineThrough : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shell command viewer (#2) with high-risk alert and per-line Copy / Play controls.
class StudioCommandModalView extends StatelessWidget {
  const StudioCommandModalView({
    super.key,
    required this.rawContent,
    required this.isHighRisk,
    required this.labels,
    this.monoFontFamily,
    this.onRunLine,
  });

  final String rawContent;
  final bool isHighRisk;
  final StudioMarkdownLabels labels;
  final String? monoFontFamily;
  final ValueChanged<String>? onRunLine;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final lines = rawContent.split('\n');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isHighRisk) ...[
          StudioInfoBar(
            severity: InfoBarSeverity.warning,
            title: Text(labels.highRiskCommandWarning),
          ),
          const SizedBox(height: 10),
        ],
        Flexible(
          child: StudioWell(
            padding: const EdgeInsets.all(10),
            backgroundColor: p.wellSurface,
            borderColor: p.border,
            depth: 0.65,
            child: SingleChildScrollView(
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final line in lines) _buildLine(line, p),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLine(String line, StudioSkinPalette p) {
    final trimmed = line.trim();
    final isComment = trimmed.startsWith('#');
    final isCmd = trimmed.isNotEmpty && !isComment;
    if (!isCmd) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          line.isEmpty ? ' ' : line,
          style: TextStyle(fontSize: 12, color: p.muted, height: 1.5, fontFamily: monoFontFamily),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 12.5, height: 1.5, fontFamily: monoFontFamily, color: p.ink),
                    children: [
                      TextSpan(text: r'$ ', style: TextStyle(color: p.accent, fontWeight: FontWeight.w600)),
                      TextSpan(text: line),
                    ],
                  ),
                ),
              ),
            ),
          ),
          StudioMarkdownCopyButton(
            payload: trimmed,
            label: labels.copy,
            copiedLabel: labels.copied,
            compact: true,
          ),
          if (onRunLine != null)
            Tooltip(
              message: labels.runCommandTooltip,
              child: HoverButton(
                onPressed: () => onRunLine!(trimmed),
                builder: (_, states) => Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: states.contains(WidgetState.hovered) ? p.accent.withValues(alpha: 0.12) : null,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Icon(
                    LucideIcons.play,
                    size: 12.5,
                    color: isHighRisk ? p.warning : p.accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Structured config viewer (#3) with collapsible sections, secret masking, and interactive Save-As form.
class StudioConfigModalView extends StatefulWidget {
  const StudioConfigModalView({
    super.key,
    required this.rawContent,
    required this.language,
    required this.suggestedFilename,
    required this.labels,
    required this.saveFormNotifier,
    this.monoFontFamily,
    this.onSaveFile,
    this.onSaved,
  });

  final String rawContent;
  final String language;
  final String suggestedFilename;
  final StudioMarkdownLabels labels;
  final ValueNotifier<bool> saveFormNotifier;
  final String? monoFontFamily;
  final StudioMarkdownSaveFile? onSaveFile;
  final VoidCallback? onSaved;

  @override
  State<StudioConfigModalView> createState() => _StudioConfigModalViewState();
}

class _StudioConfigModalViewState extends State<StudioConfigModalView> {
  late final List<StudioConfigEntry> _entries = parseStudioStructuredConfig(widget.rawContent, widget.language);
  late final TextEditingController _filenameCtrl = TextEditingController(text: widget.suggestedFilename);
  late final List<TextEditingController> _valueCtrls = [
    for (final e in _entries) TextEditingController(text: e.value),
  ];
  late final List<bool> _boolVals = [
    for (final e in _entries) e.value.trim().toLowerCase() == 'true',
  ];
  final Set<int> _collapsedSections = <int>{};
  bool _showSource = false;
  bool _revealSecrets = false;
  bool _modified = false;

  @override
  void initState() {
    super.initState();
    widget.saveFormNotifier.addListener(_onModeChanged);
  }

  @override
  void dispose() {
    widget.saveFormNotifier.removeListener(_onModeChanged);
    _filenameCtrl.dispose();
    for (final ctrl in _valueCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  List<StudioConfigEntry> _currentEntries() {
    return [
      for (var i = 0; i < _entries.length; i++)
        _entries[i].kind == StudioConfigValueKind.boolValue
            ? StudioConfigEntry(
                depth: _entries[i].depth,
                key: _entries[i].key,
                value: _boolVals[i].toString(),
                kind: StudioConfigValueKind.boolValue,
                isSecretKey: _entries[i].isSecretKey,
              )
            : _entries[i].kind == StudioConfigValueKind.section
                ? _entries[i]
                : StudioConfigEntry(
                    depth: _entries[i].depth,
                    key: _entries[i].key,
                    value: _valueCtrls[i].text,
                    kind: _entries[i].kind,
                    isSecretKey: _entries[i].isSecretKey,
                  ),
    ];
  }

  void _saveNow() {
    final filename = _filenameCtrl.text.trim().isNotEmpty ? _filenameCtrl.text.trim() : widget.suggestedFilename;
    final serialized = serializeStudioConfigEntries(
      _currentEntries(),
      widget.language,
      widget.rawContent,
      modified: _modified,
    );
    final norm = widget.language.trim().toLowerCase();
    final mime = (norm == 'json' || norm == 'jsonc') ? 'application/json;charset=utf-8' : 'text/plain;charset=utf-8';
    widget.onSaveFile?.call(filename, serialized, mimeType: mime);
    widget.saveFormNotifier.value = false;
    widget.onSaved?.call();
  }

  List<int> _visibleEntryIndices() {
    final visible = <int>[];
    int? hiddenAfterDepth;
    for (var i = 0; i < _entries.length; i++) {
      final e = _entries[i];
      if (hiddenAfterDepth != null) {
        if (e.depth > hiddenAfterDepth) continue;
        hiddenAfterDepth = null;
      }
      visible.add(i);
      if (e.kind == StudioConfigValueKind.section && _collapsedSections.contains(i)) {
        hiddenAfterDepth = e.depth;
      }
    }
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.saveFormNotifier.value) {
      return _buildSaveForm(context);
    }
    final p = StudioSkinScope.of(context).palette;
    final hasSecrets = _entries.any((e) => e.isSecretKey);
    final visible = _visibleEntryIndices();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (hasSecrets && !_showSource)
              StudioButton(
                onPressed: () => setState(() => _revealSecrets = !_revealSecrets),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_revealSecrets ? LucideIcons.eyeOff : LucideIcons.eye, size: 13),
                    const SizedBox(width: 5),
                    Text(_revealSecrets ? widget.labels.hideSecrets : widget.labels.revealSecrets),
                  ],
                ),
              ),
            const Spacer(),
            StudioMarkdownViewModeSwitch(
              showSource: _showSource,
              labels: widget.labels,
              onChanged: (v) => setState(() => _showSource = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Flexible(
          child: (_showSource || _entries.isEmpty)
              ? StudioCodeModalView(
                  rawContent: widget.rawContent,
                  language: widget.language,
                  monoFontFamily: widget.monoFontFamily,
                )
              : StudioWell(
                  padding: const EdgeInsets.all(10),
                  backgroundColor: p.wellSurface,
                  borderColor: p.border,
                  depth: 0.45,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final idx in visible) _buildEntryRow(idx, _entries[idx], p),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEntryRow(int idx, StudioConfigEntry entry, StudioSkinPalette p) {
    final isSection = entry.kind == StudioConfigValueKind.section;
    final collapsed = _collapsedSections.contains(idx);
    final row = Padding(
      padding: EdgeInsets.fromLTRB(entry.depth * 16.0 + 2, 4, 4, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (isSection) ...[
            Icon(collapsed ? LucideIcons.chevronRight : LucideIcons.chevronDown, size: 13, color: p.accent),
            const SizedBox(width: 4),
          ],
          Text(
            entry.key,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isSection ? FontWeight.w600 : FontWeight.w500,
              color: isSection ? p.accent : p.inkSecondary,
              fontFamily: widget.monoFontFamily,
            ),
          ),
          if (entry.value.isNotEmpty) ...[
            const SizedBox(width: 10),
            if (entry.kind == StudioConfigValueKind.boolValue)
              StudioSurfaceBadge(
                accentColor: entry.value.trim().toLowerCase() == 'true' ? p.positive : p.muted,
                radius: 999,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                child: Text(
                  entry.value.trim().toLowerCase() == 'true' ? widget.labels.enabled : widget.labels.disabled,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: entry.value.trim().toLowerCase() == 'true' ? p.positive : p.muted,
                  ),
                ),
              )
            else
              Expanded(
                child: Text(
                  entry.isSecretKey && !_revealSecrets ? '••••••••' : entry.value,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: switch (entry.kind) {
                      StudioConfigValueKind.number => p.warning,
                      StudioConfigValueKind.nullValue => p.muted,
                      StudioConfigValueKind.section => p.muted,
                      _ => p.ink,
                    },
                    fontFamily: widget.monoFontFamily,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
    if (!isSection) return row;
    return HoverButton(
      onPressed: () {
        setState(() {
          if (collapsed) {
            _collapsedSections.remove(idx);
          } else {
            _collapsedSections.add(idx);
          }
        });
      },
      builder: (_, states) => Container(
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered) ? p.accent.withValues(alpha: 0.08) : null,
          borderRadius: BorderRadius.circular(5),
        ),
        child: row,
      ),
    );
  }

  Widget _buildSaveForm(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(widget.labels.filenameLabel, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ink)),
            const SizedBox(width: 10),
            Expanded(
              child: StudioTextBox(
                controller: _filenameCtrl,
                style: TextStyle(fontSize: 12.5, fontFamily: widget.monoFontFamily, color: p.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_entries.isNotEmpty)
          Flexible(
            child: StudioWell(
              padding: const EdgeInsets.all(10),
              backgroundColor: p.wellSurface,
              borderColor: p.border,
              depth: 0.4,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _entries.length; i++) _buildFormFieldRow(i, _entries[i], p),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            StudioButton(
              onPressed: () => widget.saveFormNotifier.value = false,
              child: Text(widget.labels.back),
            ),
            const SizedBox(width: 8),
            StudioFilledButton(
              onPressed: _saveNow,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.download, size: 13.5),
                  const SizedBox(width: 6),
                  Text(widget.labels.saveFile),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFormFieldRow(int idx, StudioConfigEntry entry, StudioSkinPalette p) {
    if (entry.kind == StudioConfigValueKind.section) {
      return Padding(
        padding: EdgeInsets.fromLTRB(entry.depth * 14.0, 8, 4, 4),
        child: Text(
          entry.key,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.accent, fontFamily: widget.monoFontFamily),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(entry.depth * 14.0, 4, 4, 4),
      child: Row(
        children: [
          SizedBox(
            width: 170,
            child: Text(
              entry.key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: p.inkSecondary, fontFamily: widget.monoFontFamily),
            ),
          ),
          const SizedBox(width: 8),
          if (entry.kind == StudioConfigValueKind.boolValue)
            StudioToggleSwitch(
              checked: _boolVals[idx],
              content: Text(_boolVals[idx] ? widget.labels.enabled : widget.labels.disabled),
              onChanged: (val) => setState(() {
                _boolVals[idx] = val;
                _modified = true;
              }),
            )
          else if (entry.isSecretKey)
            Expanded(
              child: StudioPasswordBox(
                controller: _valueCtrls[idx],
                style: TextStyle(fontSize: 12.5, fontFamily: widget.monoFontFamily, color: p.ink),
                onChanged: (_) => _modified = true,
              ),
            )
          else
            Expanded(
              child: StudioTextBox(
                controller: _valueCtrls[idx],
                style: TextStyle(fontSize: 12.5, fontFamily: widget.monoFontFamily, color: p.ink),
                onChanged: (_) => _modified = true,
              ),
            ),
        ],
      ),
    );
  }
}

/// Full expanded general-purpose tree viewer (#4) with neutral branch connectors and no double collapse.
class StudioTreeModalView extends StatefulWidget {
  const StudioTreeModalView({
    super.key,
    required this.rawContent,
    required this.labels,
    this.monoFontFamily,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final String? monoFontFamily;

  @override
  State<StudioTreeModalView> createState() => _StudioTreeModalViewState();
}

class _StudioTreeModalViewState extends State<StudioTreeModalView> {
  late final List<StudioTreeNode> _nodes = parseStudioDirectoryTree(widget.rawContent);
  bool _showSource = false;

  bool _hasMoreSiblingAtDepth(int idx, int depth) {
    for (var j = idx + 1; j < _nodes.length; j++) {
      if (_nodes[j].depth < depth) return false;
      if (_nodes[j].depth == depth) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: StudioMarkdownViewModeSwitch(
            showSource: _showSource,
            labels: widget.labels,
            onChanged: (v) => setState(() => _showSource = v),
          ),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: (_showSource || _nodes.isEmpty)
              ? StudioCodeModalView(rawContent: widget.rawContent, monoFontFamily: widget.monoFontFamily)
              : StudioWell(
                  padding: const EdgeInsets.all(12),
                  backgroundColor: p.wellSurface,
                  borderColor: p.border,
                  depth: 0.45,
                  child: SingleChildScrollView(
                    child: SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < _nodes.length; i++) _buildTreeNodeRow(i, _nodes[i], p),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildTreeNodeRow(int idx, StudioTreeNode node, StudioSkinPalette p) {
    final guides = <Widget>[];
    for (var d = 1; d < node.depth; d++) {
      final hasLine = _hasMoreSiblingAtDepth(idx, d);
      guides.add(
        SizedBox(
          width: 18,
          height: 24,
          child: hasLine
              ? Center(child: Container(width: 1, height: 24, color: p.border))
              : null,
        ),
      );
    }
    if (node.depth > 0) {
      final isLast = !_hasMoreSiblingAtDepth(idx, node.depth);
      guides.add(
        SizedBox(
          width: 18,
          height: 24,
          child: Stack(
            children: [
              Positioned(
                left: 8.5,
                top: 0,
                height: isLast ? 12.5 : 24,
                child: Container(width: 1, color: p.border),
              ),
              Positioned(
                left: 8.5,
                top: 11.5,
                right: 0,
                child: Container(height: 1, color: p.border),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 24,
      child: Row(
        children: [
          ...guides,
          Container(
            width: node.isFolder ? 7 : 5,
            height: node.isFolder ? 7 : 5,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: node.isFolder ? p.accent : p.muted,
              shape: BoxShape.circle,
            ),
          ),
          Text(
            node.name,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: node.isFolder ? FontWeight.w600 : FontWeight.w400,
              color: p.ink,
              fontFamily: widget.monoFontFamily,
            ),
          ),
          if (node.comment.isNotEmpty) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                node.comment,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ZoomToolbar extends StatelessWidget {
  const _ZoomToolbar({
    required this.scale,
    required this.labels,
    required this.onZoomOut,
    required this.onReset,
    required this.onZoomIn,
    this.trailing,
  });

  final double scale;
  final StudioMarkdownLabels labels;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;
  final VoidCallback onZoomIn;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Row(
      children: [
        Tooltip(
          message: labels.zoomOut,
          child: StudioButton(onPressed: onZoomOut, child: const Icon(LucideIcons.zoomOut, size: 13.5)),
        ),
        const SizedBox(width: 6),
        Tooltip(
          message: labels.zoomReset,
          child: StudioButton(
            onPressed: onReset,
            child: Text('${(scale * 100).round()}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.ink)),
          ),
        ),
        const SizedBox(width: 6),
        Tooltip(
          message: labels.zoomIn,
          child: StudioButton(onPressed: onZoomIn, child: const Icon(LucideIcons.zoomIn, size: 13.5)),
        ),
        if (trailing != null) ...[
          const Spacer(),
          trailing!,
        ],
      ],
    );
  }
}

/// Interactive zoomable SVG/diagram viewer (#12) with bounded viewport, zoom controls, and source toggle.
class StudioSvgModalView extends StatefulWidget {
  const StudioSvgModalView({
    super.key,
    required this.rawContent,
    required this.labels,
    this.renderedSvg,
    this.sourceLanguage = 'svg',
    this.monoFontFamily,
    this.svgBuilder,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final String? renderedSvg;
  final String sourceLanguage;
  final String? monoFontFamily;
  final StudioMarkdownSvgBuilder? svgBuilder;

  @override
  State<StudioSvgModalView> createState() => _StudioSvgModalViewState();
}

class _StudioSvgModalViewState extends State<StudioSvgModalView> {
  final TransformationController _transformCtrl = TransformationController();
  double _scale = 1.0;
  bool _showSource = false;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  void _setScale(double next) {
    final clamped = next.clamp(0.5, 4.0);
    setState(() {
      _scale = clamped;
      _transformCtrl.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final displaySvg = (widget.renderedSvg ?? widget.rawContent).trim();
    if (widget.svgBuilder == null || displaySvg.isEmpty) {
      return StudioCodeModalView(
        rawContent: widget.rawContent,
        language: widget.sourceLanguage,
        monoFontFamily: widget.monoFontFamily,
      );
    }
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ZoomToolbar(
          scale: _scale,
          labels: widget.labels,
          onZoomOut: () => _setScale(_scale - 0.25),
          onReset: () => _setScale(1.0),
          onZoomIn: () => _setScale(_scale + 0.25),
          trailing: StudioMarkdownViewModeSwitch(
            showSource: _showSource,
            labels: widget.labels,
            onChanged: (v) => setState(() => _showSource = v),
          ),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: _showSource
              ? StudioCodeModalView(
                  rawContent: widget.rawContent,
                  language: widget.sourceLanguage,
                  monoFontFamily: widget.monoFontFamily,
                )
              : StudioWell(
                  padding: const EdgeInsets.all(14),
                  backgroundColor: p.wellSurface,
                  borderColor: p.border,
                  depth: 0.4,
                  child: SizedBox(
                    width: double.infinity,
                    height: 340,
                    child: InteractiveViewer(
                      transformationController: _transformCtrl,
                      boundaryMargin: const EdgeInsets.all(48),
                      minScale: 0.5,
                      maxScale: 4.0,
                      onInteractionEnd: (_) {
                        final next = _transformCtrl.value.getMaxScaleOnAxis();
                        if ((next - _scale).abs() > 0.01) setState(() => _scale = next);
                      },
                      child: SizedBox.expand(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: widget.svgBuilder!(context, displaySvg),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Interactive zoomable image lightbox viewer (#12) with explicit zoom controls and failure fallback.
class StudioImageModalView extends StatefulWidget {
  const StudioImageModalView({
    super.key,
    required this.url,
    required this.alt,
    required this.labels,
  });

  final String url;
  final String alt;
  final StudioMarkdownLabels labels;

  @override
  State<StudioImageModalView> createState() => _StudioImageModalViewState();
}

class _StudioImageModalViewState extends State<StudioImageModalView> {
  final TransformationController _transformCtrl = TransformationController();
  double _scale = 1.0;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  void _setScale(double next) {
    final clamped = next.clamp(0.5, 4.0);
    setState(() {
      _scale = clamped;
      _transformCtrl.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ZoomToolbar(
          scale: _scale,
          labels: widget.labels,
          onZoomOut: () => _setScale(_scale - 0.25),
          onReset: () => _setScale(1.0),
          onZoomIn: () => _setScale(_scale + 0.25),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: StudioWell(
            padding: const EdgeInsets.all(12),
            backgroundColor: p.wellSurface,
            borderColor: p.border,
            depth: 0.35,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440),
              child: InteractiveViewer(
                transformationController: _transformCtrl,
                minScale: 0.5,
                maxScale: 4.0,
                onInteractionEnd: (_) {
                  final next = _transformCtrl.value.getMaxScaleOnAxis();
                  if ((next - _scale).abs() > 0.01) setState(() => _scale = next);
                },
                child: Image.network(
                  widget.url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.imageOff, size: 28, color: p.muted),
                          const SizedBox(height: 8),
                          Text(
                            widget.alt.isNotEmpty ? widget.alt : widget.labels.imageLoadFailed,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(widget.url, style: TextStyle(fontSize: 12, color: p.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Offline display-math modal viewer (#13) pairing Unicode math preview with raw LaTeX source toggle.
class StudioMathModalView extends StatefulWidget {
  const StudioMathModalView({
    super.key,
    required this.rawContent,
    required this.labels,
    this.monoFontFamily,
  });

  final String rawContent;
  final StudioMarkdownLabels labels;
  final String? monoFontFamily;

  @override
  State<StudioMathModalView> createState() => _StudioMathModalViewState();
}

class _StudioMathModalViewState extends State<StudioMathModalView> {
  bool _showSource = false;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: StudioMarkdownViewModeSwitch(
            showSource: _showSource,
            labels: widget.labels,
            onChanged: (v) => setState(() => _showSource = v),
          ),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: _showSource
              ? StudioCodeModalView(
                  rawContent: widget.rawContent,
                  language: 'latex',
                  monoFontFamily: widget.monoFontFamily,
                )
              : StudioWell(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  backgroundColor: p.wellSurface,
                  borderColor: p.border,
                  depth: 0.35,
                  child: SingleChildScrollView(
                    child: Center(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: StudioMathFormulaView(
                            latex: widget.rawContent,
                            fontSize: 19,
                            color: p.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
