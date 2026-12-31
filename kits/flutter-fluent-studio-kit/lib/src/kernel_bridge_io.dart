import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'kernel_bridge_interface.dart';
import 'kernel_runtime_registry.dart';
import 'kernel_runtime_types.dart';

bool _envFlag(String name, {bool fallback = true}) {
  final raw = Platform.environment[name]?.trim().toLowerCase();
  if (raw == null || raw.isEmpty) return fallback;
  return raw != '0' && raw != 'false' && raw != 'no' && raw != 'off';
}

bool _isLoopbackHost(String host) {
  final norm = host.trim().toLowerCase();
  return norm == '127.0.0.1' || norm == 'localhost' || norm == '::1' || norm == '[::1]';
}

KernelBridgeConfig? resolveEnvBridgeConfigImpl() {
  final enabled = _envFlag('KERNEL_UI_BRIDGE_ENABLED', fallback: true);
  if (!enabled) return null;
  final rawPort = Platform.environment['KERNEL_UI_BRIDGE_PORT'];
  final token = Platform.environment['KERNEL_UI_BRIDGE_TOKEN'];
  if (rawPort == null || token == null || token.trim().isEmpty) return null;
  final port = int.tryParse(rawPort.trim());
  if (port == null || port < 0 || port > 65535) return null;
  final host = Platform.environment['KERNEL_UI_BRIDGE_HOST']?.trim();
  return KernelBridgeConfig(
    port: port,
    token: token.trim(),
    host: (host == null || host.isEmpty) ? '127.0.0.1' : host,
    enabled: enabled,
    allowOperate: _envFlag('KERNEL_UI_BRIDGE_ALLOW_OPERATE', fallback: true),
    allowOverlay: _envFlag('KERNEL_UI_BRIDGE_ALLOW_OVERLAY', fallback: true),
  );
}

KernelRuntimeBridge createRuntimeBridgeImpl(
  KernelRuntimeController controller,
  KernelBridgeConfig config,
) =>
    _IoKernelRuntimeBridge(controller, config);

class _IoKernelRuntimeBridge implements KernelRuntimeBridge {
  _IoKernelRuntimeBridge(this._controller, this._config);

  final KernelRuntimeController _controller;
  final KernelBridgeConfig _config;
  HttpServer? _server;
  final Set<WebSocket> _sockets = <WebSocket>{};
  VoidCallback? _removeEventListener;

  @override
  int? get boundPort => _server?.port;

  @override
  Future<void> start() async {
    if (_server != null) return;
    _controller.allowOperate = _config.allowOperate;
    _controller.allowOverlay = _config.allowOverlay;
    if (_config.sourceFile != null && _config.sourceFile!.isNotEmpty) {
      _controller.sourceFile = _config.sourceFile;
    }
    if (!_config.enabled) return;
    if (!_isLoopbackHost(_config.host) && _config.token.trim().isEmpty) {
      throw StateError('Non-loopback KUIP bridge requires a non-empty token.');
    }
    final addr = _config.host == '127.0.0.1'
        ? InternetAddress.loopbackIPv4
        : InternetAddress.tryParse(_config.host) ?? InternetAddress.loopbackIPv4;
    _server = await HttpServer.bind(addr, _config.port);
    _removeEventListener = _controller.addEventListener(_broadcastEvent);
    unawaited(_serve(_server!));
  }

  Future<void> _serve(HttpServer server) async {
    await for (final req in server) {
      unawaited(_handleHttp(req));
    }
  }

  bool _isAuthorized(HttpRequest req) {
    final header = req.headers.value('x-kernel-token');
    if (header == _config.token) return true;
    final queryToken = req.uri.queryParameters['token'];
    return queryToken == _config.token;
  }

  Future<void> _handleHttp(HttpRequest req) async {
    req.response.headers.set('content-type', 'application/json; charset=utf-8');
    if (!_isAuthorized(req)) {
      req.response.statusCode = HttpStatus.unauthorized;
      req.response.write(jsonEncode(<String, Object?>{
        'ok': false,
        'error': 'Unauthorized Kernel runtime token.',
      }));
      await req.response.close();
      return;
    }

    if (req.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(req)) {
      final socket = await WebSocketTransformer.upgrade(req);
      _sockets.add(socket);
      socket.listen(
        (Object? data) => unawaited(_handleWsMessage(socket, data)),
        onDone: () => _sockets.remove(socket),
        onError: (_) => _sockets.remove(socket),
      );
      return;
    }

    if (req.method == 'POST' && req.uri.path == '/rpc') {
      try {
        final body = await utf8.decoder.bind(req).join();
        final decoded = jsonDecode(body);
        if (decoded is! Map) {
          req.response.statusCode = HttpStatus.badRequest;
          req.response.write(jsonEncode(<String, Object?>{
            'ok': false,
            'error': 'RPC body must be a JSON object.',
          }));
          await req.response.close();
          return;
        }
        final response =
            await _controller.handleRpcRequest(Map<String, Object?>.from(decoded));
        req.response.statusCode = HttpStatus.ok;
        req.response.write(jsonEncode(response));
      } catch (err) {
        req.response.statusCode = HttpStatus.badRequest;
        req.response.write(jsonEncode(<String, Object?>{
          'ok': false,
          'error': err.toString(),
        }));
      } finally {
        await req.response.close();
      }
      return;
    }

    req.response.statusCode = HttpStatus.notFound;
    req.response.write(jsonEncode(<String, Object?>{
      'ok': false,
      'error': 'Unknown route: ${req.uri.path}',
    }));
    await req.response.close();
  }

  Future<void> _handleWsMessage(WebSocket socket, Object? data) async {
    if (data is! String) return;
    try {
      final decoded = jsonDecode(data);
      if (decoded is! Map) return;
      final response =
          await _controller.handleRpcRequest(Map<String, Object?>.from(decoded));
      socket.add(jsonEncode(response));
    } catch (err) {
      socket.add(jsonEncode(<String, Object?>{
        'id': '0',
        'ok': false,
        'error': err.toString(),
      }));
    }
  }

  void _broadcastEvent(Map<String, Object?> envelope) {
    if (_sockets.isEmpty) return;
    final encoded = jsonEncode(envelope);
    for (final socket in List<WebSocket>.of(_sockets)) {
      try {
        socket.add(encoded);
      } catch (_) {
        _sockets.remove(socket);
      }
    }
  }

  @override
  Future<void> stop() async {
    _removeEventListener?.call();
    _removeEventListener = null;
    for (final socket in List<WebSocket>.of(_sockets)) {
      await socket.close();
    }
    _sockets.clear();
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }
}
