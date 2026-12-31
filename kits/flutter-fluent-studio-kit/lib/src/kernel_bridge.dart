import 'kernel_bridge_interface.dart';
import 'kernel_bridge_stub.dart'
    if (dart.library.js_interop) 'kernel_bridge_web.dart'
    if (dart.library.io) 'kernel_bridge_io.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';

export 'kernel_bridge_interface.dart';

/// Reads `KERNEL_UI_BRIDGE_PORT` + `KERNEL_UI_BRIDGE_TOKEN` on `dart:io`, or enables `postMessage` when embedded on Web.
KernelBridgeConfig? resolveKernelEnvBridgeConfig() => resolveEnvBridgeConfigImpl();

/// Creates a loopback HTTP + WebSocket bridge on `dart:io` or a `postMessage` bridge on Web.
KernelRuntimeBridge createKernelRuntimeBridge(
  KernelRuntimeController controller,
  KernelBridgeConfig config,
) =>
    createRuntimeBridgeImpl(controller, config);
