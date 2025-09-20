// lib/src/providers/chat_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:dio/dio.dart';
import 'package:socket_io_riverpod/socket_io_riverpod.dart';
import 'package:socket_io_riverpod/src/models/message.dart';
import 'package:socket_io_riverpod/src/socket_manager.dart';

import 'dart:convert';
import 'socket_providers.dart';
import '../models/chat_models.dart';

part 'chat_providers.g.dart';

// Configuration providers
final dioProvider = Provider<Dio>((ref) {
  return Dio();
});

// Get base URL from socket configuration
final baseUrlProvider = Provider<String>((ref) {
  final socketManager = SocketIOManager.instance;
  // Assume you have a way to get base URL from config
  return socketManager.configS.url.replaceAll(
    '/socket.io',
    '',
  ); // Remove socket.io path for API calls
});

// Get auth token from socket headers or storage
final authTokenProvider = Provider<String?>((ref) {
  final socketManager = SocketIOManager.instance;
  // Extract token from socket config headers
  final headers = socketManager.configS.headers;
  final authHeader = headers['Authorization'];
  if (authHeader != null && authHeader.startsWith('Bearer ')) {
    return authHeader.substring(7); // Remove 'Bearer ' prefix
  }
  return null;
});

@riverpod
class ChatMessages extends _$ChatMessages {
  late SocketIOManager _socketManager;

  @override
  Map<String, List<ChatMessage>> build() {
    _socketManager = SocketIOManager.instance;
    _setupMessageListeners();
    return {};
  }

  void _setupMessageListeners() {
    // Use the enhanced socket manager's message listener
    _socketManager.addMessageListener((ChatMessage message) {
      // Convert Message to ChatMessage if needed
      final chatMessage = _convertMessageToChatMessage(message);
      if (chatMessage != null) {
        final conversationId = message.conversationId ?? 'default';
        _addMessage(conversationId, chatMessage);
      }
    });

    // Listen for traditional chat message events
    _socketManager.onEvent('chat.conversation.message.new', (data) {
      if (data != null) {
        try {
          final message = ChatMessage.fromJson(data);
          final conversationId = data['conversationId'] ?? 'default';
          print("chat.conversation.message.new received");
          _addMessage(conversationId, message);
        } catch (e) {
          print("Error parsing chat message: $e");
        }
      }
    });

    // Listen for message status updates
    _socketManager.onEvent('messageStatus', (data) {
      if (data != null) {
        final messageId = data['messageId'];
        final status = MessageStatus.values.firstWhere(
          (s) => s.name == data['status'],
          orElse: () => MessageStatus.sent,
        );
        _updateMessageStatus(messageId, status);
      }
    });

    // Listen for typing indicators
    _socketManager.onEvent('userTyping', (data) {
      if (data != null) {
        ref
            .read(typingUsersProvider.notifier)
            .addTypingUser(
              data['conversationId'],
              data['userId'],
              data['userName'],
            );
      }
    });

    _socketManager.onEvent('userStoppedTyping', (data) {
      if (data != null) {
        ref
            .read(typingUsersProvider.notifier)
            .removeTypingUser(data['conversationId'], data['userId']);
      }
    });

    // Listen for message delivered/read receipts
    _socketManager.onEvent('messageDelivered', (data) {
      if (data != null) {
        final messageId = data['messageId'];
        _updateMessageStatus(messageId, MessageStatus.delivered);
      }
    });

    _socketManager.onEvent('messageRead', (data) {
      if (data != null) {
        final messageId = data['messageId'];
        _updateMessageStatus(messageId, MessageStatus.read);
      }
    });
  }

  // Helper method to convert Message to ChatMessage
  ChatMessage? _convertMessageToChatMessage(ChatMessage message) {
    try {
      return ChatMessage(
        id: message.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        content: message.content ?? '',
        senderId: message.senderId ?? '',
        senderName: message.senderName ?? 'Unknown',
        senderAvatar: message.senderAvatar,
        timestamp: message.timestamp ?? DateTime.now(),
        status: MessageStatus.sending,
        conversationId: message.conversationId,
        replyToId: message.replyToId,
        // messageType: message.type != null
        //     ? MessageType.values.firstWhere(
        //         (t) => t.name == message.type,
        //         orElse: () => MessageType.text,
        //       )
        //     : MessageType.text,
      );
    } catch (e) {
      print("Error converting Message to ChatMessage: $e");
      return null;
    }
  }

