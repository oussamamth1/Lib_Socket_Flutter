// lib/src/providers/conversations_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:socket_io_riverpod/socket_io_riverpod.dart';

import '../models/conversation_models.dart';

// Manual StateNotifier implementation instead of code generation
class ConversationsNotifier extends StateNotifier<List<Conversation>> {
  ConversationsNotifier(this.ref) : super([]) {
    _socketManager = SocketIOManager.instance;
    _setupConversationListeners();
  }

  final Ref ref;
  late SocketIOManager _socketManager;
  static const int _defaultLimit = 20;
  int _currentOffset = 0;
  bool _hasMore = true;

  void _setupConversationListeners() {
    // Listen for new conversations
    _socketManager.onEvent('conversation.new', (data) {
      if (data != null) {
        try {
          final conversation = Conversation.fromJson(data);
          _addOrUpdateConversation(conversation);
        } catch (e) {
          print("Error parsing new conversation: $e");
        }
      }
    });

    // Listen for conversation updates
    _socketManager.onEvent('conversation.updated', (data) {
      if (data != null) {
        try {
          final conversation = Conversation.fromJson(data);
          _addOrUpdateConversation(conversation);
        } catch (e) {
          print("Error parsing conversation update: $e");
        }
      }
    });

    // Listen for conversation deletions
    _socketManager.onEvent('conversation.deleted', (data) {
      if (data != null && data['conversationId'] != null) {
        _removeConversation(data['conversationId']);
      }
    });

    // Listen for new messages to update conversation last message
    _socketManager.onEvent('chat.conversation.message.new', (data) {
      if (data != null) {
        try {
          // Create LatestMessage from the message data
          final latestMessage = LatestMessage(
            id: data['id'],
            content: data['content'],
            createdAt: data['createdAt'] != null
                ? DateTime.tryParse(data['createdAt']) ?? DateTime.now()
                : DateTime.now(),
            creatorUserId: data['creatorUserId'] ?? data['senderId'],
            conversationId: data['conversationId'],
          );

          final conversationId = data['conversationId'] ?? 'default';
          _updateLastMessage(conversationId, latestMessage);
        } catch (e) {
          print("Error updating last message: $e");
        }
      }
    });

    // Listen for typing indicators to show activity
    _socketManager.onEvent('userTyping', (data) {
      if (data != null) {
        final conversationId = data['conversationId'];
        _markConversationActive(conversationId);
      }
    });
  }

  void _addOrUpdateConversation(Conversation conversation) {
    final currentConversations = List<Conversation>.from(state);
    final existingIndex = currentConversations.indexWhere(
      (c) => c.id == conversation.id,
    );

    if (existingIndex != -1) {
      // Update existing conversation
      currentConversations[existingIndex] = conversation;
    } else {
      // Add new conversation
      currentConversations.add(conversation);
    }

    // Sort by last message time - use lastMessageCreatedAt if available, otherwise lastMessageAt
    currentConversations.sort((a, b) {
      final aTime = a.lastMessageCreatedAt ?? a.lastMessageAt;
      final bTime = b.lastMessageCreatedAt ?? b.lastMessageAt;
      return bTime.compareTo(aTime);
    });

    state = currentConversations;
    print("Added/Updated conversation: ${conversation.id}");
  }

  void _removeConversation(String conversationId) {
    state = state.where((c) => c.id != conversationId).toList();
    print("Removed conversation: $conversationId");
  }

