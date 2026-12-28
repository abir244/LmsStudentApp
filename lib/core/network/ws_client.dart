import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/app_config.dart';
import '../storage/secure_storage.dart';

class WsEvent {
  const WsEvent({required this.type, this.data, this.requestId});

  final String type;
  final Map<String, dynamic>? data;
  final String? requestId;
}

class WsClient {
  WsClient({
    required this.secureStorage,
    required this.onSessionRevoked,
    required this.onAuthNeeded,
  });

  final SecureStorageService secureStorage;
  final Future<void> Function() onSessionRevoked;
  final Future<void> Function() onAuthNeeded;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  bool _disposed = false;
  bool _manuallyClosed = false;
  int _retryAttempt = 0;

  final _eventsController = StreamController<WsEvent>.broadcast();
  Stream<WsEvent> get events => _eventsController.stream;

  Future<void> connect() async {
    if (_disposed) return;
    final token = await secureStorage.getAccessToken();
    if (token == null || token.isEmpty) return;

    _manuallyClosed = false;
    _cleanupSocket();

    try {
      final channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));
      _channel = channel;

      _sub = channel.stream.listen(
        _onMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: () {
          final closeCode = _channel?.closeCode;
          _handleCloseCode(closeCode);
        },
      );

      // Authenticate within 10 seconds per API spec.
      send('auth', {'token': token});
      _retryAttempt = 0;

      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => send('ping', {}),
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  /// Re-send auth after a token refresh so the live socket stays connected.
  void reauthenticate(String newAccessToken) {
    if (_channel != null) {
      send('auth', {'token': newAccessToken});
    }
  }

  void send(String type, Map<String, dynamic> data, {String? requestId}) {
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(
        jsonEncode({
          'type': type,
          'data': data,
          if (requestId != null) 'requestId': requestId,
        }),
      );
    } catch (_) {}
  }

  void _onMessage(dynamic raw) {
    if (raw is! String) return;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return;
      final type = (json['type'] ?? '').toString();
      final data = json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : null;
      _eventsController.add(
        WsEvent(
          type: type,
          data: data,
          requestId: json['requestId']?.toString(),
        ),
      );
    } catch (e) {
      debugPrint('WS decode error: $e');
    }
  }

  Future<void> _handleCloseCode(int? code) async {
    _pingTimer?.cancel();
    if (_manuallyClosed || _disposed) return;

    if (code == 4403) {
      await onSessionRevoked();
      return;
    }
    if (code == 4401) {
      await onAuthNeeded();
    }
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_manuallyClosed || _disposed) return;
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();

    final baseSeconds = min(30, pow(2, _retryAttempt).toInt());
    final jitterMs = Random().nextInt(500);
    _retryAttempt = min(_retryAttempt + 1, 6);

    _reconnectTimer = Timer(
      Duration(seconds: baseSeconds, milliseconds: jitterMs),
      connect,
    );
  }

  void disconnect() {
    _manuallyClosed = true;
    _reconnectTimer?.cancel();
    _cleanupSocket();
  }

  void _cleanupSocket() {
    _pingTimer?.cancel();
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    disconnect();
    _eventsController.close();
  }
}
