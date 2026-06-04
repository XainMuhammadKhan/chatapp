import 'dart:io';

import 'package:chatapp/Models/chat_model.dart';
import 'package:chatapp/Models/message_model.dart';
import 'package:chatapp/Models/message_request_model.dart';
import 'package:chatapp/Models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String get currentUserId => _auth.currentUser?.uid ?? '';

  Stream<List<UserModel>> getAllUsers() {
    if (currentUserId.isEmpty) return Stream.value([]);

    return _firestore
        .collection("users")
        .where("uid", isNotEqualTo: currentUserId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .where((user) => user.uid != currentUserId)
              .toList(),
        );
  }

  Future<void> updateUserOnlineStatus(bool isOnline) async {
    if (currentUserId.isEmpty) return;
    try {
      await _firestore.collection("users").doc(currentUserId).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error updating online status: $e");
    }
  }

  Future<bool> areUserFriends(String userId1, String userId2) async {
    final chatId = generateChatID(userId1, userId2);
    final friendship = await _firestore
        .collection('friendships')
        .doc(chatId)
        .get();
    final exists = friendship.exists;
    return exists;
  }

  Future<String> unfriendUser(String chatId, String friendId) async {
    try {
      final batch = _firestore.batch();
      batch.delete(_firestore.collection("friendships").doc(chatId));
      batch.delete(_firestore.collection("chats").doc(chatId));
      final messages = await _firestore
          .collection("messages")
          .where("chatId", isEqualTo: chatId)
          .get();
      for (var doc in messages.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> sendMessageRequest({
    required String receiverId,
    required String receiverName,
    required String receiverEmail,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      final requestId = '${currentUserId}_${receiverId}';
      final userDoc = await _firestore
          .collection("users")
          .doc(currentUserId)
          .get();
      final existingRequest = await _firestore
          .collection('messageRequests')
          .doc(requestId)
          .get();

      String? userPhotoURL;
      if (userDoc.exists) {
        final userModel = UserModel.fromMap(userDoc.data()!);
        userPhotoURL = userModel.photoUrl;
      }
      if (existingRequest.exists && existingRequest['status'] == 'pending') {
        return 'Request already sent';
      }
      final request = MessageRequestModel(
        id: requestId,
        senderId: currentUserId,
        receiverId: receiverId,
        senderName: currentUser?.displayName ?? "User",
        senderEmail: currentUser?.email ?? '',
        status: 'pending',
        createdAt: DateTime.now(),
        photoUrl: userPhotoURL,
      );
      await _firestore
          .collection('messageRequests')
          .doc(requestId)
          .set(request.toMap());
      return 'success';
    } catch (e) {
      return 'Failed to send request ${e.toString()}';
    }
  }

  Stream<List<MessageRequestModel>> getPendingRequests() {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection("messageRequests")
        .where("receiverId", isEqualTo: currentUserId)
        .where("status", isEqualTo: "pending")
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageRequestModel.fromMap(doc.data()))
              .toList(),
        );
  }

  Future<String> acceptMessageRequest(String requestId, String senderId) async {
    try {
      final batch = _firestore.batch();
      batch.update(_firestore.collection("messageRequests").doc(requestId), {
        'status': 'accepted',
      });

      final friendshipId = generateChatID(currentUserId, senderId);
      batch.set(_firestore.collection("friendships").doc(friendshipId), {
        'participants': [currentUserId, senderId],
        'createdAt': DateTime.now(),
      });

      batch.set(_firestore.collection('chats').doc(friendshipId), {
        "chatId": friendshipId,
        "participants": [currentUserId, senderId],
        "lastMessage": '',
        "lastSenderId": '',
        "lastMessageTime": FieldValue.serverTimestamp(),
        "unreadCount": {currentUserId: 0, senderId: 0},
      });

      final messageId = _firestore.collection("messages").doc().id;
      batch.set(_firestore.collection("messages").doc(messageId), {
        "messageId": messageId,
        'chatId': friendshipId,
        'senderId': 'system',
        "senderName": 'System',
        'message': 'You are now friends! Start chatting.',
        'timestamp': FieldValue.serverTimestamp(),
        "type": 'system',
      });

      await batch.commit();
      return "success";
    } catch (e) {
      return "failed due to ${e.toString()}";
    }
  }

  Future<String> rejectMessageRequest(
    String requestId, {
    bool deletRequest = true,
  }) async {
    try {
      if (deletRequest) {
        await _firestore.collection("messageRequests").doc(requestId).delete();
      } else {
        await _firestore.collection("messageRequests").doc(requestId).update({
          'status': 'rejected',
        });
      }
      return "success";
    } catch (e) {
      return "failed due to ${e.toString()}";
    }
  }

  String generateChatID(String userId1, String userId2) {
    final ids = [userId1, userId2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  final Map<String, List<ChatModel>> _chatsCache = {};

  Stream<List<ChatModel>> getUserChats() {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection("chats")
        .where("participants", arrayContains: currentUserId)
        .orderBy("lastMessageTime", descending: true)
        .snapshots()
        .map((snapshot) {
          final chats = snapshot.docs
              .map((doc) => ChatModel.fromMap(doc.data()))
              .toList();
          _chatsCache[currentUserId] = chats;
          return chats;
        });
  }

  Stream<List<MessageModel>> getChatMessages(
    String chatId, {
    int limit = 20,
    DocumentSnapshot? lastdocument,
  }) {
    // Order by clientTimestamp to ensure messages appear immediately
    // even before serverTimestamp is resolved on the server.
    Query query = _firestore
        .collection("messages")
        .where("chatId", isEqualTo: chatId)
        .orderBy("clientTimestamp", descending: true)
        .limit(limit);

    if (lastdocument != null) {
      query = query.startAfterDocument(lastdocument);
    }
    return query.snapshots().map((snapshot) {
      final docs = snapshot.docs
          .map(
            (doc) => MessageModel.fromMap(doc.data() as Map<String, dynamic>),
          )
          .toList();
      print("Fetched ${docs.length} messages for chatId: $chatId");
      return docs;
    });
  }

  Future<String> sendMessage({
    required String chatId,
    required String message,
  }) async {
    try {
      final currentUser = _auth.currentUser!;
      final messageId = _firestore.collection("messages").doc().id;
      final batch = _firestore.batch();
      batch.set(_firestore.collection("messages").doc(messageId), {
        "messageId": messageId,
        'chatId': chatId,
        'senderId': currentUserId,
        "senderName": currentUser.displayName ?? "User",
        'message': message,
        // use serverTimestamp for authoritative time and clientTimestamp for immediate ordering
        'timestamp': FieldValue.serverTimestamp(),
        'clientTimestamp': DateTime.now().millisecondsSinceEpoch,
        "type": 'user',
      });
      final chatDoc = await _firestore.collection("chats").doc(chatId).get();
      if (!chatDoc.exists) {
        return "Chat does not exist!";
      }
      final chatData = chatDoc.data()!;
      final participants = List<String>.from(chatData['participants']);
      final otherUserId = participants.firstWhere((id) => id != currentUserId);
      batch.update(_firestore.collection("chats").doc(chatId), {
        "lastMessage": message,
        "lastSenderId": currentUserId,
        "lastMessageTime": FieldValue.serverTimestamp(),
        "unreadCount.$otherUserId": FieldValue.increment(1),
        'unreadCount.$currentUserId': 0,
      });
      await batch.commit();
      return "success";
    } catch (e) {
      print("Error sending message: $e");
      return "failed due to ${e.toString()}";
    }
  }

  Future<String> uploadImage(File imageFile, String chatId) async {
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_$currentUserId.jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child("chat_images")
          .child(chatId)
          .child(fileName);
      final uploadTask = storageRef.putFile(imageFile);
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading image: $e");
      return "";
    }
  }

  Future<String> sendImageMessage({
    required String chatId,
    required String imageUrl,
    String? caption,
  }) async {
    try {
      final currentUser = _auth.currentUser!;
      final messageId = _firestore.collection("messages").doc().id;
      final batch = _firestore.batch();
      batch.set(_firestore.collection("messages").doc(messageId), {
        "messageId": messageId,
        'chatId': chatId,
        'senderId': currentUserId,
        "senderName": currentUser.displayName ?? "User",
        'message': caption ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'clientTimestamp': DateTime.now().millisecondsSinceEpoch,
        "type": 'image',
        "imageUrl": imageUrl,
        'readBy': {},
      });
      final chatDoc = await _firestore.collection("chats").doc(chatId).get();
      if (!chatDoc.exists) {
        return "Chat does not exist!";
      }
      final chatData = chatDoc.data()!;
      final participants = List<String>.from(chatData['participants']);
      final otherUserId = participants.firstWhere((id) => id != currentUserId);
      batch.update(_firestore.collection("chats").doc(chatId), {
        "lastMessage": caption?.isNotEmpty == true ? caption : "Image",
        "lastSenderId": currentUserId,
        "lastMessageTime": FieldValue.serverTimestamp(),
        "unreadCount.$otherUserId": FieldValue.increment(1),
        'unreadCount.$currentUserId': 0,
      });
      await batch.commit();
      return "success";
    } catch (e) {
      print("Error sending image message: $e");
      return "failed due to ${e.toString()}";
    }
  }

  Future<String> sendImageWithUpload({
    required String chatId,
    required File imageFile,
    String? caption,
  }) async {
    final imageUrl = await uploadImage(imageFile, chatId);
    if (imageUrl.isEmpty) {
      return "Failed to upload image";
    }
    return await sendImageMessage(
      chatId: chatId,
      imageUrl: imageUrl,
      caption: caption,
    );
  }

  Future<String> addCallHistory({
    required String chatId,
    required bool isVideoCall,
    required String callStatus,
    int? duration,
  }) async {
    try {
      final currentUser = _auth.currentUser!;
      final messageId = _firestore.collection("messages").doc().id;
      await _firestore.collection("messages").doc(messageId).set({
        "messageId": messageId,
        'chatId': chatId,
        'senderId': currentUserId,
        "senderName": currentUser.displayName ?? "User",
        'message': isVideoCall ? 'Video Call' : 'Audio Call',
        "callType": isVideoCall ? 'video' : 'audio',
        'timestamp': FieldValue.serverTimestamp(),
        'clientTimestamp': DateTime.now().millisecondsSinceEpoch,
        "readBy": {},
        "type": 'call',
        "isVideoCall": isVideoCall,
        "callStatus": callStatus,
        "duration": duration ?? 0,
      });
      return "success";
    } catch (e) {
      print("Error adding call history: $e");
      return "failed due to ${e.toString()}";
    }
  }

  Future<void> markMessagesAsRead(String chatId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;
    try {
      final batch = _firestore.batch();
      final chatRef = _firestore.collection("chats").doc(chatId);
      batch.update(chatRef, {
        'unreadCount.${currentUser.uid}': 0,
        'lastReadTime.${currentUser.uid}': FieldValue.serverTimestamp(),
      });

      final messageQuery = await _firestore
          .collection("messages")
          .where("chatId", isEqualTo: chatId)
          .where("senderId", isNotEqualTo: currentUser.uid)
          .where("readBy.${currentUser.uid}", isEqualTo: null)
          .get();
      for (var doc in messageQuery.docs) {
        batch.update(doc.reference, {
          "readBy.${currentUser.uid}": FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {
      print("Error marking messages as read: $e");
    }
  }

  Stream<Map<String, bool>> getTypingStatus(String chatId) {
    return _firestore.collection("chats").doc(chatId).snapshots().map((doc) {
      if (!doc.exists) return <String, bool>{};
      final data = doc.data() as Map<String, dynamic>;
      final typing = data['typing'] as Map<String, dynamic>? ?? {};
      final typingTimeStamp =
          data['typingTimeStamp'] as Map<String, dynamic>? ?? {};

      final result = <String, bool>{};
      final now = DateTime.now();
      typing.forEach((userId, isTyping) {
        if (userId != currentUserId) {
          final timeStamp = typingTimeStamp[userId];
          if (timeStamp != null && isTyping == true) {
            final typingTime = (timeStamp as Timestamp).toDate();
            final isRecent = now.difference(typingTime).inSeconds < 5;
            result[userId] = isRecent;
          } else {
            result[userId] = false;
          }
        }
      });
      return result;
    });
  }

  Future<void> setTypingStatus(String chatId, bool isTyping) async {
    if (currentUserId.isEmpty) return;
    try {
      await _firestore.collection("chats").doc(chatId).update({
        "typing.$currentUserId": isTyping,
        "typingTimeStamp.$currentUserId": FieldValue.serverTimestamp(),
      });
      if (!isTyping) {
        Future.delayed(Duration(seconds: 1), () async {
          try {
            await _firestore.collection("chats").doc(chatId).update({
              "typing.$currentUserId": false,
            });
          } catch (e) {}
        });
      }
    } catch (e) {
      print("Error setting typing status: $e");
    }
  }
}
