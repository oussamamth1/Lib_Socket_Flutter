// lib/src/models/chat_models.dart
import 'package:flutter/foundation.dart';

enum MessageStatus { sending, sent, delivered, read, failed }

enum MessageType { text, image, file, audio, video }

class ChatMessage {
  final String id;
  final String content;
  final String senderId;
  final String senderName;
  final String? senderAvatar;
  final DateTime timestamp;
  final MessageStatus status;
  final MessageType type;
  final String? replyToId;
  final String? conversationId;
  final Map<String, dynamic>? metadata;

  const ChatMessage({
    required this.id,
    required this.content,
    required this.senderId,
    required this.senderName,
    this.senderAvatar,
    required this.timestamp,this.conversationId,
    this.status = MessageStatus.sending,
    this.type = MessageType.text,
    this.replyToId,
    this.metadata,
  });

  ChatMessage copyWith({
    String? id,
    String? content,
    String? senderId,
    String? senderName,
    String? senderAvatar,
    DateTime? timestamp,
    MessageStatus? status,
    MessageType? type,
    String? replyToId,
    Map<String, dynamic>? metadata,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      content: content ?? this.content,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      type: type ?? this.type,
      replyToId: replyToId ?? this.replyToId,
      metadata: metadata ?? this.metadata,
      conversationId: conversationId ?? this.conversationId,
    );
  }
factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] ?? '',
      content: json['content'] ?? '',
      senderId: json['creatorUserId'] ?? '',
      senderName:
          json['senderName'] ?? 'Unknown', // fallback if backend adds later
      senderAvatar: json['senderAvatar'],
      conversationId: json['conversationId'],

      // Prefer createdAt, fallback to updatedAt, otherwise now
      timestamp:
          DateTime.tryParse(json['createdAt'] ?? '') ??
          DateTime.tryParse(json['updatedAt'] ?? '') ??
          DateTime.now(),

      status: MessageStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => MessageStatus.sent, // default
      ),
      type: MessageType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => MessageType.text, // default
      ),
      replyToId: json['replyToId'],
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'creatorUserId': senderId,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'conversationId': conversationId,
      'createdAt': timestamp.toIso8601String(),
      'status': status.name,
      'type': type.name,
      'replyToId': replyToId,
      'metadata': metadata,
    };
  }

  // factory ChatMessage.fromJson(Map<String, dynamic> json) {
  //   return ChatMessage(
  //     id: json['id'] ?? '',
  //     content: json['content'] ?? '',
  //     senderId: json['creatorUserId'] ?? '',
  //     senderName: json['senderName'] ?? 'Unknown',
  //     conversationId: json['conversationId'] ?? 'conversationId',

  //     senderAvatar: json['senderAvatar'],
  //     timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
  //     status: MessageStatus.values.firstWhere(
  //       (s) => s.name == json['status'],
  //       orElse: () => MessageStatus.sent,
  //     ),
  //     type: MessageType.values.firstWhere(
  //       (t) => t.name == json['type'],
  //       orElse: () => MessageType.text,
  //     ),
  //     replyToId: json['replyToId'],
  //     metadata: json['metadata'],
  //   );
  // }

  // Map<String, dynamic> toJson() {
  //   return {
  //     'id': id,
  //     'content': content,
  //     'creatorUserId': senderId,
  //     'senderName': senderName,
  //     'senderAvatar': senderAvatar,
  //     'timestamp': timestamp.toIso8601String(),
  //     'status': status.name,
  //     'type': type.name,
  //     'replyToId': replyToId,
  //     'metadata': metadata,
  //     'conversationId': conversationId,

  //   };
  // }

}

class ChatUser {
  final String id;
  final String name;
  final String? firstName;
  final String? lastName;
  final String? avatar;
  final bool isOnline;
  final DateTime? lastSeen;

  const ChatUser({
    required this.id,
    required this.name,
    this.avatar,this.firstName,this.lastName,
    this.isOnline = false,
    this.lastSeen,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      avatar: json['picture'],
      firstName: json['firstName']??"FN",
      lastName: json['lastName']??"LN",
      isOnline: json['isOnline'] ?? false,
      lastSeen: json['lastSeen'] != null
          ? DateTime.tryParse(json['lastSeen'])
          : null,
    );
  }
}
