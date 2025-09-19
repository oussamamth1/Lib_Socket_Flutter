// lib/src/socket_manager.dart - Enhanced manager
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart';
import 'package:socket_io_riverpod/src/models/chat_models.dart';
import 'socket_config.dart';
import 'models/socket_state.dart';

typedef ConnectionStateCallback = void Function(SocketConnectionState state);
typedef HeadersProvider = Future<Map<String, String>> Function();

class SocketIOManager {
  late IO.Socket socket;
  late SocketConfig configS;
  HeadersProvider? _headersProvider;

  SocketIOManager._();
  static final SocketIOManager _instance = SocketIOManager._();
  static SocketIOManager get instance => _instance;

  SocketConnectionState _state = const SocketConnectionState();
  SocketConnectionState get state => _state;

  Timer? _reconnectionTimer;
  final List<ConnectionStateCallback> _connectionListeners = [];
  final List<Map<String, dynamic>> _messageQueue = [];

  /// Configure the socket manager
  void configure(SocketConfig config, {HeadersProvider? headersProvider}) {
    configS = config;
    _headersProvider = headersProvider;
  }

  /// Add connection state listener
  void addConnectionListener(ConnectionStateCallback listener) {
    _connectionListeners.add(listener);
  }

  /// Remove connection state listener
  void removeConnectionListener(ConnectionStateCallback listener) {
    _connectionListeners.remove(listener);
  }

  void _updateState(SocketConnectionState newState) {
    _state = newState;
    _notifyListeners();
  }

  void _notifyListeners() {
    for (final listener in _connectionListeners) {
      listener(_state);
    }
  }

  /// Initialize socket with current configuration
  Future<void> initialize() async {
    if (configS == null) {
      throw StateError(
        'SocketIOManager must be configured before initialization',
      );
    }

    await _initializeSocket();
  }

  Future<void> _initializeSocket() async {
    try {
      // Get headers from provider if available
      Map<String, String> headers = Map.from(configS.headers);
      if (_headersProvider != null) {
        final dynamicHeaders = await _headersProvider!();
        headers.addAll(dynamicHeaders);
      }

      if (configS.enableLogging) {
        print('🔌 Initializing socket with URL: ${configS.url}');
        print('📋 Headers: $headers');
      }

      socket = IO.io(
        configS.url,
        IO.OptionBuilder()
            .setTransports(configS.transports)
            .setPath(configS.path)
            .disableMultiplex()
            .setExtraHeaders(headers)
            .enableForceNew()
            .build(),
      );

      _setupSocketListeners();
      socket.connect();
    } catch (e) {
      _updateState(
        _state.copyWith(
          error: 'Initialization failed: $e',
          isConnected: false,
          isReconnecting: false,
        ),
      );
    }
  }

  void _setupSocketListeners() {
    socket.onConnect((_) {
      if (configS.enableLogging) {
        print('✅ Socket connected with ID: ${socket.id}');
      }

      _updateState(
        SocketConnectionState(
          isConnected: true,
          isReconnecting: false,
          reconnectionAttempts: 0,
          socketId: socket.id,
        ),
      );

      _processQueuedMessages();
    });

    socket.onDisconnect((_) {
      if (configS.enableLogging) {
        print('❌ Socket disconnected');
      }

      _updateState(_state.copyWith(isConnected: false, socketId: null));

      _scheduleReconnection();
    });

    socket.onConnectError((err) {
      if (configS.enableLogging) {
        print('🚨 Socket connection error: $err');
      }

      _updateState(
        _state.copyWith(
          isConnected: false,
          isReconnecting: false,
          error: 'Connection error: $err',
        ),
      );

      _scheduleReconnection();
    });

    socket.onError((error) {
      if (configS.enableLogging) {
        print('🚨 Socket error: $error');
      }

      _updateState(_state.copyWith(error: 'Socket error: $error'));
    });
    socket.on('chat.conversation.message.new', (data) {
      if (data != null) {
        final message = ChatMessage.fromJson(data);
        final conversationId = data['conversationId'] ?? 'default';
        print("chat.conversation.message.new");
        //_addMessage(conversationId, message);
      }
    });
  }

  void _scheduleReconnection() {
    if (_state.isReconnecting ||
        _state.reconnectionAttempts >= configS.maxReconnectionAttempts) {
      return;
    }

    _updateState(_state.copyWith(isReconnecting: true));

    // Exponential backoff with jitter
    int backoffSeconds = (1 << _state.reconnectionAttempts);
    double jitter = 1 + (0.1 * (DateTime.now().millisecondsSinceEpoch % 10));
    int delayMs =
        (backoffSeconds * jitter * configS.reconnectionDelay.inMilliseconds)
            .round();

    if (configS.enableLogging) {
      print(
        '🔄 Scheduling reconnection attempt ${_state.reconnectionAttempts + 1} in ${delayMs}ms',
      );
    }

    _reconnectionTimer = Timer(Duration(milliseconds: delayMs), () {
      _updateState(
        _state.copyWith(
          reconnectionAttempts: _state.reconnectionAttempts + 1,
          isReconnecting: false,
        ),
      );

      _initializeSocket();
    });
  }

  void cancelReconnection() {
    _reconnectionTimer?.cancel();
    _updateState(_state.copyWith(isReconnecting: false));
  }

  void sendEvent(String event, dynamic data) {
    if (_state.isConnected) {
      socket.emit(event, data);
      if (configS.enableLogging) {
        print('📤 Sent event: $event with data: $data');
      }
    } else {
      _messageQueue.add({'event': event, 'data': data});
      if (configS.enableLogging) {
        print('📥 Queued event: $event for offline delivery');
      }
    }
  }

  void onEvent(String event, Function(dynamic) callback) {
    socket.on(event, (data) {
      if (configS.enableLogging) {
        print('📨 Received event: $event with data: $data');
      }
      callback(data);
    });
  }

  void disconnect() {
    if (_state.isConnected) {
      socket.disconnect();
    }
    cancelReconnection();
    _updateState(
      _state.copyWith(
        isConnected: false,
        isReconnecting: false,
        socketId: null,
      ),
    );
  }

  void _processQueuedMessages() {
    if (_messageQueue.isEmpty) return;

    if (configS.enableLogging) {
      print('📤 Processing ${_messageQueue.length} queued messages');
    }

    for (var msg in _messageQueue) {
      socket.emit(msg['event'], msg['data']);
    }
    _messageQueue.clear();
  }

  /// Reinitialize with new configuration
  Future<void> reinitialize(
    SocketConfig newConfig, {
    HeadersProvider? headersProvider,
  }) async {
    disconnect();
    configure(newConfig, headersProvider: headersProvider);
    await initialize();
  }
}
