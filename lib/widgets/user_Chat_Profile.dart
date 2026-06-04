import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/ViewModel/user_status_provider.dart';
import 'package:chatapp/screens/chat_screen.dart';
import 'package:chatapp/widgets/dot_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UserChatProfile extends StatelessWidget {
  const UserChatProfile({super.key, required this.widget});
  final ChatScreen widget;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final statusAsync = ref.watch(userStatusProvider(widget.otherUser.uid));
        final typingStatus = ref.watch(typingProvider(widget.chatId));
        final isOtherUserTyping = typingStatus[widget.otherUser.uid] ?? false;
        return statusAsync.when(
          data: (isOnline) => Row(
            children: [
              CircleAvatar(
                backgroundImage: widget.otherUser.photoUrl.isNotEmpty
                    ? NetworkImage(widget.otherUser.photoUrl!)
                    : null,
                child: widget.otherUser.photoUrl.isEmpty
                    ? Text(
                        widget.otherUser.name.isNotEmpty
                            ? widget.otherUser.name[0].toLowerCase()
                            : "U",
                      )
                    : null,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.otherUser.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (isOtherUserTyping)
                      Row(
                        children: [
                          Text(
                            "Typing",
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(width: 4),
                          ThreeDots(),
                        ],
                      )
                    else if (isOnline)
                      Text(
                        "Online",
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          error: (_, __) => Text(widget.otherUser.name),
          loading: () => Text(widget.otherUser.name),
        );
      },
    );
  }
}
