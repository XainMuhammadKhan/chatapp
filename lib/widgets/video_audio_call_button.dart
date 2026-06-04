import 'package:chatapp/ViewModel/provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

ZegoSendCallInvitationButton actionButton(
  bool isVideo,
  String receiverId,
  String receiverName,
  WidgetRef ref,
  String chatId,
) => ZegoSendCallInvitationButton(
  iconSize:Size(30, 30),
  buttonSize:Size(40, 40),
  resourceID: "zego_call",
  invitees: [ZegoUIKitUser(id: receiverId, name: receiverName)], isVideoCall: isVideo,
  onPressed:(code, message, errorInvitees) {
    // Log invite result for debugging (helps diagnose invite failures)
    // ignore: avoid_print
    print('Zego invite result: code=$code message=$message errorInvitees=$errorInvitees');
    final chatService = ref.read(chatServiceProvider);
    chatService.addCallHistory(chatId: chatId, isVideoCall: isVideo, callStatus: "_");
  },
  );
