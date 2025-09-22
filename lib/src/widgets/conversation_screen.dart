// lib/src/widgets/conversations_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_riverpod/socket_io_riverpod.dart';
import 'package:socket_io_riverpod/src/models/conversation_models.dart';
import '../models/chat_models.dart';

import 'chat_screen.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  final String? initialConversationId;
  final String? cureentuserId;

  const ConversationsScreen({super.key, this.initialConversationId,this.cureentuserId});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // Load conversations when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isLoading = ref.read(conversationsLoadingProvider);
      if (!isLoading) {
        ref.read(conversationsProvider.notifier).loadConversations();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Load more conversations when scrolling near bottom
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final hasMore = ref.read(conversationsHasMoreProvider);
      final isLoading = ref.read(conversationsLoadingProvider);

      if (hasMore && !isLoading) {
        ref.read(conversationsProvider.notifier).loadMoreConversations();
      }
    }
  }

  void _navigateToInitialConversation(List<Conversation> conversations) {
    if (widget.initialConversationId != null &&
        widget.initialConversationId!.isNotEmpty &&
        !_hasNavigated) {
      final conversation = conversations.firstWhere(
        (c) => c.id == widget.initialConversationId,
        orElse: () => Conversation(
          id: "",
          name: "",
          lastMessageAt: DateTime.now(),
         // participants: [],
        ),
      );

      if (conversation.id.isNotEmpty) {
        _hasNavigated = true;
        Future.delayed(const Duration(milliseconds: 300), () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                conversationId: conversation.id,
                conversationName: conversation.id,
                currentUserID: widget.cureentuserId??"",
//ref.read(currentUserProvider).id,
              ),
            ),
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectionState = ref.watch(socketConnectionProvider);
    final conversations = ref.watch(conversationsProvider);
    final isLoading = ref.watch(conversationsLoadingProvider);
    final hasMore = ref.watch(conversationsHasMoreProvider);
    final currentUser = ref.watch(currentUserProvider);

    // Handle initial navigation
    if (conversations.isNotEmpty) {
      _navigateToInitialConversation(conversations);
    }

    return Scaffold(
      appBar: _buildAppBar(context, connectionState),
      body: Column(
        children: [
          // Connection status banner
          if (connectionState.isReconnecting)
            _buildConnectionBanner(connectionState),

          // Conversations list
          Expanded(
            child: _buildConversationsList(
              conversations,
              isLoading,
              hasMore,
              currentUser,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewConversationDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    SocketConnectionState connectionState,
  ) {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Conversations'),
          Text(
            connectionState.isConnected ? 'Online' : 'Offline',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: connectionState.isConnected
                  ? Colors.green
                  : connectionState.isReconnecting
                  ? Colors.orange
                  : Colors.red,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(connectionState.isConnected ? Icons.wifi : Icons.wifi_off),
          onPressed: () => _showConnectionInfo(context, connectionState),
        ),
        PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'refresh',
              child: ListTile(
                leading: Icon(Icons.refresh),
                title: Text('Refresh'),
              ),
            ),
            const PopupMenuItem(
              value: 'settings',
              child: ListTile(
                leading: Icon(Icons.settings),
                title: Text('Settings'),
              ),
            ),
          ],
          onSelected: (value) {
            switch (value) {
              case 'refresh':
                ref.read(conversationsProvider.notifier).refreshConversations();
                break;
              case 'settings':
                // Handle settings
                break;
            }
          },
        ),
      ],
    );
  }

  Widget _buildConnectionBanner(SocketConnectionState state) {
    return Container(
      width: double.infinity,
      color: Colors.orange,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            state.isConnected
                ? 'Connected'
                : state.isReconnecting
                ? 'Reconnecting...'
                : 'Disconnected',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationsList(
    List<Conversation> conversations,
    bool isLoading,
    bool hasMore,
    ChatUser currentUser,
  ) {
    if (isLoading && conversations.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (conversations.isEmpty && !isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No conversations yet',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a new conversation to get started',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(conversationsProvider.notifier).refreshConversations();
      },
      child: ListView.builder(
        controller: _scrollController,
        itemCount: conversations.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == conversations.length) {
            // Loading indicator for load more
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final conversation = conversations[index];
          return _buildConversationTile(conversation, currentUser);
        },
      ),
    );
  }

  Widget _buildConversationTile(
    Conversation conversation,
    ChatUser currentUser,
  ) {
    final unreadCount = ref.watch(unreadMessagesCountProvider(conversation.id));

    return Dismissible(
      key: Key(conversation.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmation(conversation);
      },
      child: ListTile(
      //  leading: _buildConversationAvatar(conversation),
        title: Text(
          conversation.id,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (conversation.lastMessage != null) ...[
              Text(
                _formatLastMessage(conversation.latestMessage!, currentUser.id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: unreadCount > 0 ? Colors.black87 : Colors.grey[600],
                  fontWeight: unreadCount > 0
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              _formatLastMessageTime(conversation.lastMessageAt),
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
        trailing: unreadCount > 0
            ? Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                child: Text(
                  unreadCount > 99 ? '99+' : unreadCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            : null,
        onTap: () => _navigateToChat(conversation),
        onLongPress: () => _showConversationOptions(conversation),
      ),
    );
  }

  // Widget _buildConversationAvatar(Conversation conversation) {
  //   if (conversation.isGroup) {
  //     return Stack(
  //       children: [
  //         CircleAvatar(
  //           radius: 24,
  //           backgroundColor: Colors.grey[300],
  //           child: Icon(Icons.group, color: Colors.grey[600]),
  //         ),
  //         // if (conversation.participants.length > 1)
  //         //   Positioned(
  //         //     bottom: 0,
  //         //     right: 0,
  //         //     child: Container(
  //         //       width: 16,
  //         //       height: 16,
  //         //       decoration: BoxDecoration(
  //         //         color: Theme.of(context).primaryColor,
  //         //         borderRadius: BorderRadius.circular(8),
  //         //         border: Border.all(color: Colors.white, width: 2),
  //         //       ),
  //         //       child: Text(
  //         //         conversation.participants.length.toString(),
  //         //         style: const TextStyle(
  //         //           color: Colors.white,
  //         //           fontSize: 10,
  //         //           fontWeight: FontWeight.bold,
  //         //         ),
  //         //         textAlign: TextAlign.center,
  //         //       ),
  //         //     ),
  //         //   ),
      
  // ],
  //     );
  //   }

  //   // For direct messages, show the other participant's avatar
  //   final otherParticipant = conversation.participants.firstWhere(
  //     (p) => p.id != ref.read(currentUserProvider).id,
  //     orElse: () => conversation.participants.first,
  //   );

  //   return Stack(
  //     children: [
  //       CircleAvatar(
  //         radius: 24,
  //         backgroundImage: otherParticipant.avatar != null
  //             ? NetworkImage(otherParticipant.avatar!)
  //             : null,
  //         child: otherParticipant.avatar == null
  //             ? Text(otherParticipant.name[0].toUpperCase())
  //             : null,
  //       ),
  //       if (otherParticipant.isOnline)
  //         Positioned(
  //           bottom: 0,
  //           right: 0,
  //           child: Container(
  //             width: 14,
  //             height: 14,
  //             decoration: BoxDecoration(
  //               color: Colors.green,
  //               borderRadius: BorderRadius.circular(7),
  //               border: Border.all(color: Colors.white, width: 2),
  //             ),
  //           ),
  //         ),
  //     ],
  //   );
  // }

  String _formatLastMessage(ChatMessage lastMessage, String currentUserId) {
    final isMe = lastMessage.senderId == currentUserId;
    final prefix = isMe ? 'You: ' : '${lastMessage.senderName}: ';
    return '$prefix${lastMessage.content}';
  }

  String _formatLastMessageTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      if (difference.inDays == 1) return 'Yesterday';
      if (difference.inDays < 7) return '${difference.inDays} days ago';
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    } else if (difference.inHours > 0) {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _navigateToChat(Conversation conversation) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          conversationId: conversation.id,
          conversationName: conversation.id,
          currentUserID:  widget.cureentuserId??"",
        ),
      ),
    );
  }

  void _showConversationOptions(Conversation conversation) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('Conversation Info'),
              onTap: () {
                Navigator.pop(context);
                _showConversationInfo(conversation);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_off),
              title: const Text('Mute'),
              onTap: () {
                Navigator.pop(context);
                // Handle mute
              },
            ),
            ListTile(
              leading: const Icon(Icons.clear_all),
              title: const Text('Clear Chat'),
              onTap: () {
                Navigator.pop(context);
                _showClearChatConfirmation(conversation);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmation(conversation);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showDeleteConfirmation(Conversation conversation) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Conversation'),
            content: Text(
              'Are you sure you want to delete "${conversation.name}"?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context, true);
                  ref
                      .read(conversationsProvider.notifier)
                      .deleteConversation(conversation.id);
                },
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showClearChatConfirmation(Conversation conversation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: Text('Clear all messages in "${conversation.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Handle clear chat
              ref
                  .read(chatMessagesProvider.notifier)
                  .clearMessages(conversation.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showConversationInfo(Conversation conversation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(conversation.id),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${conversation.id}'),
           // Text('Type: ${conversation.isGroup ? "Group" : "Direct"}'),
           // Text('Participants: ${conversation.participants.length}'),
            Text(
              'Created: ${_formatLastMessageTime(conversation.latestMessage!.timestamp ?? DateTime.now())}',
            ),
            if (conversation.lastMessage != null)
              Text(
                'Last Activity: ${_formatLastMessageTime(conversation.lastMessageAt)}',
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showNewConversationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Conversation'),
        content: const Text('Feature coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showConnectionInfo(BuildContext context, SocketConnectionState state) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connection Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${state.isConnected ? 'Connected' : 'Disconnected'}'),
            Text('Socket ID: ${state.socketId ?? 'None'}'),
            Text('Reconnection Attempts: ${state.reconnectionAttempts}'),
            if (state.error != null) Text('Error: ${state.error}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