  void _updateLastMessage(String conversationId, LatestMessage latestMessage) {
    final currentConversations = List<Conversation>.from(state);
    final conversationIndex = currentConversations.indexWhere(
      (c) => c.id == conversationId,
    );

    if (conversationIndex != -1) {
      final conversation = currentConversations[conversationIndex];
      final updatedConversation = conversation.copyWith(
        latestMessage: ChatMessage(
          senderName: latestMessage.creatorUserId ?? "senderName",
          id: latestMessage.id ?? '',
          content: latestMessage.content ?? '',
          timestamp: latestMessage.createdAt ?? DateTime.now(),
          senderId: latestMessage.creatorUserId ?? '',
          conversationId: latestMessage.conversationId ?? '',
        ),
        lastMessage: latestMessage.content,
        lastMessageAt: latestMessage.createdAt ?? DateTime.now(),
      );
      currentConversations[conversationIndex] = updatedConversation;

      // Resort by last message time
      currentConversations.sort((a, b) {
        final aTime = a.lastMessageCreatedAt ?? a.lastMessageAt;
        final bTime = b.lastMessageCreatedAt ?? b.lastMessageAt;
        return bTime.compareTo(aTime);
      });

      state = currentConversations;
      print("Updated last message for conversation: $conversationId");
    }
  }

  void _markConversationActive(String conversationId) {
    // Optional: Update last activity timestamp or show typing indicators
    // This could be used to show which conversations have recent activity
  }

  // Load conversations from API
  Future<void> loadConversations({int? limit}) async {
    final loadLimit = limit ?? _defaultLimit;

    try {
      ref.read(conversationsLoadingProvider.notifier).state = true;

      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available for loading conversations");
        return;
      }

      final response = await dio.get(
        "$baseUrl/api/conversation/me",
        queryParameters: {"limit": loadLimit},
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
          final conversations = results
              .map((item) {
                try {
                  return Conversation.fromJson(item);
                } catch (e) {
                  print("Error parsing conversation: $e");
                  return null;
                }
              })
              .whereType<Conversation>()
              .toList();

          // Sort by last message time - use lastMessageCreatedAt if available
          conversations.sort((a, b) {
            final aTime = a.lastMessageCreatedAt ?? a.lastMessageAt;
            final bTime = b.lastMessageCreatedAt ?? b.lastMessageAt;
            return bTime.compareTo(aTime);
          });

          state = conversations;
          _currentOffset = conversations.length;
          _hasMore = conversations.length >= loadLimit;

          print("Loaded ${conversations.length} conversations");

          // Update hasMore provider
          ref.read(conversationsHasMoreProvider.notifier).state = _hasMore;
        }
      } else {
        print("Failed to load conversations: ${response.statusCode}");
      }
    } catch (e) {
      print("Error loading conversations: $e");
      // You might want to show an error to the user here
    } finally {
      ref.read(conversationsLoadingProvider.notifier).state = false;
    }
  }

  // Load more conversations (pagination)
  Future<void> loadMoreConversations({int? limit}) async {
    if (!_hasMore) return;

    final loadLimit = limit ?? _defaultLimit;

    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.get(
        "$baseUrl/api/conversation/me",
        queryParameters: {"limit": loadLimit, "offset": _currentOffset},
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
          final newConversations = results
              .map((item) {
                try {
                  return Conversation.fromJson(item);
                } catch (e) {
                  print("Error parsing conversation: $e");
                  return null;
                }
              })
              .whereType<Conversation>()
              .toList();

          if (newConversations.isNotEmpty) {
            final allConversations = [...state, ...newConversations];

            // Remove duplicates and sort
            final uniqueConversations = <String, Conversation>{};
            for (final conv in allConversations) {
              uniqueConversations[conv.id] = conv;
            }

            final sortedConversations = uniqueConversations.values.toList();
            sortedConversations.sort((a, b) {
              final aTime = a.lastMessageCreatedAt ?? a.lastMessageAt;
              final bTime = b.lastMessageCreatedAt ?? b.lastMessageAt;
              return bTime.compareTo(aTime);
            });

            state = sortedConversations;
            _currentOffset += newConversations.length;
            _hasMore = newConversations.length >= loadLimit;

            print("Loaded ${newConversations.length} more conversations");
          } else {
            _hasMore = false;
          }

          // Update hasMore provider
          ref.read(conversationsHasMoreProvider.notifier).state = _hasMore;
        }
      } else {
        print("Failed to load more conversations: ${response.statusCode}");
      }
    } catch (e) {
      print("Error loading more conversations: $e");
    }
  }

  // Refresh conversations (pull to refresh)
  Future<void> refreshConversations() async {
    _currentOffset = 0;
    _hasMore = true;
    ref.read(conversationsHasMoreProvider.notifier).state = true;
    await loadConversations();
  }

  // Create new conversation
  Future<void> createConversation({
    required String name,
    required String clientUserId,
    required String guideUserId,
    bool isGroup = false,
  }) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final conversationData = {
        'name': name,
        'clientUserId': clientUserId,
        'guideUserId': guideUserId,
        'isGroup': isGroup,
      };

      final response = await dio.post(
        "$baseUrl/api/conversation",
        data: conversationData,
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

        // Send socket event
        _socketManager.sendEvent('conversation.created', {
          'conversationId': conversation.id,
        });

        print("Created conversation: ${conversation.id}");
      } else {
        print("Failed to create conversation: ${response.statusCode}");
      }
    } catch (e) {
      print("Error creating conversation: $e");
    }
  }

  // Delete conversation
  Future<void> deleteConversation(String conversationId) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.delete(
        "$baseUrl/api/conversation/$conversationId",
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        _removeConversation(conversationId);

        // Send socket event
        _socketManager.sendEvent('conversation.deleted', {
          'conversationId': conversationId,
        });

        print("Deleted conversation: $conversationId");
      } else {
        print("Failed to delete conversation: ${response.statusCode}");
      }
    } catch (e) {
      print("Error deleting conversation: $e");
    }
  }

  // Get conversation by ID
  Conversation? getConversationById(String conversationId) {
    try {
      return state.firstWhere((c) => c.id == conversationId);
    } catch (e) {
      return null;
    }
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(
    String conversationId,
    String userId,
  ) async {
    try {
      final dio = ref.read(dioProvider);
      final baseUrl = ref.read(baseUrlProvider);
      final token = ref.read(authTokenProvider);

      if (token == null) {
        print("No authentication token available");
        return;
      }

      final response = await dio.post(
        "$baseUrl/api/conversation/$conversationId/read",
        data: {'userId': userId},
        options: Options(
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        ),
      );

      if (response.statusCode == 200) {
        // Send socket event
        _socketManager.sendEvent('conversation.read', {
          'conversationId': conversationId,
          'userId': userId,
        });

        print("Marked conversation as read: $conversationId");
      } else {
        print("Failed to mark conversation as read: ${response.statusCode}");
      }
    } catch (e) {
      print("Error marking conversation as read: $e");
    }
  }
}

