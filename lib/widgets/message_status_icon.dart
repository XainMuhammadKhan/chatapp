import 'package:chatapp/Models/message_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

Widget buildMessagesStatusIcon(MessageModel message, uid) {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  if (message.senderId != currentUserId) {
    return SizedBox();
  }
  return StreamBuilder(
    stream: FirebaseFirestore.instance.collection("users").doc(uid).snapshots(),
    builder: (context, userSnapshot) {
      bool isReceiverOnline = false;
      if (userSnapshot.hasData && userSnapshot.data!.exists) {
        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        isReceiverOnline = userData['isOnline'] ?? false;
      }
      final isMessageRead = message.readBy?.containsKey(uid) ?? false;
      if (isMessageRead) {
        return Icon(
          Icons.done_all,
          size: 16,
          color: Theme.of(context).colorScheme.primary,
        );
      } else if (isReceiverOnline) {
        return Icon(
          Icons.done_all,
          size: 16,
          color: Theme.of(context).textTheme.bodySmall?.color,
        );
      } else {
        return Icon(
          Icons.check,
          size: 16,
          color: Theme.of(context).textTheme.bodySmall?.color,
        );
      }
    },
  );
}
