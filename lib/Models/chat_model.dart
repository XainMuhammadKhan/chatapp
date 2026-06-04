class ChatModel {
  final String chatId;
  final List<String> participants;
  final String lastMessage;
  final String LastSenderId;
  final DateTime lastMessageTime;
  final Map<String, int> unreadCount;

  ChatModel({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    required this.LastSenderId,
    required this.lastMessageTime,
    required this.unreadCount,
  });

  factory ChatModel.fromMap(Map<String, dynamic> map) {
    return ChatModel(
      chatId: map['chatId'] ?? '',
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      LastSenderId: map['lastSenderId'] ?? '',
      lastMessageTime: (map['lastMessageTime']?.toDate()??DateTime.now()),
      unreadCount: Map<String, int>.from(map['unreadCount'] ?? {}),
    );
  }

  Map<String,dynamic>toMap(){
    return {
      'chatId': chatId,
      'participants': participants,
      'lastMessage': lastMessage,
      'LastSenderId': LastSenderId,
      'lastMessageTime': lastMessageTime,
      'unreadCount': unreadCount,
    };
  }
}