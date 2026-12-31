/// Platform-agnostic handle for the optional loopback Kernel UI Runtime bridge.
abstract class KernelRuntimeBridge {
  /// Bound TCP port (non-zero once started on `dart:io` platforms).
  int? get boundPort;

  Future<void> start();
  Future<void> stop();
}
