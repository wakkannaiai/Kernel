import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'kernel_bridge_interface.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';

@JS('window')
external JSObject get _jsWindow;

@JS('Object.is')
external bool _jsObjectIs(JSAny? a, JSAny? b);

JSObject? _getParentWindow() {
  final raw = _jsWindow.getProperty<JSAny?>('parent'.toJS);
  if (raw == null || !raw.typeofEquals('object')) return null;
  final parent = raw as JSObject;
  if (_jsObjectIs(_jsWindow, parent)) return null;
  return parent;
}

String _readLocationSearch() {
  final loc = _jsWindow.getProperty<JSAny?>('location'.toJS);
  if (loc == null || !loc.typeofEquals('object')) return '';
  final search = (loc as JSObject).getProperty<JSAny?>('search'.toJS);
  if (search == null || !search.typeofEquals('string')) return '';
  return (search as JSString).toDart;
}

Map<String, String> _parseQueryParams() {
  final rawSearch = _readLocationSearch();
  final trimmed = rawSearch.startsWith('?') ? rawSearch.substring(1) : rawSearch;
  if (trimmed.isEmpty) return const <String, String>{};
  try {
    return Uri.splitQueryString(trimmed);
  } catch (_) {
    return const <String, String>{};
  }
}

Object? _normalizeJsValue(Object? value) {
  if (value is Map) {
    final normalized = <String, Object?>{};
    value.forEach((Object? key, Object? val) {
      normalized[key.toString()] = _normalizeJsValue(val);
    });
    return normalized;
  }
  if (value is List) {
    return value.map(_normalizeJsValue).toList(growable: false);
  }
  return value;
}

KernelBridgeConfig? resolveEnvBridgeConfigImpl() {
  final query = _parseQueryParams();
  final debugFlag = query['kernel_debug']?.trim().toLowerCase();
  if (debugFlag == '0' || debugFlag == 'false') return null;

  final embedded = _getParentWindow() != null;
  final explicitDebug = debugFlag == '1' || debugFlag == 'true';
  if (!embedded && !explicitDebug) return null;

  return KernelBridgeConfig(
    port: 0,
    token: query['kernel_debug_token']?.trim() ?? '',
    host: 'postMessage',
    enabled: true,
    allowOperate: true,
    allowOverlay: true,
  );
}

KernelRuntimeBridge createRuntimeBridgeImpl(
  KernelRuntimeController controller,
  KernelBridgeConfig config,
) =>
    _WebKernelRuntimeBridge(controller, config);

class _WebKernelRuntimeBridge implements KernelRuntimeBridge {
  _WebKernelRuntimeBridge(this._controller, this._config);

  final KernelRuntimeController _controller;
  final KernelBridgeConfig _config;
  JSFunction? _jsListener;
  VoidCallback? _removeEventListener;
  bool _started = false;

  @override
  int? get boundPort => null;

  @override
  Future<void> start() async {
    if (_started) return;
    _controller.allowOperate = _config.allowOperate;
    _controller.allowOverlay = _config.allowOverlay;
    if (_config.sourceFile != null && _config.sourceFile!.isNotEmpty) {
      _controller.sourceFile = _config.sourceFile;
    }
    if (!_config.enabled) return;

    _started = true;
    final listener = _onMessage.toJS;
    _jsListener = listener;
    _jsWindow.callMethod<JSAny?>('addEventListener'.toJS, 'message'.toJS, listener);
    _removeEventListener = _controller.addEventListener(_postEnvelopeToParent);

    // Emit readiness after Dart + Flutter Web finish booting so the host never misses sync.
    _postEnvelopeToParent(<String, Object?>{
      'event': 'Protocol.ready',
      'sessionId': _controller.sessionId,
      'params': <String, Object?>{
        'protocol': 'kuip',
        'version': kKuipProtocolVersion,
        'platform': _controller.platform,
        if (_controller.appTitle != null) 'title': _controller.appTitle,
      },
    });
  }

  void _onMessage(JSAny? rawEvent) {
    if (rawEvent == null || !rawEvent.typeofEquals('object')) return;
    final ev = rawEvent as JSObject;
    final rawSource = ev.getProperty<JSAny?>('source'.toJS);
    if (rawSource == null || !rawSource.typeofEquals('object')) return;
    final source = rawSource as JSObject;

    final parent = _getParentWindow();
    if (parent != null && !_jsObjectIs(source, parent)) return;

    final rawData = ev.getProperty<JSAny?>('data'.toJS)?.dartify();
    final data = _normalizeJsValue(rawData);
    if (data is! Map<String, Object?>) return;
    if (data['id'] is! String || data['method'] is! String) return;
    if (_config.token.isNotEmpty && data['token'] != _config.token) return;

    unawaited(_dispatchRpc(source, data));
  }

  Future<void> _dispatchRpc(JSObject source, Map<String, Object?> request) async {
    Map<String, Object?> response;
    try {
      response = await _controller.handleRpcRequest(request);
    } catch (err) {
      response = <String, Object?>{
        'id': request['id'],
        'sessionId': _controller.sessionId,
        'ok': false,
        'error': err.toString(),
      };
    }
    source.callMethod<JSAny?>('postMessage'.toJS, response.jsify(), '*'.toJS);
  }

  void _postEnvelopeToParent(Map<String, Object?> envelope) {
    final parent = _getParentWindow();
    if (parent == null) return;
    parent.callMethod<JSAny?>('postMessage'.toJS, envelope.jsify(), '*'.toJS);
  }

  @override
  Future<void> stop() async {
    _removeEventListener?.call();
    _removeEventListener = null;
    final listener = _jsListener;
    _jsListener = null;
    if (listener != null) {
      _jsWindow.callMethod<JSAny?>('removeEventListener'.toJS, 'message'.toJS, listener);
    }
    _started = false;
  }
}