  void _addMessage(String conversationId, ChatMessage message) {
    final currentMessages = state[conversationId] ?? [];

    // Check if message already exists to avoid duplicates
    final messageExists = currentMessages.any((msg) => msg.id == message.id);
    if (messageExists) {
      print("Message ${message.id} already exists, skipping");
      return;
    }

    // Insert message in chronological order
    final updatedMessages = [...currentMessages, message];
    updatedMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    state = {...state, conversationId: updatedMessages};

    print(
      "Added message to conversation $conversationId. Total messages: ${updatedMessages.length}",
    );
  }

  void _updateMessageStatus(String messageId, MessageStatus status) {
    final updatedState = <String, List<ChatMessage>>{};
    bool messageFound = false;

    for (final entry in state.entries) {
      final updatedMessages = entry.value.map((message) {
        if (message.id == messageId) {
          messageFound = true;
          return message.copyWith(status: status);
        }
        return message;
      }).toList();
      updatedState[entry.key] = updatedMessages;
    }

    if (messageFound) {
      state = updatedState;
      print("Updated message $messageId status to ${status.name}");
    }
  }

  // Load messages from API
  Future<void> loadMessages(
    String conversationId, {
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      // Set loading state
      ref
          .read(chatLoadingStatesProvider.notifier)
          .setLoading(conversationId, true);

      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available for loading messages");
        return;
      }

      final response = await dio.get(
        "$baseUrl/api/message/conversation/$conversationId",
        queryParameters: {"limit": limit, "offset": offset},
        options: Options(
          headers: {"Authorization": "Bearer $token"},
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data;

        if (data.containsKey('results') && data['results'] != null) {
          final List<dynamic> results = data['results'];
          final messages = results
              .map((item) {
                try {
                  return ChatMessage.fromJson(item);
                } catch (e) {
                  print("Error parsing message: $e");
                  return null;
                }
              })
              .whereType<ChatMessage>()
              .toList()
              .reversed // Reverse to show latest messages at bottom
              .toList();

          // Replace existing messages for this conversation if offset is 0
          // Otherwise append to existing messages
          if (offset == 0) {
            state = {...state, conversationId: messages};
          } else {
            final existingMessages = state[conversationId] ?? [];
            final allMessages = [...messages, ...existingMessages];
            // Remove duplicates and sort
            final uniqueMessages = <String, ChatMessage>{};
            for (final msg in allMessages) {
              uniqueMessages[msg.id] = msg;
            }
            final sortedMessages = uniqueMessages.values.toList()
              ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

            state = {...state, conversationId: sortedMessages};
          }

          print(
            "Loaded ${messages.length} messages from conversation $conversationId",
          );
        }
      } else {
        print(
          "Failed to load messages for conversation $conversationId: ${response.statusCode}",
        );
      }
    } catch (e) {
      print("Error fetching messages: $e");
      // You might want to show an error to the user here
    } finally {
      ref
          .read(chatLoadingStatesProvider.notifier)
          .setLoading(conversationId, false);
    }
  }

  // Send message via API and Socket
  Future<void> sendMessage(
    String conversationId,
    String content, {
    String? replyToId,
    MessageType type = MessageType.text,
    Map<String, dynamic>? metadata,
  }) async {
    if (content.trim().isEmpty && type == MessageType.text) return;

    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    final currentUser = ref.read(currentUserProvider);

    final message = ChatMessage(
      id: messageId,
      content: content,
      senderId: currentUser.id,
      senderName: currentUser.name,
      senderAvatar: currentUser.avatar,
      timestamp: DateTime.now(),
      status: MessageStatus.sending,
      conversationId: conversationId,
      replyToId: replyToId,
     // messageType: type,
      metadata: metadata,
    );

    // Add to local state immediately for optimistic UI
    _addMessage(conversationId, message);

    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        _updateMessageStatus(messageId, MessageStatus.failed);
        return;
      }

