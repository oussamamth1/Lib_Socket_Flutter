import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:socket_io_riverpod/socket_io_riverpod.dart';

import '../models/conversation_models.dart';
import 'chat_providers.dart';

part 'conversation_provider.g.dart';

/// Conversations state model
class ConversationsState {
  final List<Conversation> conversations;
  final bool isLoading;
  final bool hasMore;

  const ConversationsState({
    this.conversations = const [],
    this.isLoading = false,
    this.hasMore = true,
  });

  ConversationsState copyWith({
    List<Conversation>? conversations,
    bool? isLoading,
    bool? hasMore,
  }) {
    return ConversationsState(
      conversations: conversations ?? this.conversations,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

/// Conversations state notifier
@riverpod
class ConversationsNotifier extends _$ConversationsNotifier {
  @override
  ConversationsState build() {
    _socketManager = SocketIOManager.instance;
    _setupConversationListeners();
    return const ConversationsState();
  }

  late SocketIOManager _socketManager;

  static const int _defaultLimit = 20;
  int _currentOffset = 0;

  /// Socket listeners
  void _setupConversationListeners() {
    _socketManager.addConversListener((Conversation conversation) {
      final chatMessage = _convertMessageToConversation(conversation);
      if (chatMessage != null) {
        _addOrUpdateConversation(chatMessage);
      }
    });

    // _socketManager.onEvent('conversation.new', (data) {
    //   if (data != null) {
    //     try {
    //       final conversation = Conversation.fromJson(data);
    //       _addOrUpdateConversation(conversation);
    //       print("New conversation received: ${conversation.id}");
    //     } catch (e) {
    //       print("Error parsing new conversation: $e");
    //     }
    //   }
    // });

    // _socketManager.onEvent('chat.conversation.update', (data) {
    //   if (data != null) {
    //     try {
    //       final conversation = Conversation.fromJson(data);
    //       _addOrUpdateConversation(conversation);
    //       print("Conversation updated: ${conversation.id}");
    //     } catch (e) {
    //       print("Error parsing updated conversation: $e");
    //     }
    //   }
    // });

    // _socketManager.onEvent('conversation.deleted', (data) {
    //   if (data != null && data['conversationId'] != null) {
    //     final id = data['conversationId'] as String;
    //     _removeConversation(id);
    //   }
    // });
  }

  /// Fetch conversations from API
  Future<void> loadConversations({bool refresh = false}) async {
    if (state.isLoading) return;

    final dio = ref.read(dioProvider);
    final baseUrl = ref.read(baseUrlProvider);
    final token = ref.read(authTokenProvider);

    if (token == null) {
      print("No authentication token available");
      return;
    }

    if (refresh) {
      _currentOffset = 0;
      state = const ConversationsState(); // reset
    }

    if (!state.hasMore) {
      print("No more conversations to load");
      try {
        state = state.copyWith(isLoading: true);

        final response = await dio.get(
          "$baseUrl/api/conversation/me",
          //    queryParameters: {"limit": _defaultLimit, "offset": _currentOffset},
          options: Options(
            headers: {"Authorization": "Bearer $token"},
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
          ),
        );

        if (response.statusCode == 200) {
          final List<dynamic> results = response.data['results'] ?? [];
          final conversations = results
              .map((item) => Conversation.fromJson(item))
              .toList();

          final hasMore = conversations.length >= _defaultLimit;

          state = state.copyWith(
            conversations: 
                 conversations,
               
            isLoading: false,
            hasMore: hasMore,
          );

          _currentOffset += conversations.length;
          print("Loaded ${conversations.length} conversations");
        } else {
          print("Failed to load conversations: ${response.statusCode}");
          state = state.copyWith(isLoading: false);
        }
      } catch (e) {
        print("Error fetching conversations: $e");
        state = state.copyWith(isLoading: false);
      }
      return;
    }

    try {
      state = state.copyWith(isLoading: true);

      final response = await dio.get(
        "$baseUrl/api/conversation/me",
        //    queryParameters: {"limit": _defaultLimit, "offset": _currentOffset},
        options: Options(
          headers: {"Authorization": "Bearer $token"},
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> results = response.data['results'] ?? [];
        final conversations = results
            .map((item) => Conversation.fromJson(item))
            .toList();

        final hasMore = conversations.length >= _defaultLimit;

        state = state.copyWith(
          conversations: refresh
              ? conversations
              : [...state.conversations, ...conversations],
          isLoading: false,
          hasMore: hasMore,
        );

        _currentOffset += conversations.length;
        print("Loaded ${conversations.length} conversations");
      } else {
        print("Failed to load conversations: ${response.statusCode}");
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      print("Error fetching conversations: $e");
      state = state.copyWith(isLoading: false);
    }
  }

  /// Create a new conversation
  Future<Conversation?> createConversation(Map<String, dynamic> data) async {
    final dio = ref.read(dioProvider);
    final baseUrl = ref.read(baseUrlProvider);
    final token = ref.read(authTokenProvider);

    if (token == null) {
      print("No authentication token available");
      return null;
    }

    try {
      final response = await dio.post(
        "$baseUrl/api/conversation",
        data: data,
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final conversation = Conversation.fromJson(response.data);
        _addOrUpdateConversation(conversation);

        _socketManager.sendEvent("conversation.create", data);

        return conversation;
      }
    } catch (e) {
      print("Error creating conversation: $e");
    }

    return null;
  }
  // void markConversationAsRead(String conversationId) async {
  //   String? token = await storage.read(key: "access_token");

  //   final response = await http.patch(
  //     Uri.parse("$baseUrls/api/message/conversation/$conversationId"),
  //     headers: {
  //       "Authorization": "Bearer $token",
  //       "Content-Type": "application/json",
  //     },
  //   );

  //   if (response.statusCode == 200 || response.statusCode == 201) {
  //     print("Conversation marked as read");
  //   } else {
  //     print("Failed to mark conversation as read");
  //   }
  // }
  /// Mark conversation as read
  Future<void> markAsRead(String conversationId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) return;

      final response = await dio.patch(
        "$baseUrl/api/conversation/$conversationId",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        final updated = state.conversations.map((c) {
          if (c.id == conversationId) {
            return c.copyWith( guideLastReadMessageId: c.id,
            //  latestMessage.: c.latestMessage
            );
          }
          return c;
        }).toList();

        state = state.copyWith(conversations: updated);

        _socketManager.sendEvent("conversation.read", {
          "conversationId": conversationId,
        });
      }
    } catch (e) {
      print("Error marking conversation as read: $e");
    }
  }

  /// Delete a conversation
  Future<void> deleteConversation(String conversationId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) return;

      final response = await dio.delete(
        "$baseUrl/api/conversation/$conversationId",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        _removeConversation(conversationId);

        _socketManager.sendEvent("conversation.deleted", {
          "conversationId": conversationId,
        });
      }
    } catch (e) {
      print("Error deleting conversation: $e");
    }
  }

  /// Internal helpers
  // void _addOrUpdateConversation(Conversation conversation) {
  //   final existingIndex = state.conversations.indexWhere(
  //     (c) => c.id == conversation.id,
  //   );

  //   List<Conversation> updated;
  //   if (existingIndex >= 0) {
  //     updated = [...state.conversations];
  //     updated[existingIndex] = conversation;
  //   } else {
  //     updated = [conversation, ...state.conversations];
  //   }

  //   state = state.copyWith(conversations: updated);
  // }
  void _addOrUpdateConversation(Conversation newConversation) {
    final existingIndex = state.conversations.indexWhere(
      (c) => c.id == newConversation.id,
    );

    List<Conversation> updated;
    if (existingIndex >= 0) {
      final existing = state.conversations[existingIndex];

      // Merge: keep old client/guide data if socket update doesn’t have them
      final merged = existing.copyWith(
        latestMessage: newConversation.latestMessage ?? existing.latestMessage,
        lastMessageAt: newConversation.latestMessage!.timestamp,

        clientUser: newConversation.clientUser ?? existing.clientUser,
        guideUser: newConversation.guideUser ?? existing.guideUser,
      );

      updated = [...state.conversations];
      updated[existingIndex] = merged;
    } else {
      // New conversation → just insert
      updated = [newConversation, ...state.conversations];
    }

    state = state.copyWith(conversations: updated);
  }

  void _removeConversation(String id) {
    state = state.copyWith(
      conversations: state.conversations.where((c) => c.id != id).toList(),
    );
  }
}

/// Loading state provider for conversation list operations
@riverpod
class ConversationLoadingStates extends _$ConversationLoadingStates {
  @override
  Map<String, bool> build() {
    return {};
  }

