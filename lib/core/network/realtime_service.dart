import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import 'api_config.dart';
import 'token_storage.dart';

typedef SocketEventCallback = void Function(Map<String, dynamic> payload);

class RealtimeService {
  RealtimeService._();

  static final RealtimeService instance = RealtimeService._();

  io.Socket? _socket;
  final Set<SocketEventCallback> _messageNewListeners = <SocketEventCallback>{};
  final Set<SocketEventCallback> _messageReadListeners = <SocketEventCallback>{};
  final Set<SocketEventCallback> _bookingStatusListeners =
      <SocketEventCallback>{};
  final Set<SocketEventCallback> _requestNewListeners = <SocketEventCallback>{};
  final Set<SocketEventCallback> _notificationNewListeners =
      <SocketEventCallback>{};

  bool get isConnected => _socket?.connected ?? false;

  Future<void> connect() async {
    final String? token = await TokenStorage.instance.getAccessToken();
    if (token == null || token.isEmpty) return;

    disconnect();

    final io.Socket socket = io.io(
      ApiConfig.socketUrl,
      io.OptionBuilder()
          .setTransports(<String>['websocket'])
          .setAuth(<String, dynamic>{'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    socket.on('message:new', (dynamic data) {
      final Map<String, dynamic> map = _toMap(data);
      for (final SocketEventCallback cb in _messageNewListeners.toList()) {
        cb(map);
      }
    });

    socket.on('message:read', (dynamic data) {
      final Map<String, dynamic> map = _toMap(data);
      for (final SocketEventCallback cb in _messageReadListeners.toList()) {
        cb(map);
      }
    });

    socket.on('booking:status_changed', (dynamic data) {
      final Map<String, dynamic> map = _toMap(data);
      for (final SocketEventCallback cb in _bookingStatusListeners.toList()) {
        cb(map);
      }
    });

    socket.on('request:new', (dynamic data) {
      final Map<String, dynamic> map = _toMap(data);
      for (final SocketEventCallback cb in _requestNewListeners.toList()) {
        cb(map);
      }
    });

    socket.on('notification:new', (dynamic data) {
      final Map<String, dynamic> map = _toMap(data);
      for (final SocketEventCallback cb in _notificationNewListeners.toList()) {
        cb(map);
      }
    });

    socket.connect();
    _socket = socket;
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }

  void joinConversation(int convId) {
    _socket?.emit('conversation:join', <String, dynamic>{'conv_id': convId});
  }

  void leaveConversation(int convId) {
    _socket?.emit('conversation:leave', <String, dynamic>{'conv_id': convId});
  }

  void markReadSocket(int convId, int upToMesId) {
    _socket?.emit('message:read', <String, dynamic>{
      'conv_id': convId,
      'up_to_mes_id': upToMesId,
    });
  }

  void emitCallInitiate(int boId) {
    _socket?.emit('call:initiate', <String, dynamic>{'bo_id': boId});
  }

  void emitCallEnd(int boId) {
    _socket?.emit('call:end', <String, dynamic>{'bo_id': boId});
  }

  void addMessageNewListener(SocketEventCallback cb) =>
      _messageNewListeners.add(cb);
  void removeMessageNewListener(SocketEventCallback cb) =>
      _messageNewListeners.remove(cb);

  void addMessageReadListener(SocketEventCallback cb) =>
      _messageReadListeners.add(cb);
  void removeMessageReadListener(SocketEventCallback cb) =>
      _messageReadListeners.remove(cb);

  void addBookingStatusListener(SocketEventCallback cb) =>
      _bookingStatusListeners.add(cb);
  void removeBookingStatusListener(SocketEventCallback cb) =>
      _bookingStatusListeners.remove(cb);

  void addRequestNewListener(SocketEventCallback cb) =>
      _requestNewListeners.add(cb);
  void removeRequestNewListener(SocketEventCallback cb) =>
      _requestNewListeners.remove(cb);

  void addNotificationNewListener(SocketEventCallback cb) =>
      _notificationNewListeners.add(cb);
  void removeNotificationNewListener(SocketEventCallback cb) =>
      _notificationNewListeners.remove(cb);

  Map<String, dynamic> _toMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }
}
