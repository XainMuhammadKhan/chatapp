import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String messageId;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime? timestamp;
  final String type;
  final Map<String, DateTime>? readBy;
  final String? imageUrl;
  final String? callType;
  final String? callStatus;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.message,
    this.timestamp,
    required this.type,
    this.readBy,
    this.imageUrl,
    this.callType,
    this.callStatus,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    return MessageModel(
      messageId: map['messageId'] ?? '',
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      message: map['message'] ?? '',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] is Timestamp
                ? (map['timestamp'] as Timestamp).toDate()
                : map['timestamp'] is DateTime
                ? map['timestamp'] as DateTime
                : null)
          : null,
      type: map['type'] ?? 'user',
      readBy:Map<String, DateTime>.from(
              (map['readBy'] as Map<String,dynamic>?)?.map(
                (k, v) => MapEntry(k, v is Timestamp?v.toDate():v is DateTime?v:DateTime.now()),
              )??{},
            ),
      imageUrl: map['imageUrl'],
      callType: map['callType'],
      callStatus: map['callStatus'],
    );
  }
}