      final messageData = {
        'id': messageId,
        'conversationId': conversationId,
        'content': content,
        'senderId': currentUser.id,
        'senderName': currentUser.name,
        'senderAvatar': currentUser.avatar,
        'type': type.name,
        'replyToId': replyToId,
        'metadata': metadata,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Send via HTTP API first
      final response = await dio.post(
        "$baseUrl/api/message",
        data: messageData,
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Message sent via API: $messageId");

        // Send via socket for real-time delivery
        _socketManager.sendEvent('send.message', messageData);

        // Update status to sent
        _updateMessageStatus(messageId, MessageStatus.sent);
      } else {
        print("Failed to send message via API: ${response.statusCode}");
        _updateMessageStatus(messageId, MessageStatus.failed);
      }
    } catch (e) {
      print('Error sending message: $e');
      _updateMessageStatus(messageId, MessageStatus.failed);
    }
  }

  // Send typing indicator
  void sendTypingIndicator(String conversationId, bool isTyping) {
    final currentUser = ref.read(currentUserProvider);

    if (isTyping) {
      _socketManager.sendEvent('typing.start', {
        'conversationId': conversationId,
        'userId': currentUser.id,
        'userName': currentUser.name,
      });
    } else {
      _socketManager.sendEvent('typing.stop', {
        'conversationId': conversationId,
        'userId': currentUser.id,
      });
    }
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.patch(
        "$baseUrl/api/message/conversation/$conversationId/read",
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Conversation marked as read");

        // Send socket event
        _socketManager.sendEvent('conversation.read', {
          'conversationId': conversationId,
        });
      } else {
        print("Failed to mark conversation as read");
      }
    } catch (e) {
      print("Error marking conversation as read: $e");
    }
  }

  // Mark conversation as opened
  Future<void> markConversationAsOpened(String conversationId) async {
    try {
      final token = ref.read(authTokenProvider);
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.post(
        '$baseUrl/api/conversation/$conversationId/opened',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Conversation marked as opened successfully.");

        // Send socket event
        _socketManager.sendEvent('conversation.opened', {
          'conversationId': conversationId,
        });
      }
    } catch (e) {
      print("Error marking conversation as opened: $e");
    }
  }

  // Get messages for a specific conversation
  List<ChatMessage> getMessagesForConversation(String conversationId) {
    return state[conversationId] ?? [];
  }

  // Clear messages for a conversation
  void clearMessages(String conversationId) {
    final updatedState = Map<String, List<ChatMessage>>.from(state);
    updatedState.remove(conversationId);
    state = updatedState;
  }

  // Update a specific message (useful for edits, reactions, etc.)
  void updateMessage(String conversationId, ChatMessage updatedMessage) {
    final currentMessages = state[conversationId] ?? [];
    final updatedMessages = currentMessages.map((message) {
      if (message.id == updatedMessage.id) {
        return updatedMessage;
      }
      return message;
    }).toList();

    state = {...state, conversationId: updatedMessages};
  }

  // Delete a message
  Future<void> deleteMessage(String conversationId, String messageId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.delete(
        "$baseUrl/api/message/$messageId",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Remove from local state
        final currentMessages = state[conversationId] ?? [];
        final updatedMessages = currentMessages
            .where((msg) => msg.id != messageId)
            .toList();
        state = {...state, conversationId: updatedMessages};

        // Send socket event
        _socketManager.sendEvent('message.deleted', {
          'conversationId': conversationId,
          'messageId': messageId,
        });

        print("Message deleted successfully");
      }
    } catch (e) {
      print("Error deleting message: $e");
    }
  }

  // Get unread message count for a conversation
  int getUnreadCount(String conversationId) {
    final messages = state[conversationId] ?? [];
    final currentUser = ref.read(currentUserProvider);

    return messages
        .where(
          (msg) =>
              msg.senderId != currentUser.id &&
              msg.status != MessageStatus.read,
        )
        .length;
  }

  // Load more messages (for pagination)
  Future<void> loadMoreMessages(String conversationId) async {
    final currentMessages = state[conversationId] ?? [];
    await loadMessages(
      conversationId,
      limit: 50,
      offset: currentMessages.length,
    );
  }

  @override
  void dispose() {
    // Clean up message listeners when provider is disposed
    _socketManager.removeMessageListener(
      _convertMessageToChatMessage as Function(ChatMessage p1),
    );
    // super.dispose();
  }
}

