import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapControlHost(KernelRuntimeController controller, Widget child,
    {ValueChanged<KernelNodeSelectedEvent>? onNodeSelected}) {
  return StudioSkinScope(
    skin: FlatStudioSkin(palette: StudioSkinPalette.light),
    child: FluentApp(
      theme: FluentThemeData.light(),
      home: KernelAppShell(
        controller: controller,
        onNodeSelected: onNodeSelected,
        child: ScaffoldPage(
          content: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('resolveKernelControlId enforces explicit-first precedence and ASCII fallback', () {
    expect(
      resolveKernelControlId(
        id: 'explicit_id',
        key: const ValueKey<String>('key_id'),
        label: 'Save Changes',
        fallbackPrefix: 'kernel_button',
      ),
      'explicit_id',
    );
    expect(
      resolveKernelControlId(
        key: const ValueKey<String>('key_id'),
        label: 'Save Changes',
        fallbackPrefix: 'kernel_button',
      ),
      'key_id',
    );
    expect(
      resolveKernelControlId(
        label: 'Save Changes!',
        fallbackPrefix: 'kernel_button',
      ),
      'save_changes',
    );
    expect(
      resolveKernelControlId(
        label: '中文按钮',
        fallbackPrefix: 'kernel_button',
      ),
      'kernel_button',
    );
  });

  testWidgets('all 21 Kernel* controls register, carry prompt metadata, and support headless actions without double taps',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = KernelRuntimeController(enabled: true, appTitle: 'Controls Lab');
    addTearDown(controller.dispose);

    KernelNodeSelectedEvent? selected;
    var primaryTaps = 0;
    var pillSelected = false;
    var toggleChecked = false;
    var switchChecked = false;
    bool? checkboxChecked = false;
    String radioVal = 'a';
    var textVal = '';
    var passwordVal = '';
    int? numberVal = 5;
    String? selectVal = 'opt1';
    String suggestVal = '';
    double sliderVal = 20;
    var alertsClosed = 0;
    var tileSelected = false;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return _wrapControlHost(
            controller,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KernelChromeBar(
                  id: 'top_bar',
                  label: 'Top Header',
                  prompt: 'Global toolbar housing page identity.',
                  child: const Text('Header'),
                ),
                KernelCard(
                  id: 'main_card',
                  label: 'Main Card',
                  prompt: 'Primary form card grouping controls for user settings.',
                  sourceRef: 'lib/settings.dart:42',
                  mask: const KernelMask(shape: KernelMaskShapeKind.round, radius: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KernelButton.primary(
                        id: 'save_btn',
                        label: 'Save Settings',
                        prompt: 'Persists edited configuration to disk.',
                        sourceRef: 'lib/settings.dart:50',
                        onPressed: () => primaryTaps += 1,
                        child: const Text('Save Settings'),
                      ),
                      KernelTogglePill(
                        id: 'mode_pill',
                        label: 'Focus Pill',
                        prompt: 'Switches compact view mode.',
                        selected: pillSelected,
                        onPressed: () => setState(() => pillSelected = !pillSelected),
                        child: const Text('Focus'),
                      ),
                      KernelToggleButton(
                        id: 'pin_btn',
                        label: 'Pin',
                        prompt: 'Pins the current card to top.',
                        checked: toggleChecked,
                        onChanged: (v) => setState(() => toggleChecked = v),
                        child: const Text('Pin'),
                      ),
                      KernelSwitch(
                        id: 'auto_sync',
                        label: 'Auto Sync',
                        prompt: 'Enables automatic background sync.',
                        checked: switchChecked,
                        onChanged: (v) => setState(() => switchChecked = v),
                      ),
                      KernelCheckbox(
                        id: 'agree_chk',
                        label: 'Agree',
                        prompt: 'Confirms terms acceptance.',
                        checked: checkboxChecked,
                        onChanged: (v) => setState(() => checkboxChecked = v),
                      ),
                      RadioGroup<String>(
                        groupValue: radioVal,
                        onChanged: (v) {
                          if (v != null) setState(() => radioVal = v);
                        },
                        child: Row(
                          children: [
                            KernelRadio<String>(
                              id: 'radio_a',
                              label: 'Option A',
                              prompt: 'Selects preset A.',
                              value: 'a',
                            ),
                            KernelRadio<String>(
                              id: 'radio_b',
                              label: 'Option B',
                              prompt: 'Selects preset B.',
                              value: 'b',
                            ),
                          ],
                        ),
                      ),
                      KernelTextField(
                        id: 'note_input',
                        label: 'Quick Note',
                        prompt: 'Captures session notes.',
                        onChanged: (v) => textVal = v,
                      ),
                      KernelPasswordField(
                        id: 'api_secret',
                        label: 'Secret Token',
                        prompt: 'Masked credential input.',
                        onChanged: (v) => passwordVal = v,
                      ),
                      KernelNumberField<int>(
                        id: 'limit_num',
                        label: 'Retry Limit',
                        prompt: 'Maximum retry count between 1 and 10.',
                        value: numberVal,
                        min: 1,
                        max: 10,
                        onChanged: (v) => setState(() => numberVal = v),
                      ),
                      KernelSelect<String>(
                        id: 'tier_select',
                        label: 'Tier',
                        prompt: 'Chooses workspace subscription tier.',
                        value: selectVal,
                        items: const [
                          ComboBoxItem(value: 'opt1', child: Text('One')),
                          ComboBoxItem(value: 'opt2', child: Text('Two')),
                        ],
                        onChanged: (v) => setState(() => selectVal = v),
                      ),
                      KernelAutoSuggest<String>(
                        id: 'tag_suggest',
                        label: 'Tag Search',
                        prompt: 'Searches or adds category tags.',
                        items: [
                          AutoSuggestBoxItem(value: 'alpha', label: 'Alpha'),
                          AutoSuggestBoxItem(value: 'beta', label: 'Beta'),
                        ],
                        onChanged: (v, _) => suggestVal = v,
                      ),
                      KernelSlider(
                        id: 'volume_slider',
                        label: 'Volume',
                        prompt: 'Adjusts playback gain (0..100).',
                        value: sliderVal,
                        min: 0,
                        max: 100,
                        onChanged: (v) => setState(() => sliderVal = v),
                      ),
                      KernelProgressBar(
                        id: 'sync_progress',
                        label: 'Sync Progress',
                        prompt: 'Shows current upload percentage (0..100).',
                        value: 65,
                        animate: false,
                      ),
                      const KernelBadge(
                        id: 'status_badge',
                        label: 'Live',
                        prompt: 'Indicates active connection state.',
                        child: Text('LIVE'),
                      ),
                      KernelAlert(
                        id: 'warn_alert',
                        label: 'Quota Warning',
                        prompt: 'Alerts user when nearing limit.',
                        title: const Text('Warning'),
                        onClose: () => alertsClosed += 1,
                      ),
                      KernelWell(
                        id: 'summary_well',
                        label: 'Summary Well',
                        prompt: 'Quiet recessed container for secondary info.',
                        child: const Text('Summary'),
                      ),
                      const KernelExpander(
                        id: 'details_exp',
                        label: 'Advanced Details',
                        prompt: 'Hides advanced settings by default.',
                        header: Text('Advanced'),
                        content: Text('Body'),
                      ),
                      KernelListTile.selectable(
                        id: 'row_1',
                        label: 'First Row',
                        prompt: 'Selectable item row in settings list.',
                        title: const Text('Row 1'),
                        selected: tileSelected,
                        onSelectionChange: (v) => setState(() => tileSelected = v),
                      ),
                      const KernelDialog(
                        id: 'confirm_dlg',
                        label: 'Confirm Dialog',
                        prompt: 'Confirms destructive workspace actions.',
                        title: Text('Confirm'),
                        content: Text('Proceed?'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            onNodeSelected: (evt) => selected = evt,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    // Verify human tap on KernelButton fires onPressed exactly ONCE (zero duplicate gesture contention).
    await tester.tap(find.text('Save Settings'));
    await tester.pump();
    expect(primaryTaps, 1);

    // Comment mode pick emits both control prompt/sourceRef and ancestor prompt!
    controller.setMode(KernelRuntimeMode.comment);
    await tester.pump();
    await tester.tap(find.text('Save Settings'), warnIfMissed: false);
    await tester.pump();
    expect(selected, isNotNull);
    expect(selected!.instanceId, 'save_btn#0');
    expect(selected!.prompt, 'Persists edited configuration to disk.');
    expect(selected!.sourceRef, 'lib/settings.dart:50');
    expect(selected!.parentPath.last.instanceId, 'main_card#0');
    expect(selected!.parentPath.last.prompt, 'Primary form card grouping controls for user settings.');

    // Exiting comment mode clears selected and hovered highlights.
    controller.setMode(KernelRuntimeMode.operate);
    await tester.pump();
    expect(controller.selectedInstanceId, isNull);
    expect(controller.highlightedInstanceId, isNull);

    // Default Tree.snapshot without rootInstanceId preserves sibling roots via virtual shell node.
    final fullSnapJson = controller.buildTreeSnapshot(depth: 4).toJson();
    final fullRoot = fullSnapJson['root']! as Map<String, Object?>;
    expect(fullRoot['instanceId'], 'kernel_app_shell#root');
    expect(fullRoot['component'], 'KernelAppShell');
    final rootChildren = (fullRoot['children']! as List<Object?>)
        .cast<Map<String, Object?>>();
    expect(
      rootChildren.map((c) => c['instanceId']).toList(),
      containsAll(<String>['top_bar#0', 'main_card#0']),
    );
    expect(fullSnapJson.toString(), contains('Persists edited configuration to disk.'));
    expect(fullSnapJson.toString(), contains('65%'));

    final shallowRoot = (controller.buildTreeSnapshot(depth: 0).toJson())['root']!
        as Map<String, Object?>;
    expect(shallowRoot['childCount'], 2);
    expect(shallowRoot.containsKey('children'), isFalse);

    // Tree.snapshot carries prompt metadata and live values.
    final snapJson = controller
        .buildTreeSnapshot(depth: 4, rootInstanceId: 'main_card#0')
        .toJson();
    expect(snapJson.toString(), contains('Persists edited configuration to disk.'));
    expect(snapJson.toString(), contains('65%'));

    // Headless Action.perform drives every interactive control directly.
    expect(await controller.performAction('save_btn#0', KernelNodeActionKind.tap), isTrue);
    expect(primaryTaps, 2);

    expect(await controller.performAction('mode_pill#0', KernelNodeActionKind.toggle), isTrue);
    await tester.pump();
    expect(pillSelected, isTrue);

    expect(await controller.performAction('pin_btn#0', KernelNodeActionKind.toggle), isTrue);
    await tester.pump();
    expect(toggleChecked, isTrue);

    expect(await controller.performAction('auto_sync#0', KernelNodeActionKind.toggle), isTrue);
    await tester.pump();
    expect(switchChecked, isTrue);

    expect(await controller.performAction('agree_chk#0', KernelNodeActionKind.toggle), isTrue);
    await tester.pump();
    expect(checkboxChecked, isTrue);

    expect(await controller.performAction('radio_b#0', KernelNodeActionKind.select), isTrue);
    await tester.pump();
    expect(radioVal, 'b');

    expect(await controller.performAction('note_input#0', KernelNodeActionKind.input, value: 'hello'), isTrue);
    expect(textVal, 'hello');

    expect(await controller.performAction('api_secret#0', KernelNodeActionKind.input, value: 'secret'), isTrue);
    expect(passwordVal, 'secret');
    final pwSnap = controller
        .buildTreeSnapshot(depth: 4, rootInstanceId: 'main_card#0')
        .toJson();
    expect(pwSnap.toString(), contains('******'));
    expect(pwSnap.toString(), isNot(contains('"value": "secret"')));

    expect(await controller.performAction('limit_num#0', KernelNodeActionKind.input, value: 99), isTrue);
    await tester.pump();
    expect(numberVal, 10);

    expect(await controller.performAction('tier_select#0', KernelNodeActionKind.select, value: 'opt2'), isTrue);
    await tester.pump();
    expect(selectVal, 'opt2');

    expect(await controller.performAction('tag_suggest#0', KernelNodeActionKind.input, value: 'alp'), isTrue);
    expect(suggestVal, 'alp');

    expect(await controller.performAction('volume_slider#0', KernelNodeActionKind.input, value: 150), isTrue);
    await tester.pump();
    expect(sliderVal, 100.0);

    expect(await controller.performAction('warn_alert#0', KernelNodeActionKind.tap), isTrue);
    expect(alertsClosed, 1);

    expect(await controller.performAction('row_1#0', KernelNodeActionKind.select, value: true), isTrue);
    await tester.pumpAndSettle();
    expect(tileSelected, isTrue);

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('clears stale highlight overlay automatically when highlighted node unmounts',
      (WidgetTester tester) async {
    final controller = KernelRuntimeController(enabled: true, appTitle: 'Overlay Cleanup Lab');
    addTearDown(controller.dispose);
    final showButton = ValueNotifier<bool>(true);
    addTearDown(showButton.dispose);

    await tester.pumpWidget(
      _wrapControlHost(
        controller,
        ValueListenableBuilder<bool>(
          valueListenable: showButton,
          builder: (BuildContext context, bool visible, Widget? _) {
            if (!visible) return const SizedBox.shrink();
            return KernelButton.primary(
              id: 'ephemeral_btn',
              label: 'Ephemeral Action',
              prompt: 'Temporary action button removed on state change.',
              onPressed: () {},
              child: const Text('Ephemeral Action'),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final overlayPaintFinder = find.descendant(
      of: find.byType(KernelAppShell),
      matching: find.byWidgetPredicate(
        (Widget w) =>
            w is CustomPaint &&
            w.painter != null &&
            w.painter.runtimeType.toString().contains('KernelHighlightPainter'),
      ),
    );
    expect(overlayPaintFinder, findsNothing);

    expect(controller.highlight('ephemeral_btn#0'), isTrue);
    await tester.pump();
    expect(controller.highlightedInstanceId, 'ephemeral_btn#0');
    expect(overlayPaintFinder, findsOneWidget);

    showButton.value = false;
    await tester.pump();
    await tester.pump();
    expect(controller.selectedInstanceId, isNull);
    expect(controller.highlightedInstanceId, isNull);
    expect(overlayPaintFinder, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
