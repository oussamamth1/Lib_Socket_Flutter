class Message {
  final String id;
  final String content;
  final String creatorUserId;
  final String conversationId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String guideUserId;
  bool? isDelevred;
  //final String conversationName;

  // final User sender;
  // final Conversation conversation;

  Message({
    required this.id,
    required this.content,
    required this.creatorUserId,
    required this.conversationId,
    required this.createdAt,
    required this.updatedAt,
    required this.guideUserId,
    this.isDelevred,
    // required this.conversation,
  });
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] ?? "",
      content: json['content'] ?? "No Content",
      creatorUserId: json['creatorUserId'] ?? "",
      conversationId: json['conversationId'] ?? "",
      guideUserId: json['guideUserId'] ?? "",
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
      // sender: User.fromJson(json['creatorUser'] ?? {}),
      // conversation: Conversation.fromJson(json['conversation'] ?? {}),
    );
  }
}
