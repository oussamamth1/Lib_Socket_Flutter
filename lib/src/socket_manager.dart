// lib/src/socket_manager.dart - Enhanced manager with message listeners and Riverpod
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_riverpod/src/models/chat_models.dart';
import 'package:socket_io_riverpod/src/models/conversation_models.dart';
import 'package:socket_io_riverpod/src/models/message.dart';
import 'package:socket_io_riverpod/src/providers/conversation_provider.dart';
import 'socket_config.dart';
import 'models/socket_state.dart';

typedef ConnectionStateCallback = void Function(SocketConnectionState state);
typedef HeadersProvider = Future<Map<String, String>> Function();

// Define WebsocketEvents class if not already defined
class WebsocketEvents {
  static const String chatConversationMessageCreated =
      'chat.conversation.message.new';
  static const String ping = 'ping';
}

// Riverpod providers for socket state management
final socketConnectionProvider = StateProvider<SocketConnectionState>((ref) {
  return SocketConnectionState();
});

final messagesProvider =
    StateNotifierProvider<MessagesNotifier, List<ChatMessage>>((ref) {
      return MessagesNotifier();
    });
final conversationProvider =
    StateNotifierProvider<ConversationNotifier, List<Conversation>>((ref) {
      return ConversationNotifier();
    });

// Messages state notifier
class MessagesNotifier extends StateNotifier<List<ChatMessage>> {
  MessagesNotifier() : super([]);

  void addMessage(ChatMessage message) {
    state = [...state, message];
  }

  void updateMessage(String messageId, ChatMessage updatedMessage) {
    state = [
      for (final msg in state)
        if (msg.id == messageId) updatedMessage else msg,
    ];
  }

  void removeMessage(String messageId) {
    state = state.where((msg) => msg.id != messageId).toList();
  }

  void clearMessages() {
    state = [];
  }
}

class ConversationNotifier extends StateNotifier<List<Conversation>> {
  ConversationNotifier() : super([]);

  void addConversation(Conversation message) {
    state = [...state, message];
  }

  void updateConversation(String messageId, Conversation updatedMessage) {
    state = [
      for (final msg in state)
        if (msg.clientUserId == messageId) updatedMessage else msg,
    ];
  }

  void removeconversation(String messageId) {
    state = state.where((msg) => msg.id != messageId).toList();
  }
  // void updateMessage(String messageId, ChatMessage updatedMessage) {
  //   state = [
  //     for (final msg in state)
  //       if (msg.id == messageId) updatedMessage else msg,
  //   ];
  // }

  // void removeMessage(String messageId) {
  //   state = state.where((msg) => msg.id != messageId).toList();
  // }

  // void clearMessages() {
  //   state = [];
  // }
}

class SocketIOManager {
  late IO.Socket socket;
  late SocketConfig configS;
  HeadersProvider? _headersProvider;
  ProviderContainer? _providerContainer;

  SocketIOManager._();
  static final SocketIOManager _instance = SocketIOManager._();
  static SocketIOManager get instance => _instance;

  SocketConnectionState _state = const SocketConnectionState();
  SocketConnectionState get state => _state;
  void initializeProviderContainer(ProviderContainer container) {
    _providerContainer = container;
    print('✅ Provider container initialized');

    // Sync initial state with provider
    if (_providerContainer != null) {
      _providerContainer!.read(socketConnectionProvider.notifier).state =
          _state;
    }
  }

  Timer? _reconnectionTimer;
  final List<ConnectionStateCallback> _connectionListeners = [];
  final List<Map<String, dynamic>> _messageQueue = [];

  // Message listeners
  final List<Function(ChatMessage)> _messageListeners = [];
  final List<Function(Conversation)> _ConvrsationListeners = [];

  /// Configure the socket manager with Riverpod container
  void configure(
    SocketConfig config, {
    HeadersProvider? headersProvider,
    ProviderContainer? providerContainer,
  }) {
    configS = config;
    _headersProvider = headersProvider;
    _providerContainer = providerContainer;
  }

  /// Add message listener
  void addMessageListener(Function(ChatMessage) listener) {
    print("addMessageListener");
    try {
      _messageListeners.add(listener);
    } catch (e) {
      print(e);
    }
  }

  /// Add message listener
  void addConversListener(Function(Conversation) listener) {
    print("addMessageListener");
    try {
      _ConvrsationListeners.add(listener);
    } catch (e) {
      print(e);
    }
  }

  /// Remove message listener
  void removeMessageListener(Function(ChatMessage) listener) {
    _messageListeners.remove(listener);
  }

  /// Notify all message listeners
  void _notifyMessageListeners(ChatMessage message) {
    for (final listener in _messageListeners) {
      try {
        listener(message);
      } catch (e) {
        print('Error notifying message listener: $e');
      }
    }

    // Update Riverpod state
    if (_providerContainer != null) {
      _providerContainer!.read(messagesProvider.notifier).addMessage(message);
    }
  }

  void _notifyConversationListeners(Conversation message) {
    for (final listener in _ConvrsationListeners) {
      try {
        listener(message);
      } catch (e) {
        print('Error notifying message listener: $e');
      }
    }

    // Update Riverpod state
    if (_providerContainer != null) {
      _providerContainer!
          .read(conversationProvider.notifier)
          .addConversation(message);
    }
  }

  /// Add connection state listener
  //   void addConnectionListener(ConnectionStateCallback listener) {
  //     _connectionListeners.add(listener);
  //   }
  // /// Add connection listener for UI components
  void addConnectionListener(ConnectionStateCallback listener) {
    _connectionListeners.add(listener);

    // Immediately call with current state
    listener(_state);
  }