// Provider definitions using manual approach
final conversationsProvider =
    StateNotifierProvider<ConversationsNotifier, List<Conversation>>((ref) {
      return ConversationsNotifier(ref);
    });

final conversationsLoadingProvider = StateProvider<bool>((ref) => false);

final conversationsHasMoreProvider = StateProvider<bool>((ref) => true);

// Provider to get unread messages count for a conversation
final unreadMessagesCountProviderConversation = Provider.family<int, String>((
  ref,
  conversationId,
) {
  final conversation = ref
      .watch(conversationsProvider)
      .firstWhere(
        (c) => c.id == conversationId,
        orElse: () => Conversation(id: '', lastMessageAt: DateTime.now()),
      );

  if (conversation.id.isEmpty) return 0;

  // This would need to be implemented based on your read status logic
  // For now, returning 0 as a placeholder
  final currentUser = ref.watch(currentUserProvider);

  // Check if current user is client or guide and compare last read message ID
  if (currentUser.id == conversation.clientUserId) {
    // Current user is client, check against clientLastReadMessageId
    if (conversation.clientLastReadMessageId == null ||
        conversation.clientLastReadMessageId != conversation.latestMessageId) {
      return conversation.latestMessage != null ? 1 : 0;
    }
  } else if (currentUser.id == conversation.guideUserId) {
    // Current user is guide, check against guideLastReadMessageId
    if (conversation.guideLastReadMessageId == null ||
        conversation.guideLastReadMessageId != conversation.latestMessageId) {
      return conversation.latestMessage != null ? 1 : 0;
    }
  }

  return 0;
});