// Loading state provider for each conversation
@riverpod
class ChatLoadingStates extends _$ChatLoadingStates {
  @override
  Map<String, bool> build() {
    return {};
  }

  void setLoading(String conversationId, bool isLoading) {
    state = {...state, conversationId: isLoading};
  }

  bool isLoading(String conversationId) {
    return state[conversationId] ?? false;
  }

  void clearLoadingState(String conversationId) {
    final updatedState = Map<String, bool>.from(state);
    updatedState.remove(conversationId);
    state = updatedState;
  }
}

@riverpod
class TypingUsers extends _$TypingUsers {
  Timer? _typingTimer;

  @override
  Map<String, List<ChatUser>> build() {
    return {};
  }

  void addTypingUser(String conversationId, String userId, String userName) {
    final currentTyping = state[conversationId] ?? [];
    final user = ChatUser(id: userId, name: userName, isOnline: true);

    if (!currentTyping.any((u) => u.id == userId)) {
      state = {
        ...state,
        conversationId: [...currentTyping, user],
      };

      // Auto-remove typing indicator after 10 seconds
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 10), () {
        removeTypingUser(conversationId, userId);
      });
    }
  }

  void removeTypingUser(String conversationId, String userId) {
    final currentTyping = state[conversationId] ?? [];
    state = {
      ...state,
      conversationId: currentTyping.where((u) => u.id != userId).toList(),
    };
  }

  void clearTypingUsers(String conversationId) {
    final updatedState = Map<String, List<ChatUser>>.from(state);
    updatedState.remove(conversationId);
    state = updatedState;
  }

  // @override
  // void dispose() {
  //   _typingTimer?.cancel();
  //   super.dispose();
  // }
}

// Enhanced current user provider - replace with your actual implementation
final currentUserProvider = Provider<ChatUser>((ref) {
  // This should come from your authentication state
  return const ChatUser(
    id: 'current-user-123',
    name: 'You',
    isOnline: true,
    avatar: 'https://example.com/avatar.png',
  );
});

// Connection status provider
final connectionStatusProvider = Provider<SocketConnectionState>((ref) {
  return SocketIOManager.instance.state;
});

// Convenience provider to get messages with automatic loading
@riverpod
Future<List<ChatMessage>> conversationMessages(
  ConversationMessagesRef ref,
  String conversationId,
) async {
  final chatMessages = ref.watch(chatMessagesProvider.notifier);
  final existingMessages =
      ref.watch(chatMessagesProvider)[conversationId] ?? [];
  final isLoading =
      ref.watch(chatLoadingStatesProvider)[conversationId] ?? false;

  // If no messages exist and not currently loading, load them from API
  if (existingMessages.isEmpty && !isLoading) {
    await chatMessages.loadMessages(conversationId);
  }

  return existingMessages;
}

// Provider for unread messages count
@riverpod
int unreadMessagesCount(UnreadMessagesCountRef ref, String conversationId) {
  final chatMessages = ref.watch(chatMessagesProvider.notifier);
  return chatMessages.getUnreadCount(conversationId);
}

// Provider for typing users in a conversation
@riverpod
List<ChatUser> conversationTypingUsers(
  ConversationTypingUsersRef ref,
  String conversationId,
) {
  final typingUsers = ref.watch(typingUsersProvider);
  return typingUsers[conversationId] ?? [];
}
