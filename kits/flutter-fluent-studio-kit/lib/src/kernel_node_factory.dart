import 'package:flutter/widgets.dart';

import 'kernel_behaviors.dart';
import 'kernel_binding.dart';
import 'kernel_box.dart';
import 'kernel_handler.dart';
import 'kernel_mask.dart';
import 'kernel_material.dart';
import 'kernel_messaging.dart';
import 'kernel_metadata.dart';
import 'kernel_node.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';
import 'kernel_state.dart';
import 'kernel_style.dart';

/// Factory centralizing `KernelNode` construction for framework-agnostic `Kernel*` controls.
Widget buildKernelControlNode({
  required String id,
  required Widget child,
  String? component,
  KernelNodeRole? role,
  String? label,
  String? prompt,
  String? sourceRef,
  String? layout,
  String? bindKey,
  KernelNodeStateReader? stateReader,
  KernelNodeActionHandler? onAction,
  List<IOperatable> behaviors = const <IOperatable>[],
  bool bindBehaviors = true,
  IBox? box,
  bool bindBox = true,
  IMask? mask,
  bool bindMask = true,
  IStatable? stateMachine,
  bool bindState = true,
  IMaterial? material,
  bool bindMaterial = true,
  IStylable? style,
  bool bindStyle = true,
  IDataSource? dataSource,
  List<IDataBindable> bindings = const <IDataBindable>[],
  ICommandable? commandBus,
  IMessageBus? messageBus,
  List<IHandler> handlers = const <IHandler>[],
  IRuntimeMetadata? metadata,
}) {
  return KernelNode(
    id: id,
    component: component,
    role: role,
    label: label,
    prompt: prompt,
    sourceRef: sourceRef,
    layout: layout,
    bindKey: bindKey,
    stateReader: stateReader,
    onAction: onAction,
    behaviors: behaviors,
    bindBehaviors: bindBehaviors,
    box: box,
    bindBox: bindBox,
    mask: mask,
    bindMask: bindMask,
    stateMachine: stateMachine,
    bindState: bindState,
    material: material,
    bindMaterial: bindMaterial,
    style: style,
    bindStyle: bindStyle,
    dataSource: dataSource,
    bindings: bindings,
    commandBus: commandBus,
    messageBus: messageBus,
    handlers: handlers,
    metadata: metadata,
    child: child,
  );
}
