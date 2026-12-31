import 'package:flutter/widgets.dart';

import 'kernel_activation.dart';
import 'kernel_activation_bridge.dart';
import 'kernel_behavior_bridge.dart';
import 'kernel_behaviors.dart';
import 'kernel_binding.dart';
import 'kernel_binding_bridge.dart';
import 'kernel_box.dart';
import 'kernel_box_bridge.dart';
import 'kernel_group.dart';
import 'kernel_group_bridge.dart';
import 'kernel_handler.dart';
import 'kernel_handler_bridge.dart';
import 'kernel_mask.dart';
import 'kernel_mask_bridge.dart';
import 'kernel_material.dart';
import 'kernel_material_bridge.dart';
import 'kernel_messaging.dart';
import 'kernel_messaging_bridge.dart';
import 'kernel_metadata.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';
import 'kernel_state.dart';
import 'kernel_state_bridge.dart';
import 'kernel_style.dart';
import 'kernel_style_bridge.dart';
import 'kernel_toggle_group.dart';

/// Inherited scope exposing the nearest `KernelRuntimeController`.
class KernelRuntimeScope extends InheritedWidget {
  const KernelRuntimeScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final KernelRuntimeController controller;

  static KernelRuntimeController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelRuntimeScope>()?.controller;
  }

  @override
  bool updateShouldNotify(KernelRuntimeScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Inherited scope exposing the nearest `KernelNode` identity, metadata, and capabilities.
class KernelNodeScope extends InheritedWidget {
  const KernelNodeScope({
    super.key,
    required this.instanceId,
    required this.nodeId,
    required this.depth,
    this.metadata,
    this.capabilities = const <String>[],
    required super.child,
  });

  final String instanceId;
  final String nodeId;
  final int depth;
  final IRuntimeMetadata? metadata;
  final List<String> capabilities;

  static KernelNodeScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelNodeScope>();
  }

  @override
  bool updateShouldNotify(KernelNodeScope oldWidget) =>
      instanceId != oldWidget.instanceId ||
      nodeId != oldWidget.nodeId ||
      depth != oldWidget.depth ||
      metadata != oldWidget.metadata ||
      capabilities != oldWidget.capabilities;
}

/// Orthogonal wrapper primitive (analogous to `Semantics`) that makes any
/// Flutter widget or container selectable, inspectable, and headless-actionable
/// inside a `KernelAppShell` without interfering with operate-mode gestures.
class KernelNode extends StatefulWidget {
  const KernelNode({
    super.key,
    required this.id,
    required this.child,
    this.component,
    this.role,
    this.label,
    this.prompt,
    this.sourceRef,
    this.layout,
    this.bindKey,
    this.stateReader,
    this.onAction,
    this.behaviors = const <IOperatable>[],
    this.bindBehaviors = true,
    this.box,
    this.bindBox = true,
    this.mask,
    this.bindMask = true,
    this.group,
    this.layoutGroup,
    this.toggleGroup,
    this.bindGroup = true,
    this.stateMachine,
    this.bindState = true,
    this.material,
    this.bindMaterial = true,
    this.style,
    this.bindStyle = true,
    this.dataSource,
    this.bindings = const <IDataBindable>[],
    this.commandBus,
    this.messageBus,
    this.activatable,
    this.activationStack,
    this.handlers = const <IHandler>[],
    this.metadata,
  });

  final String id;
  final Widget child;
  final String? component;
  final KernelNodeRole? role;
  final String? label;
  final String? prompt;
  final String? sourceRef;
  final String? layout;
  final String? bindKey;
  final KernelNodeStateReader? stateReader;
  final KernelNodeActionHandler? onAction;
  final List<IOperatable> behaviors;
  final bool bindBehaviors;
  final IBox? box;
  final bool bindBox;
  final IMask? mask;
  final bool bindMask;
  final IGroup? group;
  final ILayoutGroup? layoutGroup;
  final IToggleGroup? toggleGroup;
  final bool bindGroup;
  final IStatable? stateMachine;
  final bool bindState;
  final IMaterial? material;
  final bool bindMaterial;
  final IStylable? style;
  final bool bindStyle;
  final IDataSource? dataSource;
  final List<IDataBindable> bindings;
  final ICommandable? commandBus;
  final IMessageBus? messageBus;
  final IActivatable? activatable;
  final IActivationStack? activationStack;
  final List<IHandler> handlers;
  final IRuntimeMetadata? metadata;

