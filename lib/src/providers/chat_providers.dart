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
final currentUserID = Provider<String>((ref) {
  final socketManager = SocketIOManager.instance;
  // Assume you have a way to get base URL from config
  return socketManager.configS.currentUserID;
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
  return socketManager.configS.token;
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
    // _socketManager.onEvent('chat.conversation.message.new', (data) {
    //   if (data != null) {
    //     try {
    //       final message = ChatMessage.fromJson(data);
    //       final conversationId = data['conversationId'] ?? 'default';
    //       print("chat.conversation.message.new received");
    //       _addMessage(conversationId, message);
    //     } catch (e) {
    //       print("Error parsing chat message: $e");
    //     }
    //   }
    // });

    // // Listen for message status updates
    // _socketManager.onEvent('messageStatus', (data) {
    //   if (data != null) {
    //     final messageId = data['messageId'];
    //     final status = MessageStatus.values.firstWhere(
    //       (s) => s.name == data['status'],
    //       orElse: () => MessageStatus.sent,
    //     );
    //     _updateMessageStatus(messageId, status);
    //   }
    // });

    // // Listen for typing indicators
    // _socketManager.onEvent('userTyping', (data) {
    //   if (data != null) {
    //     ref
    //         .read(typingUsersProvider.notifier)
    //         .addTypingUser(
    //           data['conversationId'],
    //           data['userId'],
    //           data['userName'],
    //         );
    //   }
    // });

    // _socketManager.onEvent('userStoppedTyping', (data) {
    //   if (data != null) {
    //     ref
    //         .read(typingUsersProvider.notifier)
    //         .removeTypingUser(data['conversationId'], data['userId']);
    //   }
    // });

    // // Listen for message delivered/read receipts
    // _socketManager.onEvent('messageDelivered', (data) {
    //   if (data != null) {
    //     final messageId = data['messageId'];
    //     _updateMessageStatus(messageId, MessageStatus.delivered);
    //   }
    // });

    // _socketManager.onEvent('messageRead', (data) {
    //   if (data != null) {
    //     final messageId = data['messageId'];
    //     _updateMessageStatus(messageId, MessageStatus.read);
    //   }
    // });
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
    updatedMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp.toLocal()));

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
      print("inside  loading messages");

      // Set loading state
      ref
          .read(chatLoadingStatesProvider.notifier)
          .setLoading(conversationId, true);

      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print(
          "$token No authentication $baseUrl available for loading messages",
        );
        return;
      }

      final response = await dio.get(
        "$baseUrl/api/message/conversation/$conversationId",
        // queryParameters: {"limit": limit, "offset": offset},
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
    //final currentUser = ref.read(currentUserProvider);
    final currentuserId = ref.read(currentUserID);
    final message = ChatMessage(
      id: messageId,
      content: content,
      senderId: currentuserId,
      senderName: "oussamaMethnani",
      senderAvatar:
          "https://static.vecteezy.com/system/resources/thumbnails/000/439/863/small/Basic_Ui__28186_29.jpg",
      timestamp: DateTime.now(),
      status: MessageStatus.sending,
      conversationId: conversationId,
      replyToId: replyToId,
      // messageType: type,
      metadata: metadata,
    );

    // Add to local state immediately for optimistic UI
    //if (currentuserId != message.senderId) {
      _addMessage(conversationId, message);
    // }
    // _addMessage(conversationId, message);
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
    avatar:
        "https://static.vecteezy.com/system/resources/thumbnails/000/439/863/small/Basic_Ui__28186_29.jpg",
    // avatar: 'data:image/png;base64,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',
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
