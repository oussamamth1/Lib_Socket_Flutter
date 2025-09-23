// lib/src/widgets/chat_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_riverpod/socket_io_riverpod.dart';
// import '../providers/socket_providers.dart' hide socketConnectionProvider;
// import '../providers/chat_providers.dart' hide socketConnectionProvider;
import '../models/chat_models.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;
  final String conversationName;
  final String currentUserID;

  const ChatScreen({
    super.key,
    required this.currentUserID,
    required this.conversationId,
    required this.conversationName,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  List<ChatMessage> _previousMessages = [];
  Timer? _typingTimer;
  bool _isTyping = false;
  bool _isComposing = false;
  ChatMessage? _replyToMessages;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _messageController.addListener(_onTextChanged);

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _messageController.text.trim().isEmpty) {
        setState(() {
          _isComposing = false;
        });
      }
    });
    // Mark conversation as opened when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isLoading =
          ref.read(chatLoadingStatesProvider)[widget.conversationId] ?? false;
      if (!isLoading) {
        ref
            .read(chatMessagesProvider.notifier)
            .loadMoreMessages(widget.conversationId);
        ref
            .read(conversationsNotifierProvider.notifier)
            .markAsRead(widget.conversationId);
        ref.read(conversationsNotifierProvider.notifier).loadConversations();
      }
      ref
          .read(chatMessagesProvider.notifier)
          .markConversationAsOpened(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    // ... existing dispose code ...
    super.dispose();
  }

  void _onScroll() {
    // Load more messages when scrolling to top
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      final isLoading =
          ref.read(chatLoadingStatesProvider)[widget.conversationId] ?? false;
      //   if (!isLoading) {
      //     ref
      //         .read(chatMessagesProvider.notifier)
      //         .loadMoreMessages(widget.conversationId);
      //   }
    }
  }

  void _onTextChanged() {
    final isCurrentlyTyping = _messageController.text.trim().isNotEmpty;
    final isCurrentlyComposing = _messageController.text.trim().isNotEmpty;

    // Update typing state
    if (isCurrentlyTyping != _isTyping) {
      _isTyping = isCurrentlyTyping;
      ref
          .read(chatMessagesProvider.notifier)
          .sendTypingIndicator(widget.conversationId, _isTyping);
    }

    // Update composing state
    if (isCurrentlyComposing != _isComposing) {
      setState(() {
        _isComposing = isCurrentlyComposing;
      });
    }

    // Stop typing indicator after 3 seconds of inactivity
    _typingTimer?.cancel();
    if (_isTyping) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (_isTyping) {
          _isTyping = false;
          ref
              .read(chatMessagesProvider.notifier)
              .sendTypingIndicator(widget.conversationId, false);
        }
      });
    }
  }

  void _sendMessage() {
    final content = _messageController.text.trim();
    if (content.isNotEmpty) {
      ref
          .read(chatMessagesProvider.notifier)
          .sendMessage(widget.conversationId, content);
      _messageController.clear();
      _scrollToBottom();

      // Reset composing state
      setState(() {
        _isComposing = false;
      });

      // Stop typing indicator
      if (_isTyping) {
        _isTyping = false;
        ref
            .read(chatMessagesProvider.notifier)
            .sendTypingIndicator(widget.conversationId, false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleNewMessages(List<ChatMessage> messages) {
    // Check if new messages were added
    if (messages.length > _previousMessages.length) {
      // Check if the new message is from the current user or if we're at the bottom
      final shouldAutoScroll = _shouldAutoScroll(messages);

      //   if (shouldAutoScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
      //   }
    }

    _previousMessages = List.from(messages);
  }

  bool _shouldAutoScroll(List<ChatMessage> messages) {
    // Always scroll for our own messages
    if (messages.isNotEmpty) {
      final latestMessage =
          messages.first; // Assuming newest messages are at index 0
      final currentUser = ref.read(currentUserProvider);
      if (latestMessage.senderId == currentUser.id) {
        return true;
      }
    }

    // Auto-scroll if user is near the bottom (within 100 pixels)
    if (_scrollController.hasClients) {
      return _scrollController.position.pixels <= 100;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final connectionState = ref.watch(socketConnectionProvider);

    // Watch messages using the async provider

    final typingUsers = ref.watch(
      conversationTypingUsersProvider(widget.conversationId),
    );

    // final connectionState = ref.watch(socketConnectionProvider);

    final messages = ref.watch(
      chatMessagesProvider.select(
        (state) => state[widget.conversationId] ?? <ChatMessage>[],
      ),
    );

    // final typingUsers = ref.watch(
    //   typingUsersProvider.select(
    //     (state) => state[widget.conversationId] ?? <ChatUser>[],
    //   ),
    // );
    final currentUser = ref.watch(currentUserProvider);
    _handleNewMessages(messages);
    return Scaffold(
      appBar: _buildAppBar(context, connectionState),
      body: Column(
        children: [
          // Connection status banner
          if (connectionState.isReconnecting)
            _buildConnectionBanner(connectionState),

          // Messages list
          Expanded(
            child: _buildMessagesList(messages, typingUsers, currentUser),
          ),

          // Reply banner
          // if (_replyToMessage != null) _buildReplyBanner(),

          // Message input
          _buildMessageInput(connectionState.isConnected),
        ],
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
          Text(widget.conversationName),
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
              value: 'info',
              child: ListTile(
                leading: Icon(Icons.info),
                title: Text('Chat Info'),
              ),
            ),
            const PopupMenuItem(
              value: 'clear',
              child: ListTile(
                leading: Icon(Icons.clear_all),
                title: Text('Clear Chat'),
              ),
            ),
          ],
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
          // Text(
          //   'Reconnecting... (${state.reconnectionAttempts}/${ref.read(socketManagerProvider).state.reconnectionAttempts})',
          //   style: const TextStyle(color: Colors.white),
          // ),
          Text(
            state.isConnected
                ? 'Connected'
                : state.isReconnecting
                ? 'Reconnecting...'
                : 'Disconnected',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: state.isConnected
                  ? Colors.green
                  : state.isReconnecting
                  ? Colors.orange
                  : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList(
    List<ChatMessage> messages,
    List<ChatUser> typingUsers,
    ChatUser currentUser,
  ) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + (typingUsers.isNotEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          // Typing indicator
          return _buildTypingIndicator(typingUsers);
        }

        final message = messages[index];
        final isMe = message.senderId == widget.currentUserID;
        final showTimestamp =
            index == 0 ||
            messages[index - 1].timestamp
                    .difference(message.timestamp)
                    .inMinutes >
                5;

        return Column(
          children: [
            if (showTimestamp) _buildTimestamp(message.timestamp),
            _buildMessageBubble(message, isMe, currentUser),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _buildTimestamp(DateTime timestamp) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _formatTimestamp(timestamp),
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
    ChatMessage message,
    bool isMe,
    ChatUser currentUser,
  ) {
    return GestureDetector(
      onLongPress: () => _showMessageOptions(message),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundImage: message.senderAvatar != null
                  ? NetworkImage(message.senderAvatar!)
                  : null,
              child: message.senderAvatar == null
                  ? Text(message.senderName[0].toUpperCase())
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isMe ? Theme.of(context).primaryColor : Colors.grey[200],
                borderRadius: BorderRadius.circular(20).copyWith(
                  bottomRight: isMe ? const Radius.circular(4) : null,
                  bottomLeft: !isMe ? const Radius.circular(4) : null,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      message.senderName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  if (message.replyToId != null)
                    _buildReplyPreview(message.replyToId!),
                  Text(
                    message.content,
                    style: TextStyle(
                      color: isMe ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatMessageTime(message.timestamp),
                        style: TextStyle(
                          fontSize: 11,
                          color: isMe ? Colors.white70 : Colors.grey[600],
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        _buildMessageStatusIcon(message.status),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _buildReplyPreview(String replyToId) {
    // Find the original message
    final messages =
        ref.read(chatMessagesProvider)[widget.conversationId] ?? [];
    final originalMessage = messages.cast<ChatMessage?>().firstWhere(
      (m) => m?.id == replyToId,
      orElse: () => null,
    );

    if (originalMessage == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: Theme.of(context).primaryColor, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            originalMessage.senderName,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Text(
            originalMessage.content.length > 50
                ? '${originalMessage.content.substring(0, 50)}...'
                : originalMessage.content,
            style: const TextStyle(fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageStatusIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return const Icon(Icons.access_time, size: 14, color: Colors.white70);
      case MessageStatus.sent:
        return const Icon(Icons.check, size: 14, color: Colors.white70);
      case MessageStatus.delivered:
        return const Icon(Icons.done_all, size: 14, color: Colors.white70);
      case MessageStatus.read:
        return const Icon(Icons.done_all, size: 14, color: Colors.blue);
      case MessageStatus.failed:
        return const Icon(Icons.error, size: 14, color: Colors.red);
    }
  }

  Widget _buildTypingIndicator(List<ChatUser> typingUsers) {
    if (typingUsers.isEmpty) return const SizedBox.shrink();

    final names = typingUsers.map((u) => u.name).join(', ');
    final text = typingUsers.length == 1
        ? '$names is typing...'
        : '$names are typing...';

    return Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.grey[400]!,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${_replyToMessages!.senderName}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                    fontSize: 12,
                  ),
                ),
                Text(
                  _replyToMessages!.content.length > 50
                      ? '${_replyToMessages!.content.substring(0, 50)}...'
                      : _replyToMessages!.content,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // IconButton(
          //   onPressed: _cancelReply,
          //   icon: const Icon(Icons.close, size: 20),
          // ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(bool isConnected) {
    return Container(
      padding: const EdgeInsets.only(bottom: 20, left: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -1),
            blurRadius: 4,
            color: Colors.black.withOpacity(0.1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              focusNode: _focusNode,
              // enabled: isConnected,
              decoration: InputDecoration(
                hintText: isConnected ? 'Type a message...' : 'Connecting...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                // OutlineInputBorder(
                //                   borderRadius: BorderRadius.circular(24),
                //                 ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              maxLines: null,
              textInputAction: TextInputAction.newline,
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton.small(
            onPressed: isConnected && _isComposing ? _sendMessage : null,
            backgroundColor: _isComposing && isConnected
                ? Theme.of(context).primaryColor
                : Colors.grey,
            child: const Icon(Icons.send, color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _showMessageOptions(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(context);
                //   _replyToMessage(message);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(text: message.content));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Message copied')));
              },
            ),
            if (message.senderId == ref.read(currentUserProvider).id)
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.pop(context);
                  // Implement delete functionality
                },
              ),
          ],
        ),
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

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    } else if (difference.inHours > 0) {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else {
      return 'Just now';
    }
  }

  String _formatMessageTime(DateTime timestamp) {
    return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}