  @override
  State<KernelNode> createState() => _KernelNodeState();
}

class _KernelNodeState extends State<KernelNode> {
  final GlobalKey _measureKey = GlobalKey(debugLabel: 'KernelNodeMeasure');
  KernelRuntimeController? _controller;
  KernelNodeRegistration? _registration;
  IToggleGroup? _ambientToggleGroup;
  IToggleable? _registeredToggleable;
  void Function()? _toggleRegistrationDispose;
  void Function()? _metadataUnsubscribe;
  bool _suppressMetadataRebuild = false;

  String get _resolvedComponent =>
      widget.component ?? widget.child.runtimeType.toString();

  KernelNodeRole get _resolvedRole =>
      widget.role ?? widget.metadata?.role ?? inferKernelNodeRole(_resolvedComponent);

  List<String> _collectCapabilities() {
    final caps = <String>[];
    if (widget.behaviors.isNotEmpty) caps.add('behaviors');
    if (widget.box != null) caps.add('box');
    if (widget.mask != null) caps.add('mask');
    if (widget.group != null) caps.add('group');
    if (widget.layoutGroup != null) caps.add('layout_group');
    if (widget.toggleGroup != null) caps.add('toggle_group');
    if (widget.stateMachine != null) caps.add('state');
    if (widget.material != null) caps.add('material');
    if (widget.style != null) caps.add('style');
    if (widget.dataSource != null) caps.add('dataSource');
    if (widget.bindings.isNotEmpty) caps.add('binding');
    if (widget.commandBus != null) caps.add('command');
    if (widget.messageBus != null) caps.add('message');
    if (widget.activatable != null) caps.add('activation');
    if (widget.handlers.isNotEmpty) caps.add('handler');
    if (widget.metadata != null) caps.add('metadata');
    return caps;
  }

