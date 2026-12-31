import 'kernel_bridge_interface.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';

KernelBridgeConfig? resolveEnvBridgeConfigImpl() => null;

KernelRuntimeBridge createRuntimeBridgeImpl(
  KernelRuntimeController controller,
  KernelBridgeConfig config,
) =>
    _StubKernelRuntimeBridge();

class _StubKernelRuntimeBridge implements KernelRuntimeBridge {
  @override
  int? get boundPort => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}
}
