import 'package:chatapp/Models/message_model.dart';
import 'package:chatapp/screens/chat_screen.dart';
import 'package:chatapp/utils/time_format.dart';
import 'package:chatapp/widgets/image_full_screen.dart';
import 'package:chatapp/widgets/message_status_icon.dart';
import 'package:flutter/material.dart';

class MessageAndImageDisplay extends StatelessWidget {
  const MessageAndImageDisplay({
    super.key,
    required this.isMe,
    required this.widget,
    required this.message,
  });
  final bool isMe;
  final ChatScreen widget;
  final MessageModel message;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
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
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: message.type == "image" ? 0 : 10,
                vertical: message.type == "image" ? 0 : 10,
              ),
              decoration: BoxDecoration(
                color: isMe
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  if (message.type == "image" && message.imageUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: GestureDetector(
                        onTap: () =>
                            showFullScreenImage(context, message.imageUrl!),
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: 250,
                            maxHeight: 300,
                          ),
                          child: Image.network(
                            message.imageUrl!,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return SizedBox(
                                height: 200,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value:
                                        loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                  .cumulativeBytesLoaded /
                                              loadingProgress
                                                  .expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                color: Theme.of(context).colorScheme.surface,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image,
                                    size: 50,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    if (message.message.isNotEmpty) const SizedBox(height: 8),
                  ],

                  if (message.message.isNotEmpty)
                    Text(
                      message.message,
                      style: TextStyle(
                        color: isMe
                            ? Theme.of(context).colorScheme.onPrimary
                            : Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                  SizedBox(height: 4),
                  Padding(
                    padding: message.type == "image"
                        ? EdgeInsets.only(left: 20, bottom: 5)
                        : EdgeInsets.zero,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formateMessageTime(message.timestamp),
                          style: TextStyle(
                            fontSize: 10,
                            color: isMe
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                        if (isMe) ...[
                          SizedBox(width: 4),
                          buildMessagesStatusIcon(
                            message,
                            widget.otherUser.uid,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(),
        ],
      ),
    );
  }
}