  void _bindMetadataLifecycle(String instanceId, IRuntimeMetadata? metadata) {
    _metadataUnsubscribe?.call();
    _metadataUnsubscribe = null;
    if (metadata == null) return;
    _suppressMetadataRebuild = true;
    try {
      metadata.onAttach(instanceId);
      metadata.syncCapabilities(_collectCapabilities());
    } finally {
      _suppressMetadataRebuild = false;
    }
    _metadataUnsubscribe = metadata.subscribe((_) {
      if (_suppressMetadataRebuild) return;
      _controller?.notifyBehaviorStateChanged();
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _unbindMetadataLifecycle(String instanceId, IRuntimeMetadata? metadata) {
    _metadataUnsubscribe?.call();
    _metadataUnsubscribe = null;
    metadata?.onDetach(instanceId);
  }

  IToggleable? _findToggleable() {
    for (final b in widget.behaviors) {
      if (b is IToggleable) return b;
    }
    return null;
  }

  void _syncToggleGroupRegistration(IToggleGroup? ambientGroup) {
    final targetGroup = (ambientGroup != null && ambientGroup != widget.toggleGroup)
        ? ambientGroup
        : null;
    final targetToggle = _findToggleable();
    if (targetGroup == _ambientToggleGroup && targetToggle == _registeredToggleable) {
      return;
    }
    _toggleRegistrationDispose?.call();
    _toggleRegistrationDispose = null;
    _ambientToggleGroup = targetGroup;
    _registeredToggleable = targetToggle;
    if (targetGroup != null && targetToggle != null) {
      _toggleRegistrationDispose = targetGroup.registerToggle(widget.id, targetToggle);
    }
  }

  void _clearToggleGroupRegistration() {
    _toggleRegistrationDispose?.call();
    _toggleRegistrationDispose = null;
    _ambientToggleGroup = null;
    _registeredToggleable = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextController = KernelRuntimeScope.maybeOf(context);
    final parentScope = KernelNodeScope.maybeOf(context);
    final nextParentId = parentScope?.instanceId;
    final nextDepth = (parentScope?.depth ?? -1) + 1;

    if (nextController != _controller) {
      _detach();
      _controller = nextController;
    }

    if (_controller != null) {
      if (_registration == null) {
        _registration = _controller!.registerNode(
          nodeId: widget.id,
          component: _resolvedComponent,
          role: _resolvedRole,
          key: _measureKey,
          depth: nextDepth,
          parentInstanceId: nextParentId,
          label: widget.label,
          prompt: widget.prompt,
          sourceRef: widget.sourceRef,
          layout: widget.layout,
          bindKey: widget.bindKey,
          stateReader: widget.stateReader,
          actionHandler: widget.onAction,
          behaviors: widget.behaviors,
          box: widget.box,
          mask: widget.mask,
          group: widget.group,
          layoutGroup: widget.layoutGroup,
          toggleGroup: widget.toggleGroup,
          stateMachine: widget.stateMachine,
          material: widget.material,
          style: widget.style,
          dataSource: widget.dataSource,
          bindings: widget.bindings,
          commandBus: widget.commandBus,
          messageBus: widget.messageBus,
          activatable: widget.activatable,
          handlers: widget.handlers,
          metadata: widget.metadata,
        );
        final instId = _registration!.instanceId;
        widget.group?.onAttach(instId);
        widget.layoutGroup?.onAttach(instId);
        widget.toggleGroup?.onAttach(instId);
        widget.stateMachine?.onAttach(instId);
        for (final behavior in widget.behaviors) {
          behavior.onAttach(instId);
        }
        for (final binding in widget.bindings) {
          binding.onAttach(instId);
        }
        widget.commandBus?.onAttach(instId);
        widget.activatable?.onAttach(instId);
        for (final handler in widget.handlers) {
          handler.onAttach(instId);
        }
        _bindMetadataLifecycle(instId, widget.metadata);
      } else {
        _syncRegistration(parentInstanceId: nextParentId, depth: nextDepth);
      }
    }

    final ambientCommandBus = KernelMessagingScope.commandBusOf(context);
    if (widget.commandBus != null && ambientCommandBus != widget.commandBus) {
      widget.commandBus!.setParent(ambientCommandBus);
    }
    _syncToggleGroupRegistration(KernelToggleGroupScope.maybeOf(context)?.toggleGroup);
  }

  @override
  void didUpdateWidget(covariant KernelNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    final parentScope = KernelNodeScope.maybeOf(context);
    final reg = _registration;
    if (reg != null) {
      final prevSet = oldWidget.behaviors.toSet();
      final nextSet = widget.behaviors.toSet();
      for (final removed in prevSet.difference(nextSet)) {
        removed.onDetach(reg.instanceId);
      }
      for (final added in nextSet.difference(prevSet)) {
        added.onAttach(reg.instanceId);
      }
      if (oldWidget.group != widget.group) {
        oldWidget.group?.onDetach(reg.instanceId);
        widget.group?.onAttach(reg.instanceId);
      }
      if (oldWidget.toggleGroup != widget.toggleGroup) {
        oldWidget.toggleGroup?.onDetach(reg.instanceId);
        widget.toggleGroup?.onAttach(reg.instanceId);
      }
      if (oldWidget.layoutGroup != widget.layoutGroup) {
        oldWidget.layoutGroup?.onDetach(reg.instanceId);
        widget.layoutGroup?.onAttach(reg.instanceId);
      }
      if (oldWidget.stateMachine != widget.stateMachine) {
        oldWidget.stateMachine?.onDetach(reg.instanceId);
        widget.stateMachine?.onAttach(reg.instanceId);
      }
      final prevBindings = oldWidget.bindings.toSet();
      final nextBindings = widget.bindings.toSet();
      for (final removed in prevBindings.difference(nextBindings)) {
        removed.onDetach(reg.instanceId);
      }
      for (final added in nextBindings.difference(prevBindings)) {
        added.onAttach(reg.instanceId);
      }
      if (oldWidget.commandBus != widget.commandBus) {
        oldWidget.commandBus?.onDetach(reg.instanceId);
        widget.commandBus?.onAttach(reg.instanceId);
      }
      if (oldWidget.activatable != widget.activatable) {
        oldWidget.activatable?.onDetach(reg.instanceId);
        widget.activatable?.onAttach(reg.instanceId);
      }
      final prevHandlers = oldWidget.handlers.toSet();
      final nextHandlers = widget.handlers.toSet();
      for (final removed in prevHandlers.difference(nextHandlers)) {
        removed.onDetach(reg.instanceId);
      }
      for (final added in nextHandlers.difference(prevHandlers)) {
        added.onAttach(reg.instanceId);
      }
      if (oldWidget.metadata != widget.metadata) {
        _unbindMetadataLifecycle(reg.instanceId, oldWidget.metadata);
        _bindMetadataLifecycle(reg.instanceId, widget.metadata);
      } else if (widget.metadata != null) {
        _suppressMetadataRebuild = true;
        try {
          widget.metadata!.syncCapabilities(_collectCapabilities());
        } finally {
          _suppressMetadataRebuild = false;
        }
      }
    }
    _syncRegistration(
      parentInstanceId: parentScope?.instanceId,
      depth: (parentScope?.depth ?? -1) + 1,
    );
    _syncToggleGroupRegistration(KernelToggleGroupScope.maybeOf(context)?.toggleGroup);
  }

  void _syncRegistration({String? parentInstanceId, required int depth}) {
    final reg = _registration;
    if (reg == null) return;
    reg.nodeId = widget.id;
    reg.component = _resolvedComponent;
    reg.role = _resolvedRole;
    reg.parentInstanceId = parentInstanceId;
    reg.depth = depth;
    reg.label = widget.label;
    reg.prompt = widget.prompt;
    reg.sourceRef = widget.sourceRef;
    reg.layout = widget.layout;
    reg.bindKey = widget.bindKey;
    reg.stateReader = widget.stateReader;
    reg.actionHandler = widget.onAction;
    reg.behaviors = widget.behaviors;
    reg.box = widget.box;
    reg.mask = widget.mask;
    reg.group = widget.group;
    reg.layoutGroup = widget.layoutGroup;
    reg.toggleGroup = widget.toggleGroup;
    reg.stateMachine = widget.stateMachine;
    reg.material = widget.material;
    reg.style = widget.style;
    reg.dataSource = widget.dataSource;
    reg.bindings = widget.bindings;
    reg.commandBus = widget.commandBus;
    reg.messageBus = widget.messageBus;
    reg.activatable = widget.activatable;
    reg.handlers = widget.handlers;
    reg.metadata = widget.metadata;
  }

  void _detach() {
    _clearToggleGroupRegistration();
    final reg = _registration;
    if (reg != null) {
      _unbindMetadataLifecycle(reg.instanceId, reg.metadata);
      for (final handler in reg.handlers) {
        handler.onDetach(reg.instanceId);
      }
      reg.activatable?.onDetach(reg.instanceId);
      reg.commandBus?.onDetach(reg.instanceId);
      for (final binding in reg.bindings) {
        binding.onDetach(reg.instanceId);
      }
      reg.stateMachine?.onDetach(reg.instanceId);
      reg.toggleGroup?.onDetach(reg.instanceId);
      reg.layoutGroup?.onDetach(reg.instanceId);
      reg.group?.onDetach(reg.instanceId);
      for (final behavior in reg.behaviors) {
        behavior.onDetach(reg.instanceId);
      }
      _controller?.unregisterNode(reg.instanceId);
      _registration = null;
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reg = _registration;
    var content = (widget.bindBehaviors && widget.behaviors.isNotEmpty)
        ? KernelBehaviorBridge(
            nodeId: reg?.instanceId ?? widget.id,
            behaviors: widget.behaviors,
            onBehaviorMutated: () {
              final toggle = _registeredToggleable;
              final group = _ambientToggleGroup;
              if (toggle != null && group != null) {
                group.syncFromToggle(widget.id, toggle.checked);
              }
              _controller?.notifyBehaviorStateChanged();
            },
            child: widget.child,
          )
        : widget.child;
    final hasBox = widget.bindBox && widget.box != null;
    final hasStyle = widget.bindStyle && widget.style != null;
    final hasMaterial = widget.bindMaterial && widget.material != null;
    final activeMask = widget.bindMask ? widget.mask : null;

    Widget applyVisuals(Widget inner) {
      final maskWrapper = activeMask != null
          ? (Widget surface) => KernelMaskBridge(mask: activeMask, child: surface)
          : null;
      if (hasStyle) {
        return KernelStyleBridge(
          style: widget.style!,
          stateMachine: widget.stateMachine,
          applySurface: true,
          suppressInnerBorder: maskWrapper != null,
          suppressInnerPadding: hasBox,
          wrapSurface: maskWrapper,
          onStyleChanged: () => _controller?.notifyBehaviorStateChanged(),
          child: inner,
        );
      }
      if (hasMaterial) {
        return KernelMaterialBridge(
          material: widget.material!,
          applySurface: true,
          suppressInnerBorder: maskWrapper != null,
          suppressInnerPadding: hasBox,
          wrapSurface: maskWrapper,
          onMaterialChanged: () => _controller?.notifyBehaviorStateChanged(),
          child: inner,
        );
      }
      if (activeMask != null) {
        return KernelMaskBridge(
          mask: activeMask,
          child: inner,
        );
      }
      return inner;
    }

    if (hasBox) {
      content = KernelBoxBridge(
        box: widget.box!,
        decorateBox: (hasStyle || hasMaterial || activeMask != null) ? applyVisuals : null,
        child: content,
      );
    } else {
      content = applyVisuals(content);
    }
    if (widget.bindState && widget.stateMachine != null) {
      content = KernelStateBridge(
        machine: widget.stateMachine!,
        onStateChanged: () => _controller?.notifyBehaviorStateChanged(),
        child: content,
      );
    }
    if (widget.bindings.isNotEmpty) {
      content = KernelBindingBridge(
        bindings: widget.bindings,
        localSource: widget.dataSource,
        onBindingChanged: () => _controller?.notifyBehaviorStateChanged(),
        child: content,
      );
    }
    if (widget.handlers.isNotEmpty) {
      content = KernelHandlerBridge(
        nodeId: reg?.instanceId ?? widget.id,
        handlers: widget.handlers,
        dataSource: widget.dataSource,
        commandBus: widget.commandBus,
        messageBus: widget.messageBus,
        stateMachine: widget.stateMachine,
        activatable: widget.activatable,
        child: content,
      );
    }
    if (widget.commandBus != null || widget.messageBus != null) {
      final inner = content;
      content = Builder(
        builder: (BuildContext ctx) {
          final ambient = KernelMessagingScope.maybeOf(ctx);
          return KernelMessagingScope(
            commandBus: widget.commandBus ?? ambient?.commandBus,
            messageBus: widget.messageBus ?? ambient?.messageBus,
            child: inner,
          );
        },
      );
    }
    if (widget.dataSource != null) {
      content = KernelDataSourceScope(
        source: widget.dataSource!,
        child: content,
      );
    }
    if (widget.activatable != null) {
      content = KernelActivationBridge(
        activatable: widget.activatable!,
        stack: widget.activationStack,
        onActivationChanged: () => _controller?.notifyBehaviorStateChanged(),
        child: content,
      );
    }
    if (widget.bindGroup && (widget.group != null || widget.layoutGroup != null)) {
      content = KernelGroupBridge(
        group: widget.layoutGroup ?? widget.group!,
        onGroupChanged: () => _controller?.notifyBehaviorStateChanged(),
        child: content,
      );
    }
    if (widget.bindGroup && widget.toggleGroup != null) {
      content = KernelToggleGroupBridge(
        toggleGroup: widget.toggleGroup!,
        onToggleGroupChanged: () => _controller?.notifyBehaviorStateChanged(),
        child: content,
      );
    }
    if (reg == null) return content;
    return KernelNodeScope(
      instanceId: reg.instanceId,
      nodeId: reg.nodeId,
      depth: reg.depth,
      metadata: widget.metadata,
      capabilities: _collectCapabilities(),
      child: KeyedSubtree(
        key: _measureKey,
        child: content,
      ),
    );
  }
}
