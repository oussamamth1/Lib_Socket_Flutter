import 'package:socket_io_riverpod/src/models/chat_models.dart';

class Conversation {
  final String id;
  String? name;
  String? conversationId;
  String? lastMessage;
  DateTime lastMessageAt;
  DateTime? lastMessageCreatedAt;
  String? clientUserId;
  String? guideUserId;
  String? latestMessageId;
  String? clientLastReadMessageId;
  String? guideLastReadMessageId;
  ChatUser? clientUser;
  ChatUser? guideUser;
  ChatMessage? latestMessage;

  Conversation({
    required this.id,
    this.lastMessageCreatedAt,
    this.name,
    this.lastMessage,
    this.conversationId,
    required this.lastMessageAt,
    this.clientUserId,
    this.guideUserId,
    this.latestMessageId,
    this.clientLastReadMessageId,
    this.guideLastReadMessageId,
    this.clientUser,
    this.guideUser,
    this.latestMessage,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] ?? '',
      name: json['name'],
      conversationId: json['conversationId'],
      lastMessage:
          json['latestMessage']?['content'], // Get latest message content
      lastMessageAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      lastMessageCreatedAt: json['lastMessageCreatedAt'] != null
          ? DateTime.tryParse(json['lastMessageCreatedAt']) ?? DateTime.now()
          : DateTime.now(),
      clientUserId: json['clientUserId'],
      guideUserId: json['guideUserId'],
      latestMessageId: json['latestMessageId'],
      clientLastReadMessageId: json['clientLastReadMessageId'],
      guideLastReadMessageId: json['guideLastReadMessageId'],
      clientUser: json['clientUser'] != null
          ? ChatUser.fromJson(json['clientUser'])
          : null,
      guideUser: json['guideUser'] != null
          ? ChatUser.fromJson(json['guideUser'])
          : null,
      latestMessage: json['latestMessage'] != null
          ? ChatMessage.fromJson(json['latestMessage'])
          : null,
    );
  }
  // Add this to your Conversation class
  Conversation copyWith({
    String? id,
    String? clientUserId,
    String? guideUserId,
    String? conversationId,
    String? lastMessage,
String ?guideLastReadMessageId,
    ChatUser? clientUser,
    ChatUser? guideUser,
    ChatMessage? latestMessage,

    DateTime? lastMessageAt,
  }) {
    return Conversation(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      clientUserId: clientUserId ?? this.clientUserId,
      guideUserId: guideUserId ?? this.guideUserId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      latestMessage: latestMessage ?? this.latestMessage,
guideLastReadMessageId:guideLastReadMessageId??this.guideLastReadMessageId,

      clientUser: clientUser ?? this.clientUser,
      guideUser: guideUser ?? this.guideUser,
    );
  }
  // toJson() {}

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lastMessage': lastMessage,
      'lastMessageAt': lastMessageAt.toIso8601String(),
      'clientUserId': clientUserId,
      'guideUserId': guideUserId,
      'latestMessageId': latestMessageId,
      'clientLastReadMessageId': clientLastReadMessageId,
      'guideLastReadMessageId': guideLastReadMessageId,
      'conversationId': conversationId,
      // 'clientUser': clientUser?.toJson(),
      // 'guideUser': guideUser?.toJson(),
      'latestMessage': latestMessage?.toJson(),
    };
  }
}

class LatestMessage {
  String? id;
  String? content;
  DateTime? createdAt;
  String? creatorUserId;
  String? conversationId;
  LatestMessage({
    this.id,
    this.content,
    this.createdAt,
    this.creatorUserId,
    this.conversationId,
  });

  factory LatestMessage.fromJson(Map<String, dynamic> json) {
    return LatestMessage(
      id: json['id'] ?? '',
      content: json['content'] ?? '',
      creatorUserId: json['creatorUserId'] ?? "",
      conversationId: json['conversationId'] ?? "",
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'content': content};
  }
}
