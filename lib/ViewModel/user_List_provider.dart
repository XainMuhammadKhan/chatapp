import 'package:chatapp/Models/user_list_model.dart';
import 'package:chatapp/Models/user_model.dart';
import 'package:chatapp/Services/chat_service.dart';
import 'package:chatapp/ViewModel/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UserListNotifier extends StateNotifier<userListTileState> {
  final Ref ref;
  final UserModel user;

  UserListNotifier(this.ref, this.user) : super(userListTileState()) {
    _checkRelationShip();
  }

  Future<void> _checkRelationShip() async {
    try {
      final chatSerivce = ref.read(chatServiceProvider);
      final currentUserId = FirebaseAuth.instance.currentUser!.uid;
      final friends = await chatSerivce.areUserFriends(currentUserId, user.uid);

      if (friends) {
        state = state.copyWith(
          areFriends: true,
          requestStatus: null,
          isRequestSender: false,
          pendingRequestId: null,
        );
        return;
      }
      final sentRequestId = '${currentUserId}_${user.uid}';
      final receiverRequestId = '${user.uid}_${currentUserId}';

      final sendRequestDoc = await FirebaseFirestore.instance
          .collection("messageRequests")
          .doc(sentRequestId)
          .get();

      final receiveRequestDoc = await FirebaseFirestore.instance
          .collection("messageRequests")
          .doc(receiverRequestId)
          .get();

      String? finalStatus;
      bool isSender = false;
      String? requestId;

      if (sendRequestDoc.exists) {
        final sentStatus = sendRequestDoc['status'];
        if (sentStatus == 'pending') {
          finalStatus = 'pending';
          isSender = true;
          requestId = sentRequestId;
        }
      }

      if (receiveRequestDoc.exists && finalStatus == null) {
        final receivedStatus = receiveRequestDoc['status'];
        if (receivedStatus == 'pending') {
          finalStatus = 'pending';
          isSender = false;
          requestId = receiverRequestId;
        }
      }

      state = state.copyWith(
        areFriends: false,
        requestStatus: finalStatus,
        isRequestSender: isSender,
        pendingRequestId: requestId,
      );
    } catch (e) {
      print('Error checking relationship: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  Future<String> sendRequest() async {
    state = state.copyWith(isLoading: true);
    final chatService = ref.read(chatServiceProvider);
    final result = await chatService.sendMessageRequest(
      receiverId: user.uid,
      receiverName: user.name,
      receiverEmail: user.email,
    );

    if (result == "success") {
      state = state.copyWith(
        isLoading: false,
        requestStatus: 'pending',
        isRequestSender: true,
        pendingRequestId:
            '${FirebaseAuth.instance.currentUser!.uid}_${user.uid}',
      );
    } else {
      state = state.copyWith(isLoading: false);
    }
    return result;
  }

  Future<String> acceptRequest() {
    if (state.pendingRequestId == null) {
      return Future.value('No pending request to accept');
    }
    state = state.copyWith(isLoading: true);
    final chatService = ref.read(chatServiceProvider);
    return chatService
        .acceptMessageRequest(state.pendingRequestId!, user.uid)
        .then((result) {
          if (result == "success") {
            state = state.copyWith(
              isLoading: false,
              requestStatus: null,
              areFriends: true,
              isRequestSender: false,
              pendingRequestId: null,
            );
            ref.invalidate(requestProvider);
            ref.invalidate(chatsProvider);
          } else {
            state = state.copyWith(isLoading: false);
          }
          return result;
        });
  }
}

final userListProvider =
    StateNotifierProvider.family<
      UserListNotifier,
      userListTileState,
      UserModel
    >((ref, user) => UserListNotifier(ref, user));
