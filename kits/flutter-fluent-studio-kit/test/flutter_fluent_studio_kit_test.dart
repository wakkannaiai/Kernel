import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class _SpyStudioSkin extends FlatStudioSkin {
  _SpyStudioSkin() : super(palette: StudioSkinPalette.dark);

  final Set<String> calledSlots = <String>{};

  @override
  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child) {
    calledSlots.add('card');
    return super.buildCardSurface(context, spec, child);
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    calledSlots.add('well');
    return super.buildWellSurface(context, spec, child);
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    calledSlots.add('control');
    return super.buildControlSurface(context, spec, child);
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    calledSlots.add('primary');
    return super.buildPrimarySurface(context, spec, child);
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    calledSlots.add('switch');
    return super.buildSwitchVisual(context, spec);
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    calledSlots.add('indicator');
    return super.buildIndicatorVisual(context, spec);
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    calledSlots.add('divider');
    return super.buildDivider(context, spec);
  }

  @override
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child) {
    calledSlots.add('chrome');
    return super.buildChromeBar(context, spec, child);
  }
}

void main() {
  test('all subclassed Studio controls satisfy Fluent UI LSP contracts', () {
    const Widget btn = StudioButton(onPressed: null, child: Text('b'));
    const Widget filled = StudioFilledButton(onPressed: null, child: Text('f'));
    const Widget outlined = StudioOutlinedButton(onPressed: null, child: Text('o'));
    const Widget iconBtn = StudioIconButton(icon: Icon(LucideIcons.plus), onPressed: null);
    const Widget card = StudioCard(child: Text('c'));
    const Widget well = StudioWell(child: Text('w'));
    const Widget divider = StudioDivider();
    const Widget check = StudioCheckbox(checked: false, onChanged: null);
    const Widget radio = StudioRadioButton<String>(value: 'a');
    const Widget info = StudioInfoBar(title: Text('i'));
    const Widget tile = StudioListTile(title: Text('t'));
    const Widget dialog = StudioContentDialog(title: Text('d'));
    const Widget toggleBtn = StudioToggleButton(checked: false, onChanged: null);
    const Widget badge = StudioInfoBadge.attention(source: Text('3'));
    const Widget badgeOk = StudioInfoBadge.success();
    const Widget badgeErr = StudioInfoBadge.critical();
    const Widget flyout = StudioFlyoutContent(child: Text('f'));

    expect(const FlatStudioSkin().defaultShape, StudioSurfaceShape.rounded);
    expect(btn, isA<Button>());
    expect(btn, isA<BaseButton>());
    expect(filled, isA<FilledButton>());
    expect(filled, isA<Button>());
    expect(outlined, isA<OutlinedButton>());
    expect(iconBtn, isA<IconButton>());
    expect(card, isA<Card>());
    expect(well, isA<Card>());
    expect(divider, isA<Divider>());
    expect(check, isA<Checkbox>());
    expect(radio, isA<RadioButton<String>>());
    expect(info, isA<InfoBar>());
    expect(tile, isA<ListTile>());
    expect(dialog, isA<ContentDialog>());
    expect(toggleBtn, isA<ToggleButton>());
    expect(badge, isA<InfoBadge>());
    expect(badgeOk, isA<InfoBadge>());
    expect(badgeErr, isA<InfoBadge>());
    expect(flyout, isA<FlyoutContent>());
  });

  testWidgets('mounts all 22 controls standalone via FlatStudioSkin and invokes all 8 DIP slots', (
    tester,
  ) async {
    final spy = _SpyStudioSkin();
    final flyoutCtrl = FlyoutController();
    addTearDown(flyoutCtrl.dispose);
    int toggleCalls = 0;
    bool switchVal = false;
    bool toggleBtnVal = false;
    bool? checkVal = false;
    String radioVal = 'a';
    double sliderVal = 40;
    String? comboVal = 'one';
    bool expandedChanged = false;
    bool dialogOpened = false;

    await tester.pumpWidget(
      StudioSkinScope(
        skin: spy,
        child: FluentApp(
          theme: FluentThemeData.dark(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return ScaffoldPage(
                content: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    StudioChromeBar(
                      child: Row(
                        children: [
                          StudioButton(onPressed: () {}, child: const Text('Std')),
                          StudioFilledButton(onPressed: () {}, child: const Text('Fill')),
                          StudioOutlinedButton(onPressed: () {}, child: const Text('Out')),
                          StudioIconButton(icon: const Icon(LucideIcons.star), onPressed: () {}),
                          StudioTogglePill(selected: true, onPressed: () {}, child: const Text('Pill')),
                        ],
                      ),
                    ),
                    const StudioDivider(ornamentIndex: 0),
                    const StudioTextBox(placeholder: 'txt'),
                    const StudioPasswordBox(placeholder: 'pwd'),
                    StudioNumberBox<int>(value: 5, onChanged: (_) {}),
                    StudioAutoSuggestBox<String>(
                      placeholder: 'search',
                      items: [AutoSuggestBoxItem(value: 'alpha', label: 'Alpha')],
                    ),
                    StudioComboBox<String>(
                      value: comboVal,
                      items: const [
                        ComboBoxItem(value: 'one', child: Text('One')),
                        ComboBoxItem(value: 'two', child: Text('Two')),
                      ],
                      onChanged: (v) => setState(() => comboVal = v),
                    ),
                    StudioToggleSwitch(
                      checked: switchVal,
                      content: const Text('SwitchLabel'),
                      onChanged: (v) {
                        toggleCalls += 1;
                        setState(() => switchVal = v);
                      },
                    ),
                    StudioCheckbox(
                      checked: checkVal,
                      content: const Text('CheckLabel'),
                      onChanged: (v) => setState(() => checkVal = v),
                    ),
                    RadioGroup<String>(
                      groupValue: radioVal,
                      onChanged: (v) {
                        if (v != null) setState(() => radioVal = v);
                      },
                      child: const Column(
                        children: [
                          StudioRadioButton<String>(value: 'a', content: Text('RadioA')),
                          StudioRadioButton<String>(value: 'b', content: Text('RadioB')),
                        ],
                      ),
                    ),
                    StudioSlider(
                      value: sliderVal,
                      onChanged: (v) => setState(() => sliderVal = v),
                    ),
                    StudioProgressBar(value: sliderVal),
                    const StudioProgressBar(animate: false),
                    Row(
                      children: [
                        StudioProgressRing(value: sliderVal),
                        const StudioProgressRing(animate: false),
                        StudioToggleButton(
                          checked: toggleBtnVal,
                          onChanged: (v) => setState(() => toggleBtnVal = v),
                          child: const Text('ToggleBtn'),
                        ),
                        const StudioInfoBadge(source: Text('3')),
                        FlyoutTarget(
                          controller: flyoutCtrl,
                          child: StudioButton(
                            onPressed: () {
                              flyoutCtrl.showFlyout<void>(
                                builder: (_) => StudioMenuFlyout(
                                  items: [
                                    MenuFlyoutItem(text: const Text('MenuAct'), onPressed: () {}),
                                    const MenuFlyoutSeparator(),
                                    MenuFlyoutItem(text: const Text('MenuReset'), onPressed: () {}),
                                  ],
                                ),
                              );
                            },
                            child: const Text('OpenMenu'),
                          ),
                        ),
                      ],
                    ),
                    const StudioInfoBar(title: Text('InfoTitle'), severity: InfoBarSeverity.warning),
                    StudioExpander(
                      header: const Text('ExpanderHeader'),
                      onStateChanged: (v) => expandedChanged = v,
                      content: const Text('ExpanderBody'),
                    ),
                    StudioListTile.selectable(
                      selected: true,
                      title: const Text('TileTitle'),
                      onSelectionChange: (_) {},
                    ),
                    StudioButton(
                      onPressed: () {
                        dialogOpened = true;
                        showDialog<void>(
                          context: context,
                          builder: (_) => const StudioContentDialog(
                            title: Text('DialogTitle'),
                            content: Text('DialogBody'),
                          ),
                        );
                      },
                      child: const Text('OpenDlg'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      spy.calledSlots,
      containsAll(['card', 'well', 'control', 'primary', 'switch', 'indicator', 'divider', 'chrome']),
    );
    expect(find.byType(TextBox), findsNWidgets(4));
    expect(find.byType(PasswordBox), findsOneWidget);
    expect(find.byType(NumberBox<int>), findsOneWidget);
    expect(find.byType(AutoSuggestBox<String>), findsOneWidget);
    expect(find.byType(ComboBox<String>), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.byType(Expander), findsOneWidget);

    await tester.tap(find.text('SwitchLabel'));
    await tester.pumpAndSettle();
    expect(toggleCalls, 1);
    expect(switchVal, isTrue);

    await tester.tap(find.text('CheckLabel'));
    await tester.pumpAndSettle();
    expect(checkVal, isTrue);

    await tester.tap(find.text('RadioB'));
    await tester.pumpAndSettle();
    expect(radioVal, 'b');

    await tester.tap(find.text('ExpanderHeader'));
    await tester.pumpAndSettle();
    expect(expandedChanged, isTrue);

    await tester.ensureVisible(find.text('ToggleBtn'));
    await tester.tap(find.text('ToggleBtn'));
    await tester.pumpAndSettle();
    expect(toggleBtnVal, isTrue);

    await tester.ensureVisible(find.text('OpenMenu'));
    await tester.tap(find.text('OpenMenu'));
    await tester.pumpAndSettle();
    expect(find.text('MenuAct'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OpenDlg'));
    await tester.tap(find.text('OpenDlg'));
    await tester.pumpAndSettle();
    expect(dialogOpened, isTrue);
    expect(find.text('DialogTitle'), findsOneWidget);
  });

  testWidgets('StudioMenuItem, StudioSurfaceBadge, and textured StudioFlyoutContent route through StudioSkin', (
    tester,
  ) async {
    final spy = _SpyStudioSkin();
    const tex = StudioSurfaceTextureSpec(patternId: 'washi_paper', strength: 0.05);
    int taps = 0;

    await tester.pumpWidget(
      StudioSkinScope(
        skin: spy,
        child: FluentApp(
          theme: FluentThemeData.dark(),
          home: ScaffoldPage(
            content: Column(
              children: [
                StudioFlyoutContent(
                  texture: tex,
                  child: StudioMenuItem(
                    selected: true,
                    texture: tex,
                    onPressed: () => taps += 1,
                    child: const Text('Row'),
                  ),
                ),
                const StudioSurfaceBadge(
                  texture: tex,
                  child: Text('Tag'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(spy.calledSlots, containsAll(<String>['card', 'control']));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(find.text('Tag'), findsOneWidget);
  });

  test('StudioMarkdown parser binds <title=...>, classifies blocks, suppresses streaming tags, and extracts task lists', () {
    const md = '''
<title=比对表格>
| 方案 | 耗时 | 状态 |
| --- | ---: | --- |
| A | 200ms | 通过 |
| B | 50ms | 失败 |

```bash
rm -rf ./tmp
```

<title=配置项>
```json
{"host": "127.0.0.1", "apiKey": "secret123", "enabled": true}
```

```diff
--- a/app.ts
+++ b/app.ts
@@ -1,2 +1,2 @@
-old
+new
```

```text
src/
├── index.ts
└── utils/
    └── helper.ts
```

> [!WARNING] 注意备份当前分支，避免丢失本地尚未提交的改动内容

<details open><summary>详细日志</summary>
内部说明
</details>

- [x] 步骤一
- [ ] 步骤二

<title=尚未写完''';

    final doc = parseStudioMarkdownDocument(md);
    expect(doc.taskLists.length, 1);
    expect(doc.taskLists.first.doneCount, 1);
    expect(doc.taskLists.first.totalCount, 2);

    const labels = StudioMarkdownLabels();
    final table = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.table);
    expect(resolveStudioMarkdownTriggerTitle(table, labels), '比对表格');

    final cmd = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.code && b.codeKind == StudioCodeBlockKind.command);
    expect(cmd.isHighRiskCommand, isTrue);
    expect(resolveStudioMarkdownTriggerTitle(cmd, labels), '终端命令');

    final cfg = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.code && b.codeKind == StudioCodeBlockKind.config);
    expect(resolveStudioMarkdownTriggerTitle(cfg, labels), '配置项');

    final diff = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.code && b.codeKind == StudioCodeBlockKind.diff);
    expect(resolveStudioMarkdownTriggerTitle(diff, labels), '代码改动');

    final tree = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.code && b.codeKind == StudioCodeBlockKind.tree);
    expect(resolveStudioMarkdownTriggerTitle(tree, labels), '树状结构');

    final alert = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.alert);
    expect(alert.alertKind, StudioAlertKind.warning);
    expect(resolveStudioMarkdownTriggerTitle(alert, labels), contains('注意备份当前分支'));

    final details = doc.blocks.firstWhere((b) => b.kind == StudioMarkdownBlockKind.details);
    expect(resolveStudioMarkdownTriggerTitle(details, labels), '详细日志');

    // Trailing incomplete <title= tag is suppressed during streaming.
    expect(doc.blocks.any((b) => b.rawContent.contains('<title=尚未写完')), isFalse);
  });

  testWidgets('StudioMarkdown renders font styling inline and lazily opens modal viewers on chip tap', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var svgCalls = 0;
    const sample = '''
## 结论

保留 **关键**、*斜体*、~~旧方案~~、`code` 与 <kbd>⌘K</kbd>。

<title=比对表格>
| 方案 | 耗时 | 状态 |
| --- | ---: | --- |
| A | 200ms | 通过 |
| B | 50ms | 失败 |

<title=危险命令>
```bash
rm -rf /tmp/demo
```

```json
{"host": "localhost", "apiKey": "top-secret"}
```

```diff
-const a = 1;
+const a = 2;
```

```svg
<svg width="24" height="24"></svg>
```
''';

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: ScaffoldPage(
            content: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StudioMarkdown(
                text: sample,
                svgBuilder: (_, _) {
                  svgCalls += 1;
                  return const SizedBox(key: ValueKey('svg-preview'), width: 24, height: 24);
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Inline styling visible directly.
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.byType(StudioDivider), findsOneWidget);

    // Collapsed blocks do NOT render inner content or SVG builder until clicked.
    expect(find.text('比对表格'), findsOneWidget);
    expect(find.text('200ms'), findsNothing);
    expect(find.text('rm -rf /tmp/demo'), findsNothing);
    expect(find.text('top-secret'), findsNothing);
    expect(find.text('const a = 2;'), findsNothing);
    expect(svgCalls, 0);

    // Open table modal, verify lazy rendering & sorting.
    await tester.tap(find.text('比对表格'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioContentDialog), findsOneWidget);
    expect(find.text('200ms'), findsOneWidget);
    expect(find.text('50ms'), findsOneWidget);
    await tester.tap(find.text('耗时'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Open high-risk command modal.
    await tester.tap(find.text('危险命令'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioInfoBar), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Open config modal: secret masked by default, switchable to source.
    await tester.tap(find.text('配置数据'));
    await tester.pumpAndSettle();
    expect(find.text('••••••••'), findsOneWidget);
    await tester.tap(find.text('源码'));
    await tester.pumpAndSettle();
    expect(find.textContaining('top-secret'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Open diff modal: visual mode shows +1/-1 badges and toggles to source.
    await tester.tap(find.text('代码改动'));
    await tester.pumpAndSettle();
    expect(find.text('+1'), findsOneWidget);
    expect(find.text('-1'), findsOneWidget);
    await tester.tap(find.text('源码'));
    await tester.pumpAndSettle();
    expect(find.text('+const a = 2;'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Open SVG modal: svgBuilder invoked lazily ONLY after click.
    await tester.tap(find.text('矢量图'));
    await tester.pumpAndSettle();
    expect(svgCalls, 1);
    expect(find.byKey(const ValueKey('svg-preview')), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
  });

  test('StudioMarkdown pure helpers handle diff highlight, config serialization, TSV/CSV, titled bullets, and syntax tokens', () {
    final hl = computeStudioDiffWordHighlight('const count = 1;', 'const count = 2;');
    expect(hl.removed.where((s) => s.changed).map((s) => s.text).join(), '1');
    expect(hl.added.where((s) => s.changed).map((s) => s.text).join(), '2');

    const rawJson = '{"host":"127.0.0.1","enabled":true}';
    final entries = parseStudioStructuredConfig(rawJson, 'json');
    expect(serializeStudioConfigEntries(entries, 'json', rawJson, modified: false), rawJson);
    final edited = [
      entries[0],
      const StudioConfigEntry(depth: 0, key: 'enabled', value: 'false', kind: StudioConfigValueKind.boolValue),
    ];
    final savedJson = serializeStudioConfigEntries(edited, 'json', rawJson, modified: true);
    expect(savedJson, contains('"enabled": false'));

    final table = parseStudioMarkdownTable('| 方案 | 说明 |\n| --- | --- |\n| **甲** | 快,稳 |');
    expect(serializeStudioTableTsv(table), '方案\t说明\n甲\t快,稳');
    expect(serializeStudioTableCsv(table), '\uFEFF方案,说明\r\n甲,"快,稳"\r\n');

    final parts = splitStudioTitledListItem('**自动保存**：修改后立即写入');
    expect(parts.title, '自动保存');
    expect(parts.body, '修改后立即写入');

    final tokens = tokenizeStudioCodeLine('const x = 42; // 注释', 'ts');
    expect(tokens.any((t) => t.kind == StudioCodeTokenKind.keyword && t.text == 'const'), isTrue);
    expect(tokens.any((t) => t.kind == StudioCodeTokenKind.number && t.text == '42'), isTrue);
    expect(tokens.any((t) => t.kind == StudioCodeTokenKind.comment && t.text.contains('注释')), isTrue);
  });

  testWidgets('StudioMarkdown modal actions support ?, Play, Config Save-As form, CSV/SVG export, Stepper, Style A cards, and expanded details', (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final filledPrompts = <String>[];
    final savedFiles = <({String name, String content, String mime})>[];

    const md = '''
<title=改动对比>
```diff
@@ -1,2 +1,2 @@
--- a/demo.ts
+++ b/demo.ts
-const a = 1;
+const a = 2;
```

<title=运行命令>
```bash
npm test
```

<title=服务配置>
```json
{"port": 3000, "enabled": true}
```

<title=示例代码>
```dart
final x = 1; // 示例
```

<title=结构树>
```text
根节点
├── 分支 A
└── 叶子 B
```

<title=比对表>
| 方案 | 耗时 |
| --- | --- |
| **甲** | 10ms |

<title=操作步骤>
1. 准备环境
2. 启动服务

<title=重点说明>
- **自动保存**：修改即存
  - 支持草稿回退

<title=详情>
<details><summary>展开详情</summary>
- 内嵌列表项
</details>

<title=流程图>
```svg
<svg width="24" height="24"></svg>
```
''';

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: ScaffoldPage(
            content: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StudioMarkdown(
                text: md,
                svgBuilder: (_, _) => const SizedBox(width: 24, height: 24),
                onFillPrompt: filledPrompts.add,
                onSaveFile: (name, content, {mimeType = 'text/plain'}) {
                  savedFiles.add((name: name, content: content, mime: mimeType));
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // #1 Diff hides @@ in visual mode and ? fills composer prompt after closing modal.
    await tester.tap(find.text('改动对比'));
    await tester.pumpAndSettle();
    expect(find.textContaining('@@'), findsNothing);
    expect(find.text('demo.ts'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.circleHelp).last);
    await tester.pumpAndSettle();
    expect(find.byType(StudioContentDialog), findsNothing);
    expect(filledPrompts.last, contains('改动对比'));

    // #2 Command has Play icon which closes modal and fills sandbox run prompt.
    await tester.tap(find.text('运行命令'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.play).last);
    await tester.pumpAndSettle();
    expect(filledPrompts.last, contains('npm test'));

    // #3 Config Save-As form toggles boolean and emits re-serialized JSON.
    await tester.tap(find.text('服务配置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('另存为文件'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StudioToggleSwitch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存文件'));
    await tester.pumpAndSettle();
    expect(savedFiles.last.name, 'config.json');
    expect(savedFiles.last.content, contains('"enabled": false'));
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #5 Plain code has NO Save As button.
    await tester.tap(find.text('示例代码'));
    await tester.pumpAndSettle();
    expect(find.text('另存为文件'), findsNothing);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #4 Tree renders full expanded nodes without collapse chevrons.
    await tester.tap(find.text('结构树'));
    await tester.pumpAndSettle();
    expect(find.text('分支 A'), findsOneWidget);
    expect(find.text('叶子 B'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #6 Table exports UTF-8 BOM CSV.
    await tester.tap(find.text('比对表'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('导出 CSV'));
    await tester.pumpAndSettle();
    expect(savedFiles.last.name, 'table.csv');
    expect(savedFiles.last.content, startsWith('\uFEFF'));
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #7 Ordered Stepper uses square StudioCheckbox in front of persistent step numbers.
    await tester.tap(find.text('操作步骤'));
    await tester.pumpAndSettle();
    expect(find.text('1.'), findsOneWidget);
    final firstBox = find.byType(StudioCheckbox).first;
    expect(tester.widget<StudioCheckbox>(firstBox).checked, isFalse);
    await tester.tap(firstBox);
    await tester.pumpAndSettle();
    expect(tester.widget<StudioCheckbox>(firstBox).checked, isTrue);
    expect(find.text('1.'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #8 Unordered Style A splits bold title and renders nested child.
    await tester.tap(find.text('重点说明'));
    await tester.pumpAndSettle();
    expect(find.text('自动保存'), findsOneWidget);
    expect(find.text('支持草稿回退'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #11 Details expands nested list directly inline inside the dialog (no modal-in-modal chip).
    await tester.tap(find.text('详情'));
    await tester.pumpAndSettle();
    expect(find.text('内嵌列表项'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // #12 SVG zoom controls update percentage and Save SVG exports .svg file.
    await tester.tap(find.text('流程图'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.zoomIn));
    await tester.pumpAndSettle();
    expect(find.text('125%'), findsOneWidget);
    await tester.tap(find.text('保存 SVG'));
    await tester.pumpAndSettle();
    expect(savedFiles.last.name, '流程图.svg');
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('StudioMarkdown collapses inline think tags and external reasoning into one clickable thinking chip', (tester) async {
    const legacy = '草稿内容 above 和 below\n[/THINK]\n正式回答上面和下面\n```markdown\n<think>示例保持原样</think>\n```';
    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: ScaffoldPage(
            content: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: const StudioMarkdown(
                text: legacy,
                reasoning: '外部推理 trace',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Single collapsed chip for both external reasoning and inline pre-[/THINK] draft.
    expect(find.text('思考'), findsOneWidget);
    expect(find.textContaining('[/THINK]'), findsNothing);
    expect(find.textContaining('草稿内容'), findsNothing);
    expect(find.textContaining('外部推理 trace'), findsNothing);
    expect(find.textContaining('正式回答上面和下面'), findsOneWidget);

    // Open modal to verify both segments are merged cleanly.
    await tester.tap(find.text('思考'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioContentDialog), findsOneWidget);
    expect(find.textContaining('外部推理 trace'), findsOneWidget);
    expect(find.textContaining('草稿内容 above 和 below'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Fenced code example containing <think> stays untouched (chip displays friendly language name).
    await tester.tap(find.text('Markdown 代码'));
    await tester.pumpAndSettle();
    expect(find.textContaining('<think>示例保持原样</think>'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
  });

  test('StudioMarkdown parser supports language labels, LaTeX prettifier, currency guard, bare URLs, and footnotes', () {
    expect(formatStudioCodeLanguageLabel('py'), 'Python');
    expect(formatStudioCodeLanguageLabel('javascript'), 'JavaScript');
    expect(formatStudioCodeLanguageLabel('ts'), 'TypeScript');

    expect(formatStudioLatexToUnicode('E = mc^2'), 'E = mc²');
    expect(formatStudioLatexToUnicode(r'\alpha + \beta \le \infty'), 'α + β ≤ ∞');
    expect(formatStudioLatexToUnicode(r'\frac{a}{b}'), 'a/b');
    expect(
      formatStudioLatexToUnicode(r'\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}'),
      '(-b ± √(b² - 4ac))/(2a)',
    );
    expect(formatStudioLatexToUnicode(r'\frac{\frac{a}{b}}{c}'), '(a/b)/c');
    expect(formatStudioLatexToUnicode(r'\sqrt[3]{x}'), '³√x');
    expect(formatStudioLatexToUnicode(r'\sum_{i=1}^{n} i^2'), '∑ᵢ₌₁ⁿ i²');

    final inlineDisplayMath = parseStudioInlineSpans(r'Inline $$x^2$$ formula');
    expect(inlineDisplayMath.any((s) => s.kind == StudioInlineSpanKind.math && s.text == 'x^2'), isTrue);

    final currencySpans = parseStudioInlineSpans(r'Total is $100 and $200 today.');
    expect(currencySpans.any((s) => s.kind == StudioInlineSpanKind.math), isFalse);
    final mathSpans = parseStudioInlineSpans(r'Formula $E = mc^2$ and https://example.com/docs.');
    expect(mathSpans.any((s) => s.kind == StudioInlineSpanKind.math && s.text == 'E = mc^2'), isTrue);
    expect(mathSpans.any((s) => s.kind == StudioInlineSpanKind.link && s.url == 'https://example.com/docs'), isTrue);

    const docRaw = '脚注示例[^1]。\n\n[^1]: 这是一段脚注内容。\n\n\$\$\\alpha + \\beta = \\gamma\$\$';
    final doc = parseStudioMarkdownDocument(docRaw);
    expect(doc.footnotes['1'], '这是一段脚注内容。');
    expect(doc.blocks.any((b) => b.rawContent.contains('[^1]:')), isFalse);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.math), isTrue);
  });

  testWidgets('StudioMarkdown distinguishes language code chips, opens footnotes and display math modals, and renders table checkboxes', (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prompts = <String>[];
    const sample = r'''
脚注示例[^1]，以及行内公式 $E = mc^2$。

```python
print("hi")
```

```javascript
console.log("hi");
```

$$\alpha + \beta = \gamma$$

| 项 | 状态 |
| --- | --- |
| 任务列表 | [x] 已完成 |

[^1]: 这是一段脚注说明。
''';

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: ScaffoldPage(
            content: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StudioMarkdown(
                text: sample,
                onFillPrompt: prompts.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Distinct language chips instead of identical "代码块".
    expect(find.text('Python 代码'), findsOneWidget);
    expect(find.text('JavaScript 代码'), findsOneWidget);

    // Inline math renders without raw $ delimiters.
    expect(find.text('E = mc²'), findsOneWidget);
    expect(find.textContaining(r'$E'), findsNothing);

    // Raw footnote definition is hidden; raised superscript opens footnote modal.
    expect(find.textContaining('[^1]:'), findsNothing);
    final footnoteRect = tester.getRect(find.text('[1]'));
    final mathRect = tester.getRect(find.text('E = mc²'));
    expect(footnoteRect.center.dy, lessThan(mathRect.center.dy - 2.0));
    expect(footnoteRect.height, lessThan(mathRect.height));
    await tester.tap(find.text('[1]'));
    await tester.pumpAndSettle();
    expect(find.text('脚注 [1]'), findsOneWidget);
    expect(find.text('这是一段脚注说明。'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Display math chip opens modal with 2D preview, source toggle, and ? prompt.
    await tester.tap(find.text('公式'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioMathFormulaView), findsOneWidget);
    expect(find.text('α + β = γ', findRichText: true), findsOneWidget);
    await tester.tap(find.text('源码'));
    await tester.pumpAndSettle();
    expect(find.textContaining(r'\alpha'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.circleHelp).last);
    await tester.pumpAndSettle();
    expect(prompts.last, contains(r'\alpha + \beta = \gamma'));

    // Table cell [x] checkbox renders check icon cleanly.
    await tester.tap(find.text('表格'));
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.circleCheck), findsOneWidget);
    expect(find.text('已完成'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('StudioMarkdown renders nested quadratic block math, big operator limits, and matrices in 2D', (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sample = r'''
$$
\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
$$

$$\sum_{i=1}^{n} \frac{1}{i^2}$$

$$\begin{pmatrix} a & b \\ c & d \end{pmatrix}$$
''';

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: const ScaffoldPage(
            content: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: StudioMarkdown(text: sample),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chips = find.text('公式');
    expect(chips, findsNWidgets(3));

    // Quadratic formula stacks numerator strictly above denominator with no raw LaTeX leak.
    await tester.tap(chips.at(0));
    await tester.pumpAndSettle();
    expect(find.byType(StudioMathFormulaView), findsOneWidget);
    expect(find.textContaining(r'\frac', findRichText: true), findsNothing);
    expect(find.textContaining(r'\sqrt', findRichText: true), findsNothing);
    final numRect = tester.getRect(find.textContaining('4ac', findRichText: true));
    final denRect = tester.getRect(find.text('2a', findRichText: true));
    expect(numRect.center.dy, lessThan(denRect.center.dy));
    await tester.tap(find.text('源码'));
    await tester.pumpAndSettle();
    expect(find.textContaining(r'\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Summation with stacked limits and fraction mounts cleanly.
    await tester.tap(chips.at(1));
    await tester.pumpAndSettle();
    expect(find.byType(StudioMathFormulaView), findsOneWidget);
    expect(find.textContaining(r'\sum', findRichText: true), findsNothing);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    // Parenthesized matrix mounts cleanly.
    await tester.tap(chips.at(2));
    await tester.pumpAndSettle();
    expect(find.byType(StudioMathFormulaView), findsOneWidget);
    expect(find.textContaining(r'\begin', findRichText: true), findsNothing);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  test('Mermaid compiler renders 5 dialects without markers and SVG sanitizer hardens raw SVG', () {
    const flow = '''
flowchart LR
    A[开始] --> B[Markdown 文件]
    B --> C{渲染成功?}
    C -- 是 --> D[完成]
    C -- 否 --> E[检查编辑器]
''';
    final lightSvg = renderStudioMermaidToSvg(flow, isDark: false);
    final darkSvg = renderStudioMermaidToSvg(flow, isDark: true);
    expect(lightSvg, isNotNull);
    expect(darkSvg, isNotNull);
    expect(lightSvg!, startsWith('<svg xmlns="http://www.w3.org/2000/svg"'));
    expect(lightSvg, contains('<polygon'));
    expect(lightSvg, isNot(contains('<marker')));
    expect(lightSvg, isNot(contains('<style')));
    expect(lightSvg, isNot(contains('rgba(')));
    for (final lbl in ['开始', 'Markdown 文件', '渲染成功?', '是', '完成', '否', '检查编辑器']) {
      expect(lightSvg, contains(lbl));
    }
    expect(darkSvg, isNot(equals(lightSvg)));

    final seq = renderStudioMermaidToSvg('sequenceDiagram\nA->>B: Hi\nB-->>A: Ok\nNote over A: Wait');
    expect(seq, contains('<polygon'));
    expect(seq, contains('Hi'));
    expect(seq, contains('Wait'));

    final state = renderStudioMermaidToSvg('stateDiagram-v2\n[*] --> Idle\nIdle --> Done : ok\nDone --> [*]');
    expect(state, contains('Idle'));
    expect(state, contains('Done'));
    expect(state, contains('<polygon'));

    final mind = renderStudioMermaidToSvg('mindmap\n  root((App))\n    UI\n      Theme\n    Core');
    expect(mind, contains('App'));
    expect(mind, contains('Theme'));

    final pie = renderStudioMermaidToSvg('pie title Share\n"A" : 30\n"B" : 70');
    expect(pie, contains('Share'));
    expect(pie, contains('30.0%'));
    expect(pie, contains('<path'));

    expect(looksLikeStudioSvg('<?xml version="1.0"?><svg viewBox="0 0 10 10"></svg>'), isTrue);
    expect(looksLikeStudioSvg('<div>not svg</div>'), isFalse);

    final dirty = '<svg viewBox="0 0 120 80" width="100%" onload="alert(1)">'
        '<script>evil()</script><foreignObject><b>x</b></foreignObject>'
        '<rect width="120" height="80" fill="currentColor" href="javascript:alert(1)"/></svg>';
    final clean = sanitizeStudioSvg(dirty, currentColorHex: '#F3F6FC');
    expect(clean, contains('xmlns="http://www.w3.org/2000/svg"'));
    expect(clean, contains('width="120"'));
    expect(clean, contains('height="80"'));
    expect(clean, contains('#F3F6FC'));
    expect(clean, isNot(contains('<script')));
    expect(clean, isNot(contains('<foreignObject')));
    expect(clean, isNot(contains('onload=')));
    expect(clean, isNot(contains('javascript:')));

    const md = '''
```mermaid
flowchart LR
  A[Start] --> B[End]
```

```xml
<svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="10"/></svg>
```

<svg viewBox="0 0 50 50">
  <rect width="50" height="50"/>
</svg>
''';
    final doc = parseStudioMarkdownDocument(md);
    expect(doc.blocks.length, 3);
    expect(doc.blocks[0].codeKind, StudioCodeBlockKind.mermaid);
    expect(doc.blocks[1].codeKind, StudioCodeBlockKind.svg);
    expect(doc.blocks[2].codeKind, StudioCodeBlockKind.svg);
  });

  testWidgets('StudioMarkdown opens Mermaid and viewBox-only SVG in bounded StudioSvgModalView with Save SVG', (tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final savedFiles = <(String, String)>[];
    final capturedSvgs = <String>[];
    const sample = '''
```mermaid
flowchart LR
    A[开始] --> B{渲染成功?}
    B -- 是 --> C[完成]
```

```xml
<svg viewBox="0 0 100 60"><rect width="100" height="60" fill="currentColor"/></svg>
```
''';

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: ScaffoldPage(
            content: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StudioMarkdown(
                text: sample,
                svgBuilder: (_, svg) {
                  capturedSvgs.add(svg);
                  return const SizedBox.expand(child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFF00AAFF))));
                },
                onSaveFile: (name, content, {mimeType = ''}) => savedFiles.add((name, content)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('流程示意图'), findsOneWidget);
    expect(find.text('矢量图'), findsOneWidget);

    await tester.tap(find.text('流程示意图'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioSvgModalView), findsOneWidget);
    expect(capturedSvgs.last, contains('<polygon'));
    final viewerRect = tester.getRect(find.byType(InteractiveViewer));
    expect(viewerRect.height, greaterThanOrEqualTo(200));

    await tester.tap(find.text('保存 SVG'));
    await tester.pumpAndSettle();
    expect(savedFiles.last.$2, startsWith('<svg xmlns="http://www.w3.org/2000/svg"'));

    await tester.tap(find.text('源码'));
    await tester.pumpAndSettle();
    expect(find.textContaining('flowchart LR'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('矢量图'));
    await tester.pumpAndSettle();
    expect(capturedSvgs.last, contains('width="100"'));
    expect(capturedSvgs.last, contains('height="60"'));
    expect(tester.getRect(find.byType(InteractiveViewer)).height, greaterThanOrEqualTo(200));
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StudioMarkdown enforces single-element XML <title=...> with unwrap, auto-close, and fence safety', (tester) async {
    const xmlMd = r'''
<title=混合区>
# 标题一

正文说明[^1]。

- 列表项

| 列 | 值 |
| --- | --- |
| a | 1 |

- [x] 已完成任务

[^1]: 脚注说明。

$$
\frac{a}{b}
$$
</title=混合区>

<title=原始语法参考>
````markdown
<title=内层示例>
示例
</title>
````
</title=原始语法参考>

<title=单表>
| A | B |
| --- | --- |
| 1 | 2 |
</title>

<title=执行计划>
- [x] A
- [ ] B
</title>

</title>

<title=自动闭合>
```python
print(1)
```

后续可见正文
</title=半''';

    final doc = parseStudioMarkdownDocument(xmlMd);
    expect(
      doc.blocks.where((b) => b.kind != StudioMarkdownBlockKind.code).any((b) => b.rawContent.contains('</title')),
      isFalse,
    );

    // Multi-block/prose wrapper unwraps every element intact instead of bundling into a details card.
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.details), isFalse);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.heading && b.rawContent == '标题一'), isTrue);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.unorderedList), isTrue);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.table && b.explicitTitle == null), isTrue);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.math), isTrue);
    expect(doc.footnotes['1'], '脚注说明。');
    expect(doc.taskLists.length, 2);
    expect(doc.taskLists[1].title, '执行计划');

    // Fence-safe single code block, single table, and unclosed single code block keep explicit titles.
    final refCode = doc.blocks.firstWhere((b) => b.explicitTitle == '原始语法参考');
    expect(refCode.kind, StudioMarkdownBlockKind.code);
    expect(refCode.rawContent, contains('<title=内层示例>'));

    final singleTable = doc.blocks.firstWhere((b) => b.explicitTitle == '单表');
    expect(singleTable.kind, StudioMarkdownBlockKind.table);

    final autoClosed = doc.blocks.firstWhere((b) => b.explicitTitle == '自动闭合');
    expect(autoClosed.kind, StudioMarkdownBlockKind.code);
    expect(doc.blocks.any((b) => b.kind == StudioMarkdownBlockKind.paragraph && b.rawContent == '后续可见正文'), isTrue);

    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      StudioSkinScope(
        skin: FlatStudioSkin(palette: StudioSkinPalette.light),
        child: FluentApp(
          theme: FluentThemeData.light(),
          home: const ScaffoldPage(
            content: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: StudioMarkdown(text: xmlMd),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Stray closing tags and wrapper title vanish; inner elements keep their own chips and prose.
    expect(find.text('混合区'), findsNothing);
    expect(find.textContaining('</title'), findsNothing);
    expect(find.text('标题一'), findsOneWidget);
    expect(find.text('[1]'), findsOneWidget);
    expect(find.text('公式'), findsOneWidget);
    expect(find.text('单表'), findsOneWidget);
    expect(find.text('原始语法参考'), findsOneWidget);
    expect(find.text('自动闭合'), findsOneWidget);
    expect(find.text('后续可见正文'), findsOneWidget);

    await tester.tap(find.text('公式'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioMathFormulaView), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('adaptive layout shells respond to local container constraints', (
    tester,
  ) async {
    expect(classifyStudioWidth(400), StudioWindowClass.compact);
    expect(classifyStudioWidth(700), StudioWindowClass.medium);
    expect(classifyStudioWidth(1000), StudioWindowClass.expanded);
    expect(classifyStudioWidth(1400), StudioWindowClass.large);

    // Compact AdaptiveMasterDetail shows master only unless showDetailOnCompact is true.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 480,
            height: 300,
            child: AdaptiveMasterDetail(
              master: Text('MasterPane'),
              detail: Text('DetailPane'),
              showDetailOnCompact: false,
            ),
          ),
        ),
      ),
    );
    expect(find.text('MasterPane'), findsOneWidget);
    expect(find.text('DetailPane'), findsNothing);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 480,
            height: 300,
            child: AdaptiveMasterDetail(
              master: Text('MasterPane'),
              detail: Text('DetailPane'),
              showDetailOnCompact: true,
            ),
          ),
        ),
      ),
    );
    expect(find.text('MasterPane'), findsNothing);
    expect(find.text('DetailPane'), findsOneWidget);

    // Medium+ width renders both panes side by side.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 900,
            height: 300,
            child: AdaptiveMasterDetail(
              master: Text('MasterPane'),
              detail: Text('DetailPane'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('MasterPane'), findsOneWidget);
    expect(find.text('DetailPane'), findsOneWidget);

    // AdaptiveSupportingPane stacks at 500, splits at 1000, and hides when disabled.
    for (final width in [500.0, 1000.0]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: width,
              height: 400,
              child: const AdaptiveSupportingPane(
                primary: Text('PrimaryWork'),
                supporting: Text('SupportSide'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('PrimaryWork'), findsOneWidget);
      expect(find.text('SupportSide'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 1000,
            height: 400,
            child: AdaptiveSupportingPane(
              primary: Text('PrimaryWork'),
              supporting: Text('SupportSide'),
              showSupporting: false,
            ),
          ),
        ),
      ),
    );
    expect(find.text('PrimaryWork'), findsOneWidget);
    expect(find.text('SupportSide'), findsNothing);

    // BentoGridLayout wraps multi-span tiles cleanly across 1, 2, and 4 columns.
    for (final width in [400.0, 700.0, 1000.0]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: width,
                child: const BentoGridLayout(
                  items: [
                    BentoGridItem(columnSpan: 2, minHeight: 60, child: Text('HeroTile')),
                    BentoGridItem(columnSpan: 1, minHeight: 40, child: Text('TileA')),
                    BentoGridItem(columnSpan: 1, minHeight: 40, child: Text('TileB')),
                    BentoGridItem(columnSpan: 2, minHeight: 40, child: Text('WideTile')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('HeroTile'), findsOneWidget);
      expect(find.text('TileA'), findsOneWidget);
      expect(find.text('TileB'), findsOneWidget);
      expect(find.text('WideTile'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('KernelGridCanvas places areas proportionally, nests inside scroll views, and collapses on narrow widths',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    // 1. Bounded 1200x800 grid with gap=0 verifies exact 1-based placement.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 1200,
            height: 800,
            child: KernelGridCanvas(
              columns: 12,
              rows: 8,
              gap: 0,
              items: const [
                KernelGridArea(col: 5, row: 1, colSpan: 4, rowSpan: 2, child: ColoredBox(color: Color(0xFF112233), child: Text('Box2'))),
                KernelGridArea(col: 2, row: 3, colSpan: 2, rowSpan: 4, child: ColoredBox(color: Color(0xFF223344), child: Text('Box1'))),
                KernelGridArea(col: 10, row: 3, colSpan: 2, rowSpan: 4, child: ColoredBox(color: Color(0xFF334455), child: Text('Box3'))),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getRect(find.ancestor(of: find.text('Box2'), matching: find.byType(ColoredBox)).first), const Rect.fromLTWH(400, 0, 400, 200));
    expect(tester.getRect(find.ancestor(of: find.text('Box1'), matching: find.byType(ColoredBox)).first), const Rect.fromLTWH(100, 200, 200, 400));
    expect(tester.getRect(find.ancestor(of: find.text('Box3'), matching: find.byType(ColoredBox)).first), const Rect.fromLTWH(900, 200, 200, 400));
    expect(tester.takeException(), isNull);

    // 2. Unbounded height inside SingleChildScrollView + nested KernelGridCanvas.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SingleChildScrollView(
          child: SizedBox(
            width: 800,
            child: KernelGridCanvas(
              columns: 12,
              rows: 8,
              gap: 8,
              items: [
                KernelGridArea(
                  col: 1,
                  row: 1,
                  colSpan: 4,
                  rowSpan: 8,
                  child: KernelGridCanvas(
                    columns: 4,
                    rows: 8,
                    gap: 4,
                    items: const [
                      KernelGridArea(col: 1, row: 1, colSpan: 4, rowSpan: 2, child: Text('NestedTop')),
                      KernelGridArea(col: 1, row: 3, colSpan: 4, rowSpan: 6, child: Text('NestedBody')),
                    ],
                  ),
                ),
                const KernelGridArea(col: 5, row: 1, colSpan: 8, rowSpan: 8, child: Text('MainPane')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('NestedTop'), findsOneWidget);
    expect(find.text('NestedBody'), findsOneWidget);
    expect(find.text('MainPane'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 3. Collapses into a vertical Column when width <= 420.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 360,
            child: const KernelGridCanvas(
              columns: 12,
              rows: 8,
              gap: 8,
              items: [
                KernelGridArea(col: 1, row: 1, colSpan: 6, rowSpan: 4, child: Text('First')),
                KernelGridArea(col: 7, row: 1, colSpan: 6, rowSpan: 4, child: Text('Second')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Column), findsOneWidget);
    expect(tester.getTopLeft(find.text('Second')).dy, greaterThan(tester.getTopLeft(find.text('First')).dy));
    expect(tester.takeException(), isNull);

    // 4. Narrow bounded viewport wraps collapsed Column in SingleChildScrollView without clipping errors.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 360,
            height: 80,
            child: const KernelGridCanvas(
              columns: 24,
              rows: 12,
              gap: 8,
              header: Text('CompactHeader'),
              items: [
                KernelGridArea(col: 1, row: 1, colSpan: 6, rowSpan: 4, child: SizedBox(height: 50, child: Text('ItemA'))),
                KernelGridArea(col: 7, row: 1, colSpan: 6, rowSpan: 4, child: SizedBox(height: 50, child: Text('ItemB'))),
                KernelGridArea(col: 13, row: 1, colSpan: 6, rowSpan: 4, child: SizedBox(height: 50, child: Text('ItemC'))),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('CompactHeader'), findsOneWidget);
    expect(find.text('ItemC'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 5. Header renders cleanly in both bounded and unbounded 2D grid modes.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 800,
            height: 400,
            child: const KernelGridCanvas(
              columns: 12,
              rows: 8,
              gap: 6,
              header: Text('BoundedHeader'),
              items: [
                KernelGridArea(col: 1, row: 1, colSpan: 6, rowSpan: 8, child: Text('LeftCell')),
                KernelGridArea(col: 7, row: 1, colSpan: 6, rowSpan: 8, child: Text('RightCell')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('BoundedHeader'), findsOneWidget);
    expect(tester.getTopLeft(find.text('LeftCell')).dy, greaterThan(tester.getTopLeft(find.text('BoundedHeader')).dy));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: const SingleChildScrollView(
          child: SizedBox(
            width: 800,
            child: KernelGridCanvas(
              columns: 12,
              rows: 8,
              gap: 6,
              header: Text('UnboundedHeader'),
              items: [
                KernelGridArea(col: 1, row: 1, colSpan: 12, rowSpan: 4, child: Text('BodyCell')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('UnboundedHeader'), findsOneWidget);
    expect(tester.getTopLeft(find.text('BodyCell')).dy, greaterThan(tester.getTopLeft(find.text('UnboundedHeader')).dy));
    expect(tester.takeException(), isNull);

    // 6. Nested sub-grid with compactBreakpoint=0 keeps 2D placement even at 100px width.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 100,
            height: 120,
            child: const KernelGridCanvas(
              columns: 3,
              rows: 4,
              gap: 4,
              minRowExtent: 24,
              compactBreakpoint: 0,
              items: [
                KernelGridArea(col: 2, row: 3, colSpan: 2, rowSpan: 2, child: ColoredBox(color: Color(0xFF445566), child: Text('Sub'))),
              ],
            ),
          ),
        ),
      ),
    );
    final subRect = tester.getRect(find.ancestor(of: find.text('Sub'), matching: find.byType(ColoredBox)).first);
    expect(subRect.left, greaterThan(25));
    expect(subRect.top, greaterThan(50));
    expect(tester.takeException(), isNull);

    // 7. Dense 24-column grid clamps excessive gap so cells keep positive width.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 500,
            height: 300,
            child: const KernelGridCanvas(
              columns: 24,
              rows: 12,
              gap: 16,
              items: [
                KernelGridArea(col: 1, row: 1, colSpan: 3, rowSpan: 4, child: ColoredBox(color: Color(0xFF113355), child: Text('Dense'))),
              ],
            ),
          ),
        ),
      ),
    );
    final denseRect = tester.getRect(find.ancestor(of: find.text('Dense'), matching: find.byType(ColoredBox)).first);
    expect(denseRect.width, greaterThan(40));
    expect(tester.takeException(), isNull);
  });
}