  /// Remove connection state listener
  void removeConnectionListener(ConnectionStateCallback listener) {
    _connectionListeners.remove(listener);
  }

  void _updateState(SocketConnectionState newState) {
    print('Updating state: $newState');
    _state = newState;
    _notifyListeners();

    if (_providerContainer != null) {
      // Check state before update
      final beforeUpdate = _providerContainer!.read(socketConnectionProvider);
      print('Provider state BEFORE update: $beforeUpdate');

      // Update the provider state
      _providerContainer!.read(socketConnectionProvider.notifier).state =
          newState;

      // Check state after update
      final afterUpdate = _providerContainer!.read(socketConnectionProvider);
      print('Provider state AFTER update: $afterUpdate');

      print('✅ Provider state updated successfully');
    } else {
      print('⚠️ Provider container is null, state not updated');
    }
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
        _updateState(
          SocketConnectionState(
            isConnected: true,
            isReconnecting: false,
            reconnectionAttempts: 0,
            socketId: socket.id,
          ),
        );
      }

      _updateState(
        SocketConnectionState(
          isConnected: true,
          isReconnecting: false,
          reconnectionAttempts: 0,
          socketId: socket.id,
        ),
      );
      if (configS.enableLogging) {
        print('✅ Socket connected ');
      }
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
    socket.on("chat.conversation.update", (data) {
      print("Raw socket Conversation received: $data"); // Debug print
      socket.emit(WebsocketEvents.ping, {'message': 'Testing connection'});
      var message = Conversation.fromJson(data);
      if (configS.currentUserID != message.clientUserId) {
        print(
          "Message parsed successfully: ${configS.currentUserID} ${message.guideLastReadMessageId} ",
        );
        try {
          var message = Conversation.fromJson(data);
          print("Message parsed successfullyID: ${message?.id}");

          // Notify all message listeners
          _notifyConversationListeners(message);

          if (configS.enableLogging) {
            print(
              "📨 Message broadcasted to ${_messageListeners.length} listeners",
            );
          }
        } catch (e) {
          print("Error parsing message: $e");
          print("Raw data causing error: $data");

          // You might want to emit an error event or handle this gracefully
          _updateState(_state.copyWith(error: 'Message parsing error: $e'));
        }
      }
    });

    // Enhanced message listener with better error handling
    socket.on(WebsocketEvents.chatConversationMessageCreated, (data) {
      print("Raw socket onMessage received: $data"); // Debug print
      socket.emit(WebsocketEvents.ping, {'message': 'Testing connection'});
      var message = ChatMessage.fromJson(data);
      if (configS.currentUserID != message.senderId) {
        print(
          "Message parsed successfully: ${configS.currentUserID} ${message.senderId} ",
        );
        try {
          var message = ChatMessage.fromJson(data);
          print("Message parsed successfully: ${message.content}");

          // Notify all message listeners
          _notifyMessageListeners(message);

          if (configS.enableLogging) {
            print(
              "📨 Message broadcasted to ${_messageListeners.length} listeners",
            );
          }
        } catch (e) {
          print("Error parsing message: $e");
          print("Raw data causing error: $data");

          // You might want to emit an error event or handle this gracefully
          _updateState(_state.copyWith(error: 'Message parsing error: $e'));
        }
      }
    });
    // Enhanced message listener with better error handling
    // socket.on("chat.message.new", (data) {
    //   print("Raw socket onMessages received: $data"); // Debug print
    //   socket.emit(WebsocketEvents.ping, {'message': 'Testing connection'});

    //   try {
    //     var message = ChatMessage.fromJson(data);
    //     print("Message parsed successfully: ${message.content}");

    //     // Notify all message listeners
    //     _notifyMessageListeners(message);

    //     if (configS.enableLogging) {
    //       print(
    //         "📨 Message broadcasted to ${_messageListeners.length} listeners",
    //       );
    //     }
    //   } catch (e) {
    //     print("Error parsing message: $e");
    //     print("Raw data causing error: $data");

    //     // You might want to emit an error event or handle this gracefully
    //     _updateState(_state.copyWith(error: 'Message parsing error: $e'));
    //   }
    // });

    // // Original chat message listener (keeping for backward compatibility)
    // socket.on('chat.conversation.message.new', (data) {
    //   if (data != null) {
    //     try {
    //       final message = ChatMessage.fromJson(data);
    //       final conversationId = data['conversationId'] ?? 'default';
    //       print("chat.conversation.message.new - ChatMessage received");

    //       // If you want to handle ChatMessage differently, you can do so here
    //       // For now, we'll just log it
    //       if (configS.enableLogging) {
    //         print("📨 ChatMessage received for conversation: $conversationId");
    //       }
    //     } catch (e) {
    //       print("Error parsing ChatMessage: $e");
    //       print("Raw ChatMessage data: $data");
    //     }
    //   }
    // });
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
    ProviderContainer? providerContainer,
  }) async {
    disconnect();
    configure(
      newConfig,
      headersProvider: headersProvider,
      providerContainer: providerContainer,
    );
    await initialize();
  }

  /// Get current messages from Riverpod state
  List<ChatMessage> getCurrentMessages() {
    if (_providerContainer != null) {
      return _providerContainer!.read(messagesProvider);
    }
    return [];
  }

  /// Clear all messages
  void clearMessages() {
    if (_providerContainer != null) {
      _providerContainer!.read(messagesProvider.notifier).clearMessages();
    }
  }

  /// Send a message (convenience method)
  void sendMessage(String content, String conversationId) {
    final messageData = {
      'content': content,
      'conversationId': conversationId,
      'timestamp': DateTime.now().toIso8601String(),
    };

    sendEvent('send.message', messageData);
  }
}