  /// Set loading state for a specific conversation operation
  void setLoading(String conversationId, bool isLoading) {
    state = {...state, conversationId: isLoading};
  }

  /// Check if a conversation is currently loading
  bool isLoading(String conversationId) {
    return state[conversationId] ?? false;
  }

  /// Clear loading state for one conversation
  void clearLoadingState(String conversationId) {
    final updatedState = Map<String, bool>.from(state);
    updatedState.remove(conversationId);
    state = updatedState;
  }

  /// Reset all conversation loading states
  void clearAll() {
    state = {};
  }
}

/// Selectors
final conversationsListProvider = Provider<List<Conversation>>((ref) {
  return ref.watch(conversationsNotifierProvider).conversations;
});

final conversationsLoadingProvider = Provider<bool>((ref) {
  return ref.watch(conversationsNotifierProvider).isLoading;
});

final conversationsHasMoreProvider = Provider<bool>((ref) {
  return ref.watch(conversationsNotifierProvider).hasMore;
});

/// Convenience provider for a specific conversation
final conversationByIdProvider = Provider.family<Conversation?, String>((
  ref,
  id,
) {
  final conversations = ref.watch(conversationsListProvider);
  try {
    return conversations.firstWhere((c) => c.id == id);
  } catch (e) {
    return null; // Return null if conversation not found
  }
});

/// Helper method to convert Message to Conversation
Conversation? _convertMessageToConversation(Conversation message) {
  try {
    return Conversation(
      latestMessage: message.latestMessage,
      id: message.latestMessage?.conversationId ?? "",
      lastMessageAt: message.latestMessage!.timestamp ?? DateTime.now(),
      guideLastReadMessageId: message.guideLastReadMessageId,
      lastMessageCreatedAt: message.lastMessageCreatedAt ?? DateTime.now(),
      clientUser: message.clientUser,
      guideUser: message.guideUser,
      guideUserId: message.guideUserId,
      clientUserId: message.clientUserId,
      clientLastReadMessageId: message.clientLastReadMessageId,
      // Add other required fields based on your Conversation model
    );
  } catch (e) {
    print("Error converting Message to Conversation: $e");
    return null;
  }
}
