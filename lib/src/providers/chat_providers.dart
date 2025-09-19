// lib/src/providers/chat_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:dio/dio.dart';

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
  final socketManager = ref.watch(socketManagerProvider);
  return socketManager.configS.url; // Extract base URL from socket config
});

// Get auth token from socket headers or storage
final authTokenProvider = Provider<String?>((ref) {
  final socketManager = ref.watch(socketManagerProvider);
  final token = socketManager.configS.token;
  // First try to get token from socket config headers

  // Fallback to storage
  return token;
});

@riverpod
class ChatMessages extends _$ChatMessages {
  @override
  Map<String, List<ChatMessage>> build() {
    _setupMessageListeners();
    return {};
  }

  void _setupMessageListeners() {
    final socketManager = ref.read(socketManagerProvider);

    // Listen for new messages
    socketManager.onEvent('chat.conversation.message.new', (data) {
      if (data != null) {
        final message = ChatMessage.fromJson(data);
        final conversationId = data['conversationId'] ?? 'default';
        print("chat.conversation.message.new");
        _addMessage(conversationId, message);
      }
    });

    // Listen for message status updates
    socketManager.onEvent('messageStatus', (data) {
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
    socketManager.onEvent('userTyping', (data) {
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

    socketManager.onEvent('userStoppedTyping', (data) {
      if (data != null) {
        ref
            .read(typingUsersProvider.notifier)
            .removeTypingUser(data['conversationId'], data['userId']);
      }
    });
  }

  void _addMessage(String conversationId, ChatMessage message) {
    final currentMessages = state[conversationId] ?? [];

    // Check if message already exists to avoid duplicates
    final messageExists = currentMessages.any((msg) => msg.id == message.id);
    if (messageExists) return;

    state = {
      ...state,
      conversationId: [...currentMessages, message],
    };
  }

  void _updateMessageStatus(String messageId, MessageStatus status) {
    final updatedState = <String, List<ChatMessage>>{};

    for (final entry in state.entries) {
      final updatedMessages = entry.value.map((message) {
        if (message.id == messageId) {
          return message.copyWith(status: status);
        }
        return message;
      }).toList();
      updatedState[entry.key] = updatedMessages;
    }

    state = updatedState;
  }

  // Load messages from API
  Future<void> loadMessages(String conversationId, {int limit = 50}) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      final response = await dio.get(
        "$baseUrl/api/message/conversation/$conversationId",
        queryParameters: {"limit": limit},
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data;

        if (data.containsKey('results') && data['results'] != null) {
          final List<dynamic> results = data['results'];
          final messages = results
              .map((item) => ChatMessage.fromJson(item))
              .toList()
              .reversed // Reverse to show latest messages at bottom
              .toList();

          // Replace existing messages for this conversation
          state = {...state, conversationId: messages};
          print("loaded message from conversation $conversationId $messages");
        }
      } else {
        print("Failed to load messages for conversation $conversationId");
      }
    } catch (e) {
      print("Error fetching messages: $e");
    }
  }

  // Send message via API
  Future<void> sendMessage(
    String conversationId,
    String content, {
    String? replyToId,
  }) async {
    if (content.trim().isEmpty) return;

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
      replyToId: replyToId,
    );

    // Add to local state immediately for optimistic UI
    _addMessage(conversationId, message);

    try {
      final socketManager = ref.read(socketManagerProvider);

      // Prepare message data

      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final tokenAsync = ref.read(authTokenProvider);
      final messageData = {
        'conversationId': conversationId,
        'content': content,
        'senderId': currentUser.id,
      };
      final token = tokenAsync;
      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.post(
        "$baseUrl/api/message",
        data: messageData,
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("message send  $messageData ");

        // Send via socket
        socketManager.sendEvent('message', messageData);

        // Update status to sent
        _updateMessageStatus(messageId, MessageStatus.sent);
      }
    } catch (e) {
      print('Error sending message: $e');
      // Update status to failed
      _updateMessageStatus(messageId, MessageStatus.failed);
    }
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final tokenAsync = ref.read(authTokenProvider);

      final token = tokenAsync;
      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.patch(
        "$baseUrl/api/message/conversation/$conversationId",
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Conversation marked as read");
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
}

@riverpod
class TypingUsers extends _$TypingUsers {
  @override
  Map<String, List<ChatUser>> build() {
    return {};
  }

  void addTypingUser(String conversationId, String userId, String userName) {
    final currentTyping = state[conversationId] ?? [];
    final user = ChatUser(id: userId, name: userName);

    if (!currentTyping.any((u) => u.id == userId)) {
      state = {
        ...state,
        conversationId: [...currentTyping, user],
      };
    }
  }

  void removeTypingUser(String conversationId, String userId) {
    final currentTyping = state[conversationId] ?? [];
    state = {
      ...state,
      conversationId: currentTyping.where((u) => u.id != userId).toList(),
    };
  }
}

// Mock current user provider - replace with your actual user provider
final currentUserProvider = Provider<ChatUser>((ref) {
  return const ChatUser(id: 'current-user-123', name: 'You', isOnline: true);
});

// // Convenience provider to get messages with loading state
// @riverpod
// Future<List<ChatMessage>> conversationMessages(
//   ConversationMessagesRef ref,
//   String conversationId,
// ) async {
//   final chatMessages = ref.watch(chatMessagesProvider);
//   final existingMessages = chatMessages.getMessagesForConversation(
//     conversationId,
//   );

//   // If no messages exist, load them from API
//   if (existingMessages.isEmpty) {
//     await chatMessages.loadMessages(conversationId);
//   }

//   return chatMessages.getMessagesForConversation(conversationId);
// }
