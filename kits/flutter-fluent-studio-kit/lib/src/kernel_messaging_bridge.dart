import 'package:flutter/widgets.dart';

import 'kernel_messaging.dart';

/// Inherited scope propagating nearest [ICommandable] and [IMessageBus] down the widget tree.
class KernelMessagingScope extends InheritedWidget {
  const KernelMessagingScope({
    super.key,
    this.commandBus,
    this.messageBus,
    required super.child,
  });

  final ICommandable? commandBus;
  final IMessageBus? messageBus;

  static KernelMessagingScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelMessagingScope>();
  }

  static ICommandable? commandBusOf(BuildContext context) => maybeOf(context)?.commandBus;

  static IMessageBus? messageBusOf(BuildContext context) => maybeOf(context)?.messageBus;

  @override
  bool updateShouldNotify(KernelMessagingScope oldWidget) =>
      commandBus != oldWidget.commandBus || messageBus != oldWidget.messageBus;
}
