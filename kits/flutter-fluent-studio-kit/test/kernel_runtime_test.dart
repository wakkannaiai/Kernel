import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapTestSurface(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 800,
        height: 600,
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('stays dormant by default and passes clicks straight through', (WidgetTester tester) async {
    var tapped = 0;
    KernelNodeSelectedEvent? selected;

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          onNodeSelected: (evt) => selected = evt,
          child: KernelNode(
            id: 'submit_btn',
            component: 'StudioFilledButton',
            label: 'Submit',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapped += 1,
              child: const SizedBox(width: 120, height: 48),
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(40, 20));
    await tester.pump();
    expect(tapped, 1);
    expect(selected, isNull);
  });

  testWidgets('operate mode passes clicks; comment mode absorbs clicks and picks deepest node',
      (WidgetTester tester) async {
    final controller = KernelRuntimeController(enabled: true, appTitle: 'Demo App');
    var tapped = 0;
    KernelNodeSelectedEvent? selected;
    final events = <Map<String, Object?>>[];
    controller.addEventListener(events.add);

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          onNodeSelected: (evt) => selected = evt,
          child: KernelNode(
            id: 'card',
            component: 'StudioCard',
            label: 'Checkout Card',
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: KernelNode(
                id: 'pay_btn',
                component: 'StudioFilledButton',
                label: 'Pay Now',
                prompt: 'Primary checkout confirmation CTA',
                sourceRef: 'ui/checkout.dart:24',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapped += 1,
                  child: const SizedBox(width: 120, height: 48),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Operate mode: gesture hits business callback directly.
    await tester.tapAt(const Offset(50, 36));
    await tester.pump();
    expect(tapped, 1);
    expect(selected, isNull);

    // Comment mode: absorbs click, selects deepest node, emits thin parentPath event.
    controller.setMode(KernelRuntimeMode.comment);
    await tester.pump();
    await tester.tapAt(const Offset(50, 36));
    await tester.pump();

    expect(tapped, 1);
    expect(selected, isNotNull);
    expect(selected!.nodeId, 'pay_btn');
    expect(selected!.instanceId, 'pay_btn#0');
    expect(selected!.parentPath.length, 1);
    expect(selected!.parentPath.first.instanceId, 'card#0');
    expect(events.any((e) => e['event'] == 'Overlay.nodeSelected'), isTrue);

    controller.dispose();
  });

  testWidgets('allocates distinct instanceIds, truncates snapshot depth, inspects 6 facets, and runs actions',
      (WidgetTester tester) async {
    final controller = KernelRuntimeController(
      enabled: true,
      appTitle: 'Orders',
      route: '/orders',
      artStyle: 'swiss_fluent',
      colorStyle: 'monochrome_neutral',
      initialState: <String, Object?>{'filter': 'open'},
    );
    var secondActionCalls = 0;

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'list',
            component: 'BentoGridLayout',
            label: 'Orders List',
            child: Stack(
              children: <Widget>[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    KernelNode(
                      id: 'order_card',
                      component: 'StudioCard',
                      label: 'Order 1',
                      prompt: 'First order card',
                      sourceRef: 'ui/orders.dart:10',
                      bindKey: 'filter',
                      stateReader: () => const KernelNodeStateSnapshot(
                        textPreview: 'Order #1001',
                        overflowXPx: 18.4,
                        forensicStyles: <String, String>{'fontSize': '14px'},
                      ),
                      child: const SizedBox(width: 200, height: 60),
                    ),
                    KernelNode(
                      id: 'order_card',
                      component: 'StudioFilledButton',
                      label: 'Tiny',
                      onAction: (action, value) {
                        if (action == KernelNodeActionKind.tap) {
                          secondActionCalls += 1;
                          return true;
                        }
                        return false;
                      },
                      child: const SizedBox(width: 20, height: 20),
                    ),
                    const KernelNode(
                      id: 'ghost',
                      component: 'StudioCard',
                      child: SizedBox(width: 0, height: 10),
                    ),
                  ],
                ),
                // Overlay sibling covering center of order_card#0 (100, 30)
                const Positioned(
                  left: 0,
                  top: 0,
                  child: KernelNode(
                    id: 'blocker',
                    component: 'StudioInfoBar',
                    label: 'Banner',
                    child: SizedBox(width: 200, height: 60),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Depth-bounded Tier-1 snapshot
    final shallow = controller.buildTreeSnapshot(depth: 0).toJson();
    final rootNode = shallow['root']! as Map<String, Object?>;
    expect(rootNode['childCount'], 4);
    expect(rootNode.containsKey('children'), isFalse);

    // Tier-2 6-facet inspection on order_card#0
    final inspect0 = controller.inspectNode('order_card#0', includeForensic: true)!.toJson();
    final identity0 = inspect0['identity']! as Map<String, Object?>;
    final semantics0 = inspect0['semantics']! as Map<String, Object?>;
    final visual0 = inspect0['visual']! as Map<String, Object?>;
    final anomalies0 = (inspect0['anomalies']! as List<Object?>).cast<Map<String, Object?>>();
    expect(identity0['instanceId'], 'order_card#0');
    expect(identity0['prompt'], 'First order card');
    expect(identity0['sourceRef'], 'ui/orders.dart:10');
    expect((semantics0['boundState']! as Map<String, Object?>)['value'], 'open');
    expect((visual0['forensicStyles']! as Map<String, Object?>)['fontSize'], '14px');
    final codes0 = anomalies0.map((a) => a['code']).toList();
    expect(codes0, contains('OVERFLOW_X'));
    expect(codes0, contains('OCCLUDED'));

    // Tiny hit target & zero size anomalies
    final inspect1 = controller.inspectNode('order_card#1')!.toJson();
    final codes1 = ((inspect1['anomalies']! as List<Object?>).cast<Map<String, Object?>>())
        .map((a) => a['code'])
        .toList();
    expect(codes1, contains('TINY_HIT_TARGET'));

    final inspectZero = controller.inspectNode('ghost#0')!.toJson();
    final codesZero = ((inspectZero['anomalies']! as List<Object?>).cast<Map<String, Object?>>())
        .map((a) => a['code'])
        .toList();
    expect(codesZero, contains('ZERO_SIZE'));

    // Headless action via RPC
    final rpcRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'r1',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'order_card#1', 'action': 'tap'},
    });
    expect(rpcRes['ok'], isTrue);
    expect(secondActionCalls, 1);

    controller.dispose();
  });

  test('loopback HTTP + WebSocket bridge enforces token and pushes Overlay.nodeSelected', () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final controller = KernelRuntimeController(enabled: false, appTitle: 'Bridge Test');
    controller.registerNode(
      nodeId: 'save_btn',
      component: 'StudioFilledButton',
      role: KernelNodeRole.button,
      key: GlobalKey(),
      depth: 0,
      label: 'Save',
    );
    final bridge = createKernelRuntimeBridge(
      controller,
      const KernelBridgeConfig(port: 0, token: 'secret-token'),
    );
    await bridge.start();
    final port = bridge.boundPort!;
    expect(port, greaterThan(0));

    final httpClient = HttpClient();
    try {
      // Unauthorized HTTP request -> 401
      final unauthReq = await httpClient.post('127.0.0.1', port, '/rpc');
      unauthReq.headers.contentType = ContentType.json;
      unauthReq.write(jsonEncode(<String, Object?>{'id': '1', 'method': 'Overlay.enable'}));
      final unauthRes = await unauthReq.close();
      expect(unauthRes.statusCode, HttpStatus.unauthorized);
      await unauthRes.drain<void>();

      // Authorized HTTP request -> enables overlay and sets comment mode
      Future<Map<String, Object?>> postRpc(Map<String, Object?> body) async {
        final req = await httpClient.post('127.0.0.1', port, '/rpc');
        req.headers.contentType = ContentType.json;
        req.headers.set('x-kernel-token', 'secret-token');
        req.write(jsonEncode(body));
        final res = await req.close();
        expect(res.statusCode, HttpStatus.ok);
        final text = await utf8.decoder.bind(res).join();
        return Map<String, Object?>.from(jsonDecode(text) as Map);
      }

      final enableRes = await postRpc(<String, Object?>{'id': '2', 'method': 'Overlay.enable'});
      expect(enableRes['ok'], isTrue);
      final modeRes = await postRpc(<String, Object?>{
        'id': '3',
        'method': 'Overlay.setMode',
        'params': <String, Object?>{'mode': 'comment'},
      });
      expect((modeRes['result']! as Map)['mode'], 'comment');

      // WebSocket receives pushed Overlay.nodeSelected event
      final ws = await WebSocket.connect('ws://127.0.0.1:$port/ws?token=secret-token');
      final completer = Completer<Map<String, Object?>>();
      ws.listen((Object? data) {
        final decoded = Map<String, Object?>.from(jsonDecode(data! as String) as Map);
        if (decoded['event'] == 'Overlay.nodeSelected' && !completer.isCompleted) {
          completer.complete(decoded);
        }
      });

      controller.selectInstance('save_btn#0');
      final pushed = await completer.future.timeout(const Duration(seconds: 2));
      expect((pushed['params']! as Map)['instanceId'], 'save_btn#0');
      await ws.close();
    } finally {
      httpClient.close(force: true);
      await bridge.stop();
      controller.dispose();
      HttpOverrides.global = prevOverrides;
    }
  });

  test('supports KUIP 1.0 Protocol.handshake, monotonic treeRevision, enabled=false, and capability gating', () async {
    final controller = KernelRuntimeController(
      appTitle: 'KUIP Demo',
      sourceFile: 'demo.kui',
      allowOperate: false,
      allowOverlay: false,
    );
    final rev0 = controller.treeRevision;
    controller.registerNode(
      nodeId: 'btn',
      component: 'StudioFilledButton',
      role: KernelNodeRole.button,
      key: GlobalKey(),
      depth: 0,
      label: 'Run',
      actionHandler: (action, value) => true,
    );
    expect(controller.treeRevision, greaterThan(rev0));

    final handshake = await controller.handleRpcRequest(<String, Object?>{
      'id': 'h1',
      'method': 'Protocol.handshake',
    });
    expect(handshake['ok'], isTrue);
    final hr = handshake['result']! as Map<String, Object?>;
    expect(hr['protocol'], 'kuip');
    expect(hr['version'], kKuipProtocolVersion);
    expect(hr['sourceFile'], 'demo.kui');
    expect(hr['treeRevision'], controller.treeRevision);
    final caps = hr['capabilities']! as Map<String, Object?>;
    expect(caps['operate'], isFalse);
    expect(caps['overlay'], isFalse);

    final overlayBlocked = await controller.handleRpcRequest(<String, Object?>{
      'id': 'o1',
      'method': 'Overlay.enable',
    });
    expect(overlayBlocked['ok'], isFalse);
    expect(overlayBlocked['error'], contains('overlay capability is disabled'));

    final operateBlocked = await controller.handleRpcRequest(<String, Object?>{
      'id': 'a1',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'btn#0', 'action': 'tap'},
    });
    expect(operateBlocked['ok'], isFalse);
    expect(operateBlocked['error'], contains('operate capability is disabled'));

    final snap = await controller.handleRpcRequest(<String, Object?>{
      'id': 't1',
      'method': 'Tree.snapshot',
    });
    expect((snap['result']! as Map<String, Object?>)['treeRevision'], controller.treeRevision);

    final disabledBridge = createKernelRuntimeBridge(
      controller,
      const KernelBridgeConfig(port: 0, token: 'tok', enabled: false),
    );
    await disabledBridge.start();
    expect(disabledBridge.boundPort, isNull);
    await disabledBridge.stop();

    controller.allowOperate = true;
    final opOk = await controller.handleRpcRequest(<String, Object?>{
      'id': 'a2',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'btn#0', 'action': 'tap'},
    });
    expect(opOk['ok'], isTrue);
    expect(
      (opOk['result']! as Map<String, Object?>)['treeRevision'],
      greaterThan((snap['result']! as Map<String, Object?>)['treeRevision']! as int),
    );
    controller.dispose();
  });

  test('supports strict-modal KernelModalRouteStack and KUIP Navigation.* RPCs', () async {
    var exitCount = 0;
    final routeStack = KernelModalRouteStack(
      main: 'orders.default',
      nodes: const <String, KernelRouteNodeDef>{
        'orders': KernelRouteNodeDef(file: 'pages/orders.kui', title: 'Orders'),
        'detail': KernelRouteNodeDef(file: 'pages/detail.kui', title: 'Detail'),
      },
      edges: const <KernelRouteEdge>[
        KernelRouteEdge(
          from: 'orders.selectOrder',
          op: 'push',
          to: 'detail.open',
          map: <String, String>{'id': 'orderId'},
        ),
        KernelRouteEdge(
          from: 'detail.done',
          op: 'pop',
          returnTo: 'orders.onUpdated',
          map: <String, String>{'updatedId': 'orderId'},
        ),
        KernelRouteEdge(from: 'orders.quit', op: 'pop'),
      ],
      onProcessExit: () => exitCount += 1,
      activationStack: KernelActivationStack(),
      activatableFactory: (nodeId, depth) => KernelActivatable(
        activationId: '$nodeId@$depth',
        layer: depth == 1 ? KernelActivationLayerKind.page : KernelActivationLayerKind.modal,
        modal: true,
      ),
    );

    final events = <String>[];
    final controller = KernelRuntimeController(
      appTitle: 'Modal App',
      navigationDelegate: routeStack,
      allowOperate: false,
    );
    controller.addEventListener((env) {
      final evt = env['event'] as String?;
      if (evt != null) events.add(evt);
    });

    final hs = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n1',
      'method': 'Protocol.handshake',
    });
    final hsResult = hs['result']! as Map<String, Object?>;
    expect(hsResult['sourceFile'], 'pages/orders.kui');
    expect((hsResult['capabilities']! as Map<String, Object?>)['navigation'], isTrue);

    final blocked = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n2',
      'method': 'Navigation.triggerExit',
      'params': <String, Object?>{'exitId': 'selectOrder'},
    });
    expect(blocked['ok'], isFalse);

    controller.allowOperate = true;
    final pushRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n3',
      'method': 'Navigation.triggerExit',
      'params': <String, Object?>{
        'exitId': 'selectOrder',
        'payload': <String, Object?>{'orderId': '42'},
      },
    });
    expect(pushRes['ok'], isTrue);
    expect(routeStack.activeFrame?.nodeId, 'detail');
    expect(routeStack.activeFrame?.params['id'], '42');
    expect(controller.buildContext().stackDepth, 2);
    expect(controller.buildContext().sourceFile, 'pages/detail.kui');
    expect(routeStack.activationStack?.isInputBlockedFor('orders@1'), isTrue);

    final retRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n4',
      'method': 'Navigation.triggerExit',
      'params': <String, Object?>{
        'exitId': 'done',
        'payload': <String, Object?>{'orderId': '42'},
      },
    });
    expect(retRes['ok'], isTrue);
    expect(routeStack.activeFrame?.nodeId, 'orders');
    expect(routeStack.activeFrame?.entry, 'onUpdated');
    expect(routeStack.activeFrame?.params['updatedId'], '42');

    final exitRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n5',
      'method': 'Navigation.triggerExit',
      'params': <String, Object?>{'exitId': 'quit'},
    });
    expect(exitRes['ok'], isTrue);
    expect((exitRes['result']! as Map<String, Object?>)['exited'], isTrue);
    expect(exitCount, 1);
    expect(events, contains('Navigation.exited'));

    final resetRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'n6',
      'method': 'Navigation.reset',
    });
    expect(resetRes['ok'], isTrue);
    expect(routeStack.exited, isFalse);
    expect(routeStack.activeFrame?.nodeId, 'orders');

    controller.dispose();
    routeStack.dispose();
  });

  testWidgets('attaches composable IOperatable behaviors to KernelNode with lifecycle, inspect, and RPC',
      (WidgetTester tester) async {
    final commands = <String>[];
    final clickable = KernelClickable(
      command: 'open_task',
      onCommand: (cmd, _) => commands.add(cmd),
    );
    final toggleable = KernelToggleable(
      command: 'toggle_task',
      onCommand: (cmd, _) => commands.add(cmd),
    );
    final focusable = KernelFocusable();
    final hoverable = KernelHoverable(tooltip: 'Task item');
    final controller = KernelRuntimeController(enabled: true, appTitle: 'Behavior Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'task_card',
            component: 'StudioCard',
            label: 'Task 1',
            behaviors: <IOperatable>[clickable, toggleable, focusable, hoverable],
            child: const SizedBox(width: 240, height: 56),
          ),
        ),
      ),
    );

    expect(clickable.attachedNodeId, 'task_card#0');
    expect(toggleable.attachedNodeId, 'task_card#0');
    focusable.focus();

    final toggleRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'op1',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'task_card#0', 'action': 'toggle'},
    });
    expect(toggleRes['ok'], isTrue);
    expect((toggleRes['result']! as Map)['ok'], isTrue);

    final tapRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'op2',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'task_card#0', 'action': 'tap'},
    });
    expect(tapRes['ok'], isTrue);
    expect((tapRes['result']! as Map)['ok'], isTrue);
    expect(commands, <String>['toggle_task', 'open_task']);

    final inspection = controller.inspectNode('task_card#0')!.toJson();
    final semantics = inspection['semantics']! as Map<String, Object?>;
    expect(semantics['behaviors'], <String>['clickable', 'toggleable', 'focusable', 'hoverable']);
    expect(semantics['supportedActions'], <String>['tap', 'toggle']);
    expect(semantics['checked'], isTrue);
    expect(semantics['focused'], isTrue);

    // Unmounting detaches all attached behaviors cleanly.
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(clickable.attachedNodeId, isNull);
    expect(toggleable.attachedNodeId, isNull);
    controller.dispose();
  });

  testWidgets('supports extended 6 behaviors, all-15 host composition, and IExpandable RPC toggle',
      (WidgetTester tester) async {
    final fired = <String>[];
    void record(String cmd, Object? _) => fired.add(cmd);

    final drop = KernelDropTarget(
      acceptedTypes: const <String>['task'],
      command: 'move_task',
      onCommand: record,
    );
    expect(drop.dragEnter('file').ok, isFalse);
    expect(drop.dragOver, isFalse);
    expect(drop.dragEnter('task').ok, isTrue);
    expect(drop.dragOver, isTrue);
    expect(fired, isEmpty);
    expect(drop.dragOverMove('task').ok, isTrue);
    expect(drop.drop('t1', 'task').ok, isTrue);
    expect(drop.dragOver, isFalse);
    expect(drop.lastPayload, 't1');
    expect(drop.dragLeave().ok, isTrue);
    expect(fired, <String>['move_task']);

    final shortcut = KernelShortcutable(
      bindings: const <KernelShortcutBinding>[
        KernelShortcutBinding(keys: 'Ctrl + K', action: 'open_palette'),
      ],
      onCommand: record,
    );
    expect(shortcut.triggerShortcut('ctrl+k').commandTriggered, 'open_palette');
    expect(shortcut.triggerShortcut('open_palette').ok, isTrue);
    expect(shortcut.triggerShortcut('alt+z').ok, isFalse);
    expect(shortcut.lastTriggeredAction, 'open_palette');

    final menu = KernelContextMenuable(
      items: const <KernelContextMenuItemSpec>[
        KernelContextMenuItemSpec(id: 'rename', label: 'Rename', command: 'rename_node'),
        KernelContextMenuItemSpec(id: 'delete', label: 'Delete', disabled: true),
      ],
      onCommand: record,
    );
    final beforeOpen = fired.length;
    expect(menu.openContextMenu(12, 34).ok, isTrue);
    expect(menu.open, isTrue);
    expect(menu.anchor?.x, 12);
    expect(fired.length, beforeOpen);
    expect(menu.selectContextItem('delete').ok, isFalse);
    expect(menu.selectContextItem('missing').ok, isFalse);
    expect(menu.selectContextItem('rename').commandTriggered, 'rename_node');
    expect(menu.open, isFalse);
    expect(menu.anchor, isNull);
    expect(menu.closeContextMenu().ok, isTrue);

    final zoom = KernelZoomPannable(minScale: 0.5, maxScale: 2.0, scale: 1.0);
    expect(zoom.zoomTo(10.0).ok, isTrue);
    expect(zoom.scale, 2.0);
    expect(zoom.zoomBy(-5.0).ok, isTrue);
    expect(zoom.scale, 0.5);
    expect(zoom.panBy(20.0, -15.0).ok, isTrue);
    expect(zoom.panX, 20.0);
    expect(zoom.panY, -15.0);
    expect(zoom.resetViewport().ok, isTrue);
    expect(zoom.scale, 1.0);
    expect(zoom.panX, 0.0);
    expect(zoom.panY, 0.0);
    expect(zoom.zoomTo(double.nan).ok, isFalse);

    final swipe = KernelSwipeable(allowedDirections: const <KernelSwipeDirection>[KernelSwipeDirection.left]);
    expect(swipe.swipe(KernelSwipeDirection.right).ok, isFalse);
    expect(swipe.operate(const KernelUiOperation(kind: KernelUiOperationKind.swipe, value: 'diagonal')).ok, isFalse);
    expect(swipe.swipe(KernelSwipeDirection.left).value, 'left');
    expect(swipe.lastDirection, KernelSwipeDirection.left);

    final hostExpand = KernelExpandable();
    final host = KernelBehaviorHost('omni#0', <IOperatable>[
      KernelClickable(),
      KernelToggleable(),
      KernelTextEditable(),
      KernelSelectable(),
      KernelRangeAdjustable(),
      KernelDraggable(),
      KernelScrollable(),
      KernelFocusable(),
      KernelHoverable(),
      drop,
      hostExpand,
      shortcut,
      menu,
      zoom,
      swipe,
    ]);
    expect(host.listBehaviors().length, 15);
    expect(host.aggregateState().lastSwipeDirection, KernelSwipeDirection.left);
    expect(host.aggregateState().scale, 1.0);
    host.detachAll();
    expect(host.listBehaviors(), isEmpty);

    // Mount a KernelNode with only IExpandable and verify RPC toggle surfaces expanded flag + semantics.
    final expandable = KernelExpandable(expanded: false, command: 'toggle_section', onCommand: record);
    final controller = KernelRuntimeController(enabled: true, appTitle: 'Expandable Test');
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'details_section',
            component: 'StudioExpander',
            label: 'Details',
            behaviors: <IOperatable>[expandable],
            child: const SizedBox(width: 240, height: 48),
          ),
        ),
      ),
    );

    final toggleRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'exp1',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'details_section#0', 'action': 'toggle'},
    });
    expect(toggleRes['ok'], isTrue);
    expect((toggleRes['result']! as Map)['ok'], isTrue);
    expect(expandable.expanded, isTrue);
    expect(fired.contains('toggle_section'), isTrue);

    final inspectJson = controller.inspectNode('details_section#0')!.toJson();
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    expect(semantics['expanded'], isTrue);
    expect(semantics['behaviors'], <String>['expandable']);
    expect(semantics['supportedActions'], <String>['toggle']);

    final snapJson = controller.buildTreeSnapshot().toJson();
    final rootNode = snapJson['root']! as Map<String, Object?>;
    expect(rootNode['flags'], contains('expanded'));

    controller.dispose();
  });

  testWidgets('Flutter controller-backed adapters sync bidirectionally with KernelRuntimeController',
      (WidgetTester tester) async {
    final textCtrl = TextEditingController();
    final textEditable = FlutterTextEditable(controller: textCtrl);
    final expansibleCtrl = ExpansibleController();
    final expandable = FlutterExpandable(controller: expansibleCtrl);
    final scrollCtrl = ScrollController();
    final scrollable = FlutterScrollable(controller: scrollCtrl);
    final focusNode = FocusNode();
    final focusable = FlutterFocusable(focusNode: focusNode);
    final transformCtrl = TransformationController();
    final zoom = FlutterZoomPannable(controller: transformCtrl, minScale: 0.5, maxScale: 3.0);

    final controller = KernelRuntimeController(enabled: true, appTitle: 'Adapters Test');
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              KernelNode(
                id: 'name_field',
                component: 'StudioTextBox',
                behaviors: <IOperatable>[textEditable],
                child: const SizedBox(width: 200, height: 32),
              ),
              KernelNode(
                id: 'panel',
                component: 'StudioExpander',
                behaviors: <IOperatable>[expandable],
                child: const SizedBox(width: 200, height: 32),
              ),
              KernelNode(
                id: 'focus_box',
                component: 'StudioCard',
                behaviors: <IOperatable>[focusable],
                child: const SizedBox(width: 100, height: 32),
              ),
              KernelNode(
                id: 'viewport',
                component: 'StudioCard',
                behaviors: <IOperatable>[zoom],
                child: const SizedBox(width: 200, height: 100),
              ),
              SizedBox(
                width: 200,
                height: 120,
                child: KernelNode(
                  id: 'scroller',
                  component: 'StudioList',
                  behaviors: <IOperatable>[scrollable],
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    child: const SizedBox(width: 200, height: 600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // TextEditingController bidirectional sync
    await controller.handleRpcRequest(<String, Object?>{
      'id': 'a1',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'name_field#0', 'action': 'input', 'value': 'hello'},
    });
    expect(textCtrl.text, 'hello');
    textCtrl.text = 'world';
    final nameSem = controller.inspectNode('name_field#0')!.toJson()['semantics']! as Map<String, Object?>;
    expect(nameSem['value'], 'world');

    // ExpansibleController bidirectional sync
    await controller.handleRpcRequest(<String, Object?>{
      'id': 'a2',
      'method': 'Action.perform',
      'params': <String, Object?>{'instanceId': 'panel#0', 'action': 'toggle'},
    });
    expect(expansibleCtrl.isExpanded, isTrue);
    final panelSem = controller.inspectNode('panel#0')!.toJson()['semantics']! as Map<String, Object?>;
    expect(panelSem['expanded'], isTrue);

    // ScrollController live offset & geometry.scroll
    expect(scrollable.scrollTo(0, 120).ok, isTrue);
    await tester.pump();
    expect(scrollCtrl.offset, 120.0);
    final scrollGeom = controller.inspectNode('scroller#0')!.toJson()['geometry']! as Map<String, Object?>;
    final scrollMetrics = scrollGeom['scroll']! as Map<String, Object?>;
    expect(scrollMetrics['scrollY'], 120.0);

    // FocusNode real focus request
    expect(focusable.focus().ok, isTrue);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    // TransformationController zoom + pan
    expect(zoom.zoomTo(2.0).ok, isTrue);
    expect(zoom.panBy(30, -20).ok, isTrue);
    await tester.pump();
    expect(transformCtrl.value.getMaxScaleOnAxis(), closeTo(2.0, 0.001));
    expect(transformCtrl.value.entry(0, 3), closeTo(30.0, 0.001));
    expect(transformCtrl.value.entry(1, 3), closeTo(-20.0, 0.001));

    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    textEditable.dispose();
    expandable.dispose();
    scrollable.dispose();
    focusable.dispose();
    zoom.dispose();
    controller.dispose();
  });

  testWidgets('KernelBehaviorBridge routes real tap, secondary-click, hover, shortcut, swipe, and drag-drop',
      (WidgetTester tester) async {
    final commands = <String>[];
    void record(String cmd, Object? _) => commands.add(cmd);

    final clickable = KernelClickable(command: 'open', onCommand: record);
    final contextMenu = KernelContextMenuable(
      items: const <KernelContextMenuItemSpec>[
        KernelContextMenuItemSpec(id: 'rename', label: 'Rename', command: 'rename_item'),
      ],
      onCommand: record,
    );
    final hoverable = KernelHoverable(tooltip: 'Hover Card');
    final focusNode = FocusNode();
    final focusable = FlutterFocusable(focusNode: focusNode);
    final shortcutable = KernelShortcutable(
      bindings: const <KernelShortcutBinding>[
        KernelShortcutBinding(keys: 'Ctrl + K', action: 'open_palette'),
      ],
      onCommand: record,
    );
    final swipeable = KernelSwipeable(
      allowedDirections: const <KernelSwipeDirection>[KernelSwipeDirection.left],
      command: 'dismiss_row',
      onCommand: record,
    );
    final draggable = KernelDraggable(dragPayload: 'task_42', dragPayloadType: 'task');
    final dropTarget = KernelDropTarget(
      acceptedTypes: const <String>['task'],
      command: 'accept_task',
      onCommand: record,
    );

    final controller = KernelRuntimeController(enabled: true, appTitle: 'Bridge Interactions');
    await tester.pumpWidget(
      _wrapTestSurface(
        Overlay(
          initialEntries: <OverlayEntry>[
            OverlayEntry(
              builder: (BuildContext _) => KernelAppShell(
                controller: controller,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    KernelNode(
                      id: 'action_card',
                      component: 'StudioCard',
                      behaviors: <IOperatable>[clickable, contextMenu, hoverable, focusable, shortcutable],
                      child: const SizedBox(width: 200, height: 60),
                    ),
                    KernelNode(
                      id: 'swipe_row',
                      component: 'StudioCard',
                      behaviors: <IOperatable>[swipeable],
                      child: const SizedBox(width: 200, height: 60),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        KernelNode(
                          id: 'drag_src',
                          component: 'StudioCard',
                          behaviors: <IOperatable>[draggable],
                          child: const SizedBox(width: 100, height: 80),
                        ),
                        const SizedBox(width: 40),
                        KernelNode(
                          id: 'drop_dst',
                          component: 'StudioCard',
                          behaviors: <IOperatable>[dropTarget],
                          child: const SizedBox(width: 120, height: 80),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // 1. Real single tap (no manual GestureDetector in child)
    await tester.tapAt(const Offset(50, 30));
    await tester.pump();
    expect(clickable.pressCount, 1);
    expect(commands, contains('open'));

    // 2. Real secondary-click opens context menu at coordinates
    await tester.tapAt(const Offset(45, 25), buttons: kSecondaryMouseButton);
    await tester.pump();
    expect(contextMenu.open, isTrue);
    expect(contextMenu.anchor?.x, closeTo(45.0, 0.5));
    expect(contextMenu.anchor?.y, closeTo(25.0, 0.5));

    // 3. Real mouse hover enter/exit
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 400));
    await mouse.moveTo(const Offset(50, 30));
    await tester.pump();
    expect(hoverable.hovered, isTrue);
    await mouse.moveTo(const Offset(400, 400));
    await tester.pump();
    expect(hoverable.hovered, isFalse);

    // 4. Real keyboard shortcut Ctrl + K via FocusableActionDetector
    focusable.focus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(shortcutable.lastTriggeredAction, 'open_palette');
    expect(commands, contains('open_palette'));

    // 5. Real horizontal fling triggers swipe(left)
    await tester.fling(find.byWidgetPredicate((Widget w) => w is KernelNode && w.id == 'swipe_row'), const Offset(-120, 0), 800);
    await tester.pump();
    expect(swipeable.lastDirection, KernelSwipeDirection.left);
    expect(commands, contains('dismiss_row'));

    // 6. Real Flutter Draggable -> DragTarget inside Overlay
    final dragGesture = await tester.startGesture(const Offset(50, 160));
    await tester.pump();
    await dragGesture.moveTo(const Offset(200, 160));
    await tester.pump();
    await dragGesture.up();
    await tester.pump();
    expect(dropTarget.lastPayload, 'task_42');
    expect(commands, contains('accept_task'));

    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    focusable.dispose();
    controller.dispose();
  });

  testWidgets('IBox / KernelBox attaches to KernelNode, bridges Flutter layout/surface, and stays immutable',
      (WidgetTester tester) async {
    const box = KernelBox(
      layout: KernelBoxLayoutKind.row,
      emphasis: KernelBoxEmphasis.primary,
      slot: 'content',
      columnSpan: 2,
      sizing: KernelBoxSizing(
        widthPolicy: KernelBoxSizePolicy.fixed,
        heightPolicy: KernelBoxSizePolicy.fixed,
        preferredWidth: 240,
        preferredHeight: 80,
      ),
      padding: KernelBoxEdges.symmetric(horizontal: 16, vertical: 8),
      margin: KernelBoxEdges.all(4),
      gap: 12,
      opacity: 0.9,
    );
    final boxMaterial = KernelMaterial(
      id: 'box_card_mat',
      properties: KernelMaterialProperties(
        surfaceRole: KernelMaterialSurfaceRole.card,
        elevation: 2,
      ),
    );
    const mask = KernelMask(
      shape: KernelMaskShapeKind.bevel,
      topology: KernelMaskBorderTopology.closed,
      radius: 10,
      borderWidth: 1.5,
    );
    final commands = <String>[];
    final clickable = KernelClickable(
      command: 'open_box',
      onCommand: (String cmd, Object? _) => commands.add(cmd),
    );
    final controller = KernelRuntimeController(enabled: true, appTitle: 'IBox Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'hero_box',
            component: 'StudioCard',
            box: box,
            mask: mask,
            material: boxMaterial,
            behaviors: <IOperatable>[clickable],
            child: const Text('Inside Box'),
          ),
        ),
      ),
    );

    final inspectJson = controller.inspectNode('hero_box#0')!.toJson();
    final visual = inspectJson['visual']! as Map<String, Object?>;
    expect(visual['layout'], 'row');
    final boxJson = visual['box']! as Map<String, Object?>;
    expect(boxJson['slot'], 'content');
    expect(boxJson['emphasis'], 'primary');
    expect(boxJson['visible'], isTrue);
    expect(boxJson.containsKey('surface'), isFalse);
    final maskJson = visual['mask']! as Map<String, Object?>;
    expect(maskJson['shape'], 'bevel');
    expect(maskJson['topology'], 'closed');
    final geometry = inspectJson['geometry']! as Map<String, Object?>;
    final rectJson = geometry['rect']! as Map<String, Object?>;
    expect((rectJson['width']! as num), greaterThan(200));
    expect(geometry['constraints'], isNotNull);

    // No double padding: IMaterial card container suppresses inner padding while box.padding wraps child.
    final cardContainers = tester.widgetList<Container>(
      find.descendant(of: find.byType(KernelNode), matching: find.byType(Container)),
    );
    expect(cardContainers, isNotEmpty);
    expect(cardContainers.first.padding, EdgeInsets.zero);
    final innerPaddings = tester
        .widgetList<Padding>(
          find.descendant(of: find.byType(KernelNode), matching: find.byType(Padding)),
        )
        .map((Padding p) => p.padding)
        .toList();
    expect(innerPaddings, contains(const EdgeInsets.fromLTRB(16, 8, 16, 8)));

    // Tapping still routes cleanly through IClickable inside KernelBoxBridge.
    await tester.tapAt(const Offset(50, 40));
    await tester.pump();
    expect(commands, <String>['open_box']);

    // Hiding via immutable copyWith marks snapshot as hidden and skips hitTest.
    final hiddenBox = box.copyWith(visible: false);
    expect(box.visible, isTrue);
    expect(hiddenBox.visible, isFalse);
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'hero_box',
            component: 'StudioCard',
            box: hiddenBox,
            mask: mask,
            material: boxMaterial,
            behaviors: <IOperatable>[clickable],
            child: const Text('Inside Box'),
          ),
        ),
      ),
    );
    final snapJson = controller.buildTreeSnapshot().toJson();
    final rootNode = snapJson['root']! as Map<String, Object?>;
    expect(rootNode['flags'], contains('hidden'));
    expect(controller.hitTest(const Offset(50, 40)), isNull);

    // Standalone const KernelBoxBridge renders pure geometry without StudioSkinScope or IMaterial.
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: KernelBoxBridge(
          box: KernelBox(padding: KernelBoxEdges.all(8)),
          child: Text('Pure Box'),
        ),
      ),
    );
    expect(find.text('Pure Box'), findsOneWidget);

    // KernelBoxLayout arranges row, stack, split, and bento children cleanly.
    for (final mode in const <KernelBoxLayoutKind>[
      KernelBoxLayoutKind.row,
      KernelBoxLayoutKind.stack,
      KernelBoxLayoutKind.split,
      KernelBoxLayoutKind.bento,
    ]) {
      await tester.pumpWidget(
        _wrapTestSurface(
          KernelBoxLayout(
            box: KernelBox(layout: mode, gap: 8),
            children: const <Widget>[
              SizedBox(width: 80, height: 40, child: Text('A')),
              SizedBox(width: 80, height: 40, child: Text('B')),
            ],
          ),
        ),
      );
      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
    }

    controller.dispose();
  });

  testWidgets('IMask builds vector paths for all 15 shapes, supports inverted even-odd, and paints all 5 topologies',
      (WidgetTester tester) async {
    const sampleSize = Size(160, 80);
    for (final shape in KernelMaskShapeKind.values) {
      final path = buildKernelMaskPath(sampleSize, KernelMask(shape: shape, radius: 12));
      expect(path.getBounds().isEmpty, isFalse, reason: 'Expected non-empty path for ${shape.wireValue}');
    }
    expect(buildKernelMaskPath(Size.zero, KernelMask()).getBounds().isEmpty, isTrue);

    final invertedPath = buildKernelMaskPath(
      sampleSize,
      KernelMask(shape: KernelMaskShapeKind.circle, inverted: true),
    );
    expect(invertedPath.fillType, PathFillType.evenOdd);
    expect(invertedPath.getBounds().width, closeTo(160, 0.5));

    for (final topology in KernelMaskBorderTopology.values) {
      await tester.pumpWidget(
        _wrapTestSurface(
          KernelMaskBridge(
            mask: KernelMask(
              shape: KernelMaskShapeKind.scoop,
              topology: topology,
              radius: 10,
              borderWidth: 2,
            ),
            child: const SizedBox(width: 120, height: 60, child: Text('Masked')),
          ),
        ),
      );
      expect(find.text('Masked'), findsOneWidget);
    }

    // Disabled mask bypasses ClipPath and returns child directly.
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelMaskBridge(
          mask: KernelMask(enabled: false, borderWidth: 2),
          child: const SizedBox(width: 80, height: 40, child: Text('Raw')),
        ),
      ),
    );
    expect(find.text('Raw'), findsOneWidget);
    expect(find.byType(ClipPath), findsNothing);
  });

  testWidgets('IStatable / KernelStateMachine bridges reactive rebuilds, WidgetStatesController, and RPC',
      (WidgetTester tester) async {
    expect(
      () => KernelStateMachine(
        initialState: 'missing',
        states: const <Object>['idle'],
        transitions: const <KernelStateTransitionSpec>[],
      ),
      throwsRangeError,
    );

    final machine = KernelStateMachine(
      initialState: 'idle',
      initialContext: const <String, Object?>{'retries': 0},
      maxHistory: 3,
      states: const <Object>[
        'idle',
        KernelStateNodeSpec(id: 'running', tags: <String>['selected']),
        KernelStateNodeSpec(id: 'loading', tags: <String>['busy', 'disabled']),
        KernelStateNodeSpec(id: 'error', tags: <String>['error']),
        KernelStateNodeSpec(id: 'done', isFinal: true),
      ],
      transitions: <KernelStateTransitionSpec>[
        KernelStateTransitionSpec(
          from: 'idle',
          event: 'START',
          to: 'running',
          action: 'begin',
          guard: (KernelStateTransitionContext ctx) =>
              (ctx.context['retries'] as int? ?? 0) < 2,
        ),
        const KernelStateTransitionSpec(from: 'running', event: 'LOAD', to: 'loading'),
        const KernelStateTransitionSpec(from: 'loading', event: 'FINISH', to: 'done'),
        const KernelStateTransitionSpec(from: '*', event: 'FAIL', to: 'error'),
      ],
    );

    // Guard blocks transition
    machine.setContextValue('retries', 2);
    expect(machine.canSend('START'), isFalse);
    expect(machine.send('START').ok, isFalse);
    machine.reset();
    expect(machine.context['retries'], 0);

    final wsCtrl = WidgetStatesController();
    final clickable = KernelClickable(
      command: 'START',
      onCommand: (String cmd, Object? payload) {
        machine.send(cmd, payload);
      },
    );
    final controller = KernelRuntimeController(enabled: true, appTitle: 'IStatable Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelStateBridge(
            machine: machine,
            widgetStatesController: wsCtrl,
            child: KernelNode(
              id: 'task_runner',
              component: 'StudioCard',
              stateMachine: machine,
              behaviors: <IOperatable>[clickable],
              child: Builder(
                builder: (BuildContext ctx) => SizedBox(
                  width: 180,
                  height: 48,
                  child: Text(KernelStateScope.of(ctx).currentState),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(machine.attachmentKind, 'state');
    expect(machine.attachedNodeId, 'task_runner#0');
    expect(find.text('idle'), findsOneWidget);
    expect(wsCtrl.value, isEmpty);

    // Tap triggers IClickable -> START -> running -> reactive UI rebuild + WidgetState.selected
    await tester.tapAt(const Offset(50, 24));
    await tester.pump();
    expect(find.text('running'), findsOneWidget);
    expect(wsCtrl.value, contains(WidgetState.selected));

    // State.transition RPC moves to loading -> busy/disabled flags & semantics
    final rpcRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'st1',
      'method': 'State.transition',
      'params': <String, Object?>{'instanceId': 'task_runner#0', 'event': 'LOAD'},
    });
    expect(rpcRes['ok'], isTrue);
    await tester.pump();
    expect(find.text('loading'), findsOneWidget);
    expect(wsCtrl.value, containsAll(<WidgetState>[WidgetState.disabled]));

    final inspectJson = controller.inspectNode('task_runner#0')!.toJson();
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    expect(semantics['busy'], isTrue);
    final smJson = semantics['stateMachine']! as Map<String, Object?>;
    expect(smJson['currentState'], 'loading');
    expect(smJson['previousState'], 'running');

    final snapJson = controller.buildTreeSnapshot().toJson();
    final rootNode = snapJson['root']! as Map<String, Object?>;
    expect(rootNode['flags'], containsAll(<String>['busy', 'disabled']));

    // Final state blocks wildcard FAIL; forceState recovers; history stays bounded
    expect(machine.send('FINISH').ok, isTrue);
    expect(machine.send('FAIL').ok, isFalse);
    expect(machine.readMachineState().isFinal, isTrue);
    expect(machine.history.length, 3);
    expect(machine.forceState('idle', 'retry').ok, isTrue);
    expect(machine.send('FAIL').ok, isTrue);
    await tester.pump();
    expect(wsCtrl.value, contains(WidgetState.error));

    // Unmounting detaches stateMachine cleanly
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(machine.attachedNodeId, isNull);
    wsCtrl.dispose();
    controller.dispose();
  });

  testWidgets('IStylable + IMaterial switch shaders, textures, and properties across all 6 KernelNode layers',
      (WidgetTester tester) async {
    final machine = KernelStateMachine(
      initialState: 'idle',
      states: const <Object>[
        'idle',
        'active',
        KernelStateNodeSpec(id: 'error', tags: <String>['error']),
      ],
      transitions: const <KernelStateTransitionSpec>[
        KernelStateTransitionSpec(from: 'idle', event: 'START', to: 'active'),
        KernelStateTransitionSpec(from: '*', event: 'FAIL', to: 'error'),
      ],
    );
    final baseMat = KernelMaterial(
      id: 'idle_mat',
      shader: KernelShader(shaderId: 'flat'),
      properties: KernelMaterialProperties(
        surfaceRole: KernelMaterialSurfaceRole.card,
        opacity: 1.0,
        scale: 1.0,
      ),
    );
    final activeShader = KernelShader(
      shaderId: 'metallic_sheen',
      uniforms: const <String, Object?>{'gloss': 0.6},
    );
    final activeTex = KernelTexture(textureId: 'washi', strength: 0.08);
    final activeMat = KernelMaterial(
      id: 'active_mat',
      shader: activeShader,
      textures: <KernelMaterialTextureSlotKind, ITexture>{
        KernelMaterialTextureSlotKind.surface: activeTex,
      },
      properties: KernelMaterialProperties(
        borderColorToken: KernelMaterialColorToken.accent,
        borderWidth: 2.0,
        scale: 1.02,
      ),
    );
    final errorMat = KernelMaterial(
      id: 'error_mat',
      properties: KernelMaterialProperties(
        borderColorToken: KernelMaterialColorToken.danger,
        opacity: 0.8,
      ),
    );
    final style = KernelStyle(
      baseMaterial: baseMat,
      tagMaterials: <String, IMaterial>{'error': errorMat},
      stateMaterials: <String, IMaterial>{'active': activeMat},
    );
    const box = KernelBox(
      layout: KernelBoxLayoutKind.row,
      sizing: KernelBoxSizing(
        widthPolicy: KernelBoxSizePolicy.fixed,
        heightPolicy: KernelBoxSizePolicy.fixed,
        preferredWidth: 200,
        preferredHeight: 60,
      ),
    );
    const mask = KernelMask(
      shape: KernelMaskShapeKind.bevel,
      topology: KernelMaskBorderTopology.closed,
      radius: 10,
      borderWidth: 1,
    );
    final clickable = KernelClickable(
      command: 'START',
      onCommand: (String cmd, Object? payload) {
        machine.send(cmd, payload);
      },
    );
    final controller = KernelRuntimeController(enabled: true, appTitle: 'IMaterial+IStylable Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'styled_cta',
            component: 'StudioCard',
            box: box,
            mask: mask,
            stateMachine: machine,
            style: style,
            behaviors: <IOperatable>[clickable],
            child: Builder(
              builder: (BuildContext ctx) {
                final mat = KernelMaterialScope.of(ctx).material;
                return Text(mat.shader?.shaderId ?? 'none');
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('flat'), findsOneWidget);

    final idleInspect = controller.inspectNode('styled_cta#0')!.toJson();
    final idleVisual = idleInspect['visual']! as Map<String, Object?>;
    final idleStyle = idleVisual['style']! as Map<String, Object?>;
    final idleResolved = idleStyle['resolvedMaterial']! as Map<String, Object?>;
    expect((idleResolved['shader']! as Map<String, Object?>)['shaderId'], 'flat');
    expect((idleResolved['properties']! as Map<String, Object?>)['surfaceRole'], 'card');

    // Tap triggers IClickable -> START -> active -> switches IMaterial
    await tester.tapAt(const Offset(50, 30));
    await tester.pumpAndSettle();
    expect(style.resolveMaterial(machine).shader?.shaderId, 'metallic_sheen');
    expect(style.resolveMaterial(machine).getTexture(KernelMaterialTextureSlotKind.surface)?.textureId, 'washi');
    expect(style.resolveMaterial(machine).properties.borderColorToken, KernelMaterialColorToken.accent);
    expect(style.resolveMaterial(machine).properties.scale, 1.02);

    // Live shader uniform & texture mutations bubble through IMaterial -> IStylable -> Tree.inspect
    activeShader.setUniform('gloss', 0.95);
    activeTex.setStrength(0.15);
    await tester.pumpAndSettle();
    final activeInspect = controller.inspectNode('styled_cta#0')!.toJson();
    final activeVisual = activeInspect['visual']! as Map<String, Object?>;
    final activeStyle = activeVisual['style']! as Map<String, Object?>;
    final activeResolved = activeStyle['resolvedMaterial']! as Map<String, Object?>;
    final activeShaderJson = activeResolved['shader']! as Map<String, Object?>;
    expect(activeShaderJson['shaderId'], 'metallic_sheen');
    expect((activeShaderJson['uniforms']! as Map<String, Object?>)['gloss'], 0.95);
    expect(resolveStudioSurfaceTexture(style.resolveMaterial(machine))?.strength, 0.15);
    activeTex.setEnabled(false);
    expect(resolveStudioSurfaceTexture(style.resolveMaterial(machine)), isNull);
    expect(resolveFlutterTileMode(KernelTextureWrapMode.mirror), TileMode.mirror);
    expect(resolveFlutterFilterQuality(KernelTextureFilterMode.trilinear), FilterQuality.medium);
    expect(resolveFlutterBlendMode(KernelTextureBlendMode.multiply), BlendMode.multiply);

    // FAIL transitions to error -> tag material overrides danger border + 0.8 opacity
    machine.send('FAIL');
    await tester.pumpAndSettle();
    expect(style.resolveMaterial(machine).properties.borderColorToken, KernelMaterialColorToken.danger);
    expect(style.resolveMaterial(machine).properties.opacity, 0.8);

    // Shared KernelStyle/KernelBox/KernelMask drive two sibling nodes with independent state machines.
    final machineA = KernelStateMachine(
      initialState: 'idle',
      states: const <Object>['idle', 'active'],
      transitions: const <KernelStateTransitionSpec>[
        KernelStateTransitionSpec(from: 'idle', event: 'START', to: 'active'),
      ],
    );
    final machineB = KernelStateMachine(
      initialState: 'active',
      states: const <Object>['idle', 'active'],
      transitions: const <KernelStateTransitionSpec>[],
    );
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: Column(
            children: <Widget>[
              KernelNode(
                id: 'shared_a',
                box: box,
                mask: mask,
                stateMachine: machineA,
                style: style,
                child: Builder(
                  builder: (BuildContext ctx) =>
                      Text('A:${KernelMaterialScope.of(ctx).material.shader?.shaderId}'),
                ),
              ),
              KernelNode(
                id: 'shared_b',
                box: box,
                mask: mask,
                stateMachine: machineB,
                style: style,
                child: Builder(
                  builder: (BuildContext ctx) {
                    final mat = KernelMaterialScope.of(ctx).material;
                    return Text(
                      'B:${mat.shader?.shaderId}:${mat.shader?.uniforms['gloss']}',
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('A:flat'), findsOneWidget);
    expect(find.text('B:metallic_sheen:0.95'), findsOneWidget);

    // Uniform mutation on shared activeShader updates node B live without affecting node A.
    activeShader.setUniform('gloss', 0.42);
    await tester.pumpAndSettle();
    expect(find.text('A:flat'), findsOneWidget);
    expect(find.text('B:metallic_sheen:0.42'), findsOneWidget);

    // Unmounting node A leaves node B intact with shared style/material/box/mask.
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'shared_b',
            box: box,
            mask: mask,
            stateMachine: machineB,
            style: style,
            child: Builder(
              builder: (BuildContext ctx) {
                final mat = KernelMaterialScope.of(ctx).material;
                return Text(
                  'B:${mat.shader?.shaderId}:${mat.shader?.uniforms['gloss']}',
                );
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('B:metallic_sheen:0.42'), findsOneWidget);

    // Unmount before mounting standalone static card so a fresh KernelNode registers static_card#0.
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));

    // Standalone static IMaterial attached directly to KernelNode
    final standaloneMat = KernelMaterial(
      id: 'static_washi',
      shader: KernelShader(shaderId: 'paper_grain', uniforms: const <String, Object?>{'seed': 1}),
      textures: <KernelMaterialTextureSlotKind, ITexture>{
        KernelMaterialTextureSlotKind.albedo: KernelTexture(textureId: 'linen'),
      },
      properties: KernelMaterialProperties(surfaceRole: KernelMaterialSurfaceRole.card),
    );
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'static_card',
            component: 'StudioCard',
            box: const KernelBox(),
            material: standaloneMat,
            child: Builder(
              builder: (BuildContext ctx) {
                final mat = KernelMaterialScope.of(ctx).material;
                return Text('seed:${mat.shader?.uniforms['seed']}');
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('seed:1'), findsOneWidget);
    standaloneMat.setShaderUniform('seed', 7);
    await tester.pump();
    expect(find.text('seed:7'), findsOneWidget);
    final staticVisual = controller.inspectNode('static_card#0')!.toJson()['visual']! as Map<String, Object?>;
    expect((staticVisual['material']! as Map<String, Object?>)['id'], 'static_washi');

    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    controller.dispose();
  });

  testWidgets('IDataBindable, ICommandable, IMessageBus, IActivatable, and IHandler drive full client logic',
      (WidgetTester tester) async {
    final dataSource = KernelDataSource(
      sourceId: 'checkout_vm',
      initialData: const <String, Object?>{'count': 1, 'status': 'idle'},
    );
    final commandBus = KernelCommandBus(busId: 'checkout_bus');
    final messageBus = KernelMessageBus();
    final activationStack = KernelActivationStack();
    final pageAct = KernelActivatable(activationId: 'page', layer: KernelActivationLayerKind.page);
    final modalAct = KernelActivatable(activationId: 'confirm_modal', layer: KernelActivationLayerKind.modal);
    final stateMachine = KernelStateMachine(
      initialState: 'idle',
      states: const <Object>['idle', 'submitted'],
      transitions: const <KernelStateTransitionSpec>[
        KernelStateTransitionSpec(from: 'idle', event: 'SUBMIT', to: 'submitted'),
      ],
    );
    final countBinding = KernelDataBinding(
      targetProperty: 'label',
      path: 'count',
      mode: KernelBindingMode.twoWay,
      converter: KernelBindingConverter(
        name: 'countText',
        toTarget: (Object? v) => 'count:$v',
        toSource: (Object? v) => int.parse((v! as String).replaceFirst('count:', '')),
      ),
    );
    final statusBinding = KernelDataBinding(
      targetProperty: 'status',
      path: 'status',
      mode: KernelBindingMode.oneWay,
    );

    final toastMessages = <Object?>[];
    final handler = KernelHandler(
      handlerId: 'checkout_handler',
      commands: <String, KernelHandlerCommandFn>{
        'submit': (Object? payload, IHandlerContext ctx) {
          final current = (ctx.dataSource?.getValue('count') as int?) ?? 0;
          ctx.dataSource?.setValue('count', current + 1);
          ctx.dataSource?.setValue('status', 'submitted');
          ctx.stateMachine?.send('SUBMIT', payload);
          ctx.messageBus?.publish('ui.toast', 'ok:${current + 1}', ctx.nodeId);
          return current + 1;
        },
      },
      topics: <String, KernelHandlerTopicFn>{
        'ui.toast': (Object? payload, IHandlerContext _, String _) {
          toastMessages.add(payload);
        },
      },
    );

    var pageTaps = 0;
    final pageClick = KernelClickable(
      command: 'page_tap',
      onCommand: (String _, Object? _) => pageTaps += 1,
    );
    final submitClick = KernelClickable(
      command: 'submit',
      onCommand: (String cmd, Object? payload) {
        commandBus.execute(cmd, payload, 'submit_btn#0');
      },
    );

    final controller = KernelRuntimeController(enabled: true, appTitle: 'Client Logic Test');
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'app_root',
            component: 'StudioCard',
            dataSource: dataSource,
            commandBus: commandBus,
            messageBus: messageBus,
            activatable: pageAct,
            activationStack: activationStack,
            child: Stack(
              children: <Widget>[
                KernelNode(
                  id: 'page_btn',
                  component: 'StudioFilledButton',
                  behaviors: <IOperatable>[pageClick],
                  child: const SizedBox(width: 100, height: 48, child: Text('Page')),
                ),
                Positioned(
                  left: 140,
                  top: 0,
                  child: KernelNode(
                    id: 'checkout_card',
                    component: 'StudioCard',
                    stateMachine: stateMachine,
                    bindings: <IDataBindable>[countBinding, statusBinding],
                    handlers: <IHandler>[handler],
                    behaviors: <IOperatable>[submitClick],
                    child: Builder(
                      builder: (BuildContext ctx) {
                        final scope = KernelBindingScope.of(ctx);
                        return SizedBox(
                          width: 200,
                          height: 60,
                          child: Text('${scope.valueOf('label')}|${scope.valueOf('status')}'),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Tree-inherited IDataSource auto-bound into descendant bindings
    expect(countBinding.source, same(dataSource));
    expect(find.text('count:1|idle'), findsOneWidget);
    expect(handler.active, isTrue);

    // Tap routes click -> commandBus -> handler -> dataSource -> binding -> stateMachine -> messageBus
    await tester.tapAt(const Offset(180, 30));
    await tester.pump();
    expect(find.text('count:2|submitted'), findsOneWidget);
    expect(stateMachine.currentState, 'submitted');
    expect(toastMessages, <Object?>['ok:2']);

    // Two-way converter push-back updates IDataSource & UI
    expect(countBinding.pushToSource('count:5'), isTrue);
    await tester.pump();
    expect(dataSource.getValue('count'), 5);
    expect(find.text('count:5|submitted'), findsOneWidget);

    // Command.execute RPC invokes handler through commandBus
    final rpcRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'cmd1',
      'method': 'Command.execute',
      'params': <String, Object?>{'instanceId': 'checkout_card#0', 'command': 'submit'},
    });
    expect(rpcRes['ok'], isTrue);
    await tester.pump();
    expect(find.text('count:6|submitted'), findsOneWidget);

    final inspectJson = controller.inspectNode('checkout_card#0')!.toJson();
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    expect((semantics['bindings']! as List<Object?>).length, 2);
    expect((semantics['handlers']! as List<Object?>).length, 1);

    // Modal activation blocks underlying page input until dispatchBack pops modal
    activationStack.push(pageAct);
    await tester.pump();
    await tester.tapAt(const Offset(40, 24));
    await tester.pump();
    expect(pageTaps, 1);

    activationStack.push(modalAct);
    await tester.pump();
    await tester.tapAt(const Offset(40, 24));
    await tester.pump();
    expect(pageTaps, 1); // blocked by modal

    expect(activationStack.dispatchBack(), isTrue);
    await tester.pump();
    await tester.tapAt(const Offset(40, 24));
    await tester.pump();
    expect(pageTaps, 2); // restored after modal closed

    // Unmounting cleans up handler registrations and bindings
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(handler.active, isFalse);
    expect(commandBus.hasHandler('submit'), isFalse);
    expect(countBinding.source, isNull);
    controller.dispose();
  });

  testWidgets('IRuntimeMetadata attaches onto KernelNode with KernelNodeScope and Metadata.update RPC',
      (WidgetTester tester) async {
    final metadata = createKernelRuntimeMetadata(
      nodeId: 'pay_btn',
      component: 'StudioFilledButton',
      label: 'Pay',
      prompt: 'Complete purchase',
      sourceRef: 'checkout.dart:12',
      bindKey: 'total',
      tags: const <String>['cta'],
      annotations: const <String, Object?>{'owner': 'checkout-team'},
    );
    final box = KernelBox(
      layout: KernelBoxLayoutKind.row,
    );
    final mask = KernelMask(shape: KernelMaskShapeKind.bevel, radius: 6, borderWidth: 1);
    final clickable = KernelClickable(command: 'pay');
    final controller = KernelRuntimeController(
      enabled: true,
      appTitle: 'IRuntimeMetadata Test',
      initialState: const <String, Object?>{'total': 99},
    );

    KernelNodeScope? capturedScope;
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'pay_btn',
            component: 'StudioFilledButton',
            metadata: metadata,
            box: box,
            mask: mask,
            behaviors: <IOperatable>[clickable],
            child: Builder(
              builder: (BuildContext ctx) {
                capturedScope = KernelNodeScope.maybeOf(ctx);
                return SizedBox(
                  width: 140,
                  height: 48,
                  child: Text(capturedScope?.metadata?.label ?? 'none'),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(metadata.attachmentKind, 'metadata');
    expect(metadata.attachedNodeId, 'pay_btn#0');
    expect(metadata.attachedCapabilities, containsAll(<String>['behaviors', 'box', 'mask', 'metadata']));
    expect(capturedScope, isNotNull);
    expect(capturedScope!.instanceId, 'pay_btn#0');
    expect(capturedScope!.nodeId, 'pay_btn');
    expect(capturedScope!.capabilities, containsAll(<String>['behaviors', 'box', 'mask', 'metadata']));
    expect(find.text('Pay'), findsOneWidget);

    // Tree.inspect surfaces unified metadata & boundState via metadata.bindKey
    final inspectJson = controller.inspectNode('pay_btn#0')!.toJson();
    final identity = inspectJson['identity']! as Map<String, Object?>;
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    expect(identity['label'], 'Pay');
    expect(identity['prompt'], 'Complete purchase');
    expect(identity['sourceRef'], 'checkout.dart:12');
    expect(identity['tags'], <String>['cta']);
    expect(identity['annotations'], <String, Object?>{'owner': 'checkout-team'});
    expect(identity['attachedCapabilities'], containsAll(<String>['behaviors', 'box', 'mask', 'metadata']));
    expect(identity['metadata'], isA<Map<String, Object?>>());
    expect((semantics['boundState']! as Map<String, Object?>)['value'], 99);

    // Metadata.update RPC updates metadata live and rebuilds scope consumers
    final updateRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'meta1',
      'method': 'Metadata.update',
      'params': <String, Object?>{
        'instanceId': 'pay_btn#0',
        'label': 'Pay Now',
        'prompt': 'Confirm checkout payment',
        'sourceRef': 'checkout.dart:42',
        'addTag': 'primary',
        'removeTag': 'cta',
        'annotationKey': 'priority',
        'annotationValue': 'p0',
        'comment': 'Make button slightly wider',
        'author': 'reviewer',
      },
    });
    expect(updateRes['ok'], isTrue);
    await tester.pump();
    expect(find.text('Pay Now'), findsOneWidget);
    expect(metadata.tags, <String>['primary']);
    expect(metadata.annotations['priority'], 'p0');
    expect(metadata.comments.length, 1);
    final commentId = metadata.comments.first.id;
    expect(metadata.comments.first.resolved, isFalse);

    // Resolve comment via Metadata.update RPC
    final resolveRes = await controller.handleRpcRequest(<String, Object?>{
      'id': 'meta2',
      'method': 'Metadata.update',
      'params': <String, Object?>{
        'instanceId': 'pay_btn#0',
        'resolveCommentId': commentId,
      },
    });
    expect(resolveRes['ok'], isTrue);
    expect(metadata.comments.first.resolved, isTrue);

    final updatedIdentity =
        controller.inspectNode('pay_btn#0')!.toJson()['identity']! as Map<String, Object?>;
    expect(updatedIdentity['label'], 'Pay Now');
    expect((updatedIdentity['comments']! as List<Object?>).length, 1);

    // Unmounting detaches metadata cleanly
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(metadata.attachedNodeId, isNull);
    controller.dispose();
  });

  testWidgets('IGroup and ILayoutGroup manage membership, KernelGroupScope, layout switching, and KernelNode wiring',
      (WidgetTester tester) async {
    final logicalGroup = createKernelGroup(
      groupId: 'mode_radios',
      semanticKind: KernelGroupSemanticKind.radio,
      memberIds: const <String>['opt_a', 'opt_b'],
      activeMemberId: 'opt_a',
    );
    var tapped = 0;
    final groupController = KernelRuntimeController(enabled: true, appTitle: 'IGroup Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: groupController,
          child: KernelNode(
            id: 'radio_host',
            component: 'StudioCard',
            group: logicalGroup,
            child: Builder(
              builder: (BuildContext ctx) {
                final scope = KernelGroupScope.of(ctx);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapped += 1,
                  child: SizedBox(
                    width: 140,
                    height: 48,
                    child: Text('active:${scope.group.activeMemberId ?? 'none'}'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(logicalGroup.attachedNodeId, 'radio_host#0');
    expect(find.text('active:opt_a'), findsOneWidget);
    expect(logicalGroup.setActiveMember('opt_b'), isTrue);
    await tester.pump();
    expect(find.text('active:opt_b'), findsOneWidget);

    await tester.tapAt(const Offset(50, 24));
    expect(tapped, 1);
    logicalGroup.setEnabled(false);
    logicalGroup.setOpacity(0.5);
    await tester.pump();
    await tester.tapAt(const Offset(50, 24));
    expect(tapped, 1); // blocked by IgnorePointer

    final groupInspect = groupController.inspectNode('radio_host#0')!.toJson();
    expect((groupInspect['semantics']! as Map<String, Object?>)['group'], isA<Map<String, Object?>>());
    expect(
      (groupInspect['identity']! as Map<String, Object?>)['attachedCapabilities'],
      contains('group'),
    );

    // Unmount detaches IGroup cleanly
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(logicalGroup.attachedNodeId, isNull);
    groupController.dispose();

    // ILayoutGroup + KernelLayoutGroupBridge live reorder & layout switching
    final box = KernelBox(layout: KernelBoxLayoutKind.stack);
    final layoutGroup = createKernelLayoutGroup(
      groupId: 'card_group',
      semanticKind: KernelGroupSemanticKind.toolbar,
      memberIds: const <String>['first', 'second'],
      layout: KernelBoxLayoutKind.row,
      gap: 8,
      itemSlots: const <String, KernelLayoutGroupItemSpec>{
        'first': KernelLayoutGroupItemSpec(flex: 1, columnSpan: 1),
        'second': KernelLayoutGroupItemSpec(flex: 2, columnSpan: 2),
      },
    );
    final layoutController = KernelRuntimeController(enabled: true, appTitle: 'ILayoutGroup Test');

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: layoutController,
          child: KernelNode(
            id: 'layout_host',
            component: 'StudioCard',
            box: box,
            layoutGroup: layoutGroup,
            child: KernelLayoutGroupBridge(
              layoutGroup: layoutGroup,
              memberWidgets: const <String, Widget>{
                'first': SizedBox(height: 40, child: Text('ONE')),
                'second': SizedBox(height: 40, child: Text('TWO')),
              },
            ),
          ),
        ),
      ),
    );

    expect(layoutGroup.attachedNodeId, 'layout_host#0');
    expect(find.byType(Row), findsOneWidget);
    expect(tester.getTopLeft(find.text('ONE')).dx, lessThan(tester.getTopLeft(find.text('TWO')).dx));

    // Reorder live flips horizontal order
    layoutGroup.reorderMembers(const <String>['second', 'first']);
    await tester.pump();
    expect(tester.getTopLeft(find.text('TWO')).dx, lessThan(tester.getTopLeft(find.text('ONE')).dx));

    // Switch layout row -> stack -> bento
    layoutGroup.setLayout(KernelBoxLayoutKind.stack);
    await tester.pump();
    expect(find.byType(Column), findsOneWidget);

    layoutGroup.setLayout(KernelBoxLayoutKind.bento);
    await tester.pump();
    expect(find.byType(BentoGridLayout), findsOneWidget);

    final inspectJson = layoutController.inspectNode('layout_host#0')!.toJson();
    final identity = inspectJson['identity']! as Map<String, Object?>;
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    final visual = inspectJson['visual']! as Map<String, Object?>;
    expect(identity['attachedCapabilities'], contains('layout_group'));
    expect((semantics['group']! as Map<String, Object?>)['groupId'], 'card_group');
    expect((visual['layoutGroup']! as Map<String, Object?>)['layout'], 'bento');
    expect(visual['layout'], 'bento');

    // Unmount detaches cleanly
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(layoutGroup.attachedNodeId, isNull);
    layoutController.dispose();
  });

  testWidgets('IToggleGroup coordinates descendant KernelToggleable mutual exclusion alongside ILayoutGroup',
      (WidgetTester tester) async {
    final layoutGroup = createKernelLayoutGroup(
      groupId: 'seg_layout',
      layout: KernelBoxLayoutKind.row,
      gap: 8,
    );
    final toggleGroup = createKernelToggleGroup(
      groupId: 'seg_toggle',
      allowSwitchOff: false,
      allowMultiple: false,
    );
    final toggleA = KernelToggleable(checked: true);
    final toggleB = KernelToggleable(checked: false);
    final controller = KernelRuntimeController(enabled: true, appTitle: 'IToggleGroup Test');

    KernelToggleGroupScope? capturedScope;
    await tester.pumpWidget(
      _wrapTestSurface(
        KernelAppShell(
          controller: controller,
          child: KernelNode(
            id: 'segmented',
            component: 'StudioCard',
            box: KernelBox(layout: KernelBoxLayoutKind.row),
            layoutGroup: layoutGroup,
            toggleGroup: toggleGroup,
            child: Builder(
              builder: (BuildContext ctx) {
                capturedScope = KernelToggleGroupScope.maybeOf(ctx);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    KernelNode(
                      id: 'opt_a',
                      component: 'StudioToggle',
                      behaviors: <IOperatable>[toggleA],
                      child: const SizedBox(width: 80, height: 40, child: Text('Option A')),
                    ),
                    KernelNode(
                      id: 'opt_b',
                      component: 'StudioToggle',
                      behaviors: <IOperatable>[toggleB],
                      child: const SizedBox(width: 80, height: 40, child: Text('Option B')),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(toggleGroup.attachedNodeId, 'segmented#0');
    expect(capturedScope?.toggleGroup, same(toggleGroup));
    expect(toggleGroup.registeredToggleIds, containsAll(<String>['opt_a', 'opt_b']));
    expect(toggleGroup.selectedIds, <String>['opt_a']);
    expect(toggleA.checked, isTrue);
    expect(toggleB.checked, isFalse);

    // Tapping Option B checks B and automatically unchecks A
    await tester.tap(find.text('Option B'));
    await tester.pump();
    expect(toggleGroup.selectedIds, <String>['opt_b']);
    expect(toggleA.checked, isFalse);
    expect(toggleB.checked, isTrue);

    // allowSwitchOff=false blocks turning off Option B on repeat tap
    await tester.tap(find.text('Option B'));
    await tester.pump();
    expect(toggleGroup.selectedIds, <String>['opt_b']);
    expect(toggleB.checked, isTrue);

    // Switching to allowMultiple + allowSwitchOff enables multi-select & unchecking
    toggleGroup.setAllowMultiple(true);
    toggleGroup.setAllowSwitchOff(true);
    await tester.tap(find.text('Option A'));
    await tester.pump();
    expect(toggleGroup.selectedIds, containsAll(<String>['opt_a', 'opt_b']));
    expect(toggleA.checked, isTrue);
    expect(toggleB.checked, isTrue);

    await tester.tap(find.text('Option B'));
    await tester.pump();
    expect(toggleGroup.selectedIds, <String>['opt_a']);
    expect(toggleB.checked, isFalse);

    final inspectJson = controller.inspectNode('segmented#0')!.toJson();
    final identity = inspectJson['identity']! as Map<String, Object?>;
    final semantics = inspectJson['semantics']! as Map<String, Object?>;
    final visual = inspectJson['visual']! as Map<String, Object?>;
    expect(identity['attachedCapabilities'], containsAll(<String>['layout_group', 'toggle_group']));
    expect((semantics['toggleGroup']! as Map<String, Object?>)['groupId'], 'seg_toggle');
    expect(visual['layoutGroup'], isA<Map<String, Object?>>());

    // Unmounting detaches and unregisters child toggles cleanly
    await tester.pumpWidget(_wrapTestSurface(const SizedBox.shrink()));
    expect(toggleGroup.attachedNodeId, isNull);
    expect(toggleGroup.registeredToggleIds, isEmpty);
    controller.dispose();
  });

  testWidgets('KernelNode with mask and material (no box) clips painted card surface inside KernelMaskBridge',
      (WidgetTester tester) async {
    final material = KernelMaterial(
      id: 'clipped_card_mat',
      properties: KernelMaterialProperties(
        surfaceRole: KernelMaterialSurfaceRole.card,
        borderWidth: 2.0,
      ),
    );
    final mask = KernelMask(
      shape: KernelMaskShapeKind.notch,
      topology: KernelMaskBorderTopology.closed,
      radius: 10,
      borderWidth: 1.5,
    );

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelNode(
          id: 'mask_mat_card',
          mask: mask,
          material: material,
          child: const Text('Masked Card'),
        ),
      ),
    );
    await tester.pump();

    final maskBridgeFinder = find.byType(KernelMaskBridge);
    expect(maskBridgeFinder, findsOneWidget);

    // KernelMaterialScope must wrap KernelMaskBridge so the mask reads material border properties.
    expect(
      find.ancestor(of: maskBridgeFinder, matching: find.byType(KernelMaterialScope)),
      findsOneWidget,
    );

    // ClipPath emitted by KernelMaskBridge must wrap the painted card surface container (Container) and child text.
    final clipFinder = find.descendant(of: maskBridgeFinder, matching: find.byType(ClipPath));
    expect(clipFinder, findsOneWidget);
    expect(
      find.descendant(of: clipFinder, matching: find.text('Masked Card')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: clipFinder, matching: find.byType(Container)),
      findsWidgets,
    );
  });

  testWidgets('KernelMaterial applies blurSigma and glowIntensity cleanly on fallback flat skin',
      (WidgetTester tester) async {
    final material = KernelMaterial(
      id: 'blur_glow_mat',
      properties: KernelMaterialProperties(
        blurSigma: 8.0,
        glowIntensity: 0.5,
      ),
    );

    await tester.pumpWidget(
      _wrapTestSurface(
        KernelNode(
          id: 'blur_glow_node',
          material: material,
          child: const Text('Blurred'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BackdropFilter), findsOneWidget);
    final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
    expect(
      boxes.any((b) {
        final dec = b.decoration;
        return dec is BoxDecoration && (dec.boxShadow?.isNotEmpty ?? false);
      }),
      isTrue,
    );
  });
}
