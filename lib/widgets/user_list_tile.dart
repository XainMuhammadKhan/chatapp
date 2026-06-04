import 'package:chatapp/Models/user_list_model.dart';
import 'package:chatapp/Models/user_model.dart';
import 'package:chatapp/ViewModel/user_List_provider.dart';
import 'package:chatapp/ViewModel/user_status_provider.dart';
import 'package:chatapp/screens/chat_screen.dart';
import 'package:chatapp/utils/chat_id.dart';
import 'package:chatapp/utils/snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UserListTile extends ConsumerWidget {
  final UserModel user;
  const UserListTile({super.key, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userListProvider(user));
    final notifier = ref.read(userListProvider(user).notifier);
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: user.photoUrl.isNotEmpty
            ? NetworkImage(user.photoUrl)
            : null,
        child: user.photoUrl.isEmpty
            ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : "U")
            : null,
      ),
      title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Consumer(
        builder: (context, ref, _) {
          final statusAsync = ref.watch(userStatusProvider(user.uid));
          return statusAsync.when(
            data: (isOnline) => Text(
              isOnline ? 'Online' : 'Offline',
              style: TextStyle(
                color: isOnline
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            error: (_, __) => Text(user.email),
            loading: () => Text(user.email),
          );
        },
      ),
      trailing: _buildTrailingWidget(context, ref, state, notifier),
    );
  }

  Widget _buildTrailingWidget(
    BuildContext context,
    WidgetRef ref,
    userListTileState state,
    UserListNotifier notifier,
  ) {
    if (state.isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (state.areFriends) {
      return MaterialButton(
        color: Theme.of(context).colorScheme.primary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onPressed: () => _navigateToChat(context),

        child: buttonName(context, Icons.chat, "Chat"),
      );
    }
    if (state.requestStatus == "pending") {
      if (state.isRequestSender) {
        return ElevatedButton(
          onPressed: null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 70,
              maxWidth: 140,
              minHeight: 32,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.pending_actions_rounded,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      "Pending",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        return MaterialButton(
          onPressed: () async {
            final result = await notifier.acceptRequest();
            if (result == "success" && context.mounted) {
              showAppSnackbar(
                context: context,
                type: SnackbarType.success,
                description: "Request accepted successfully!",
              );
            } else {
              if (context.mounted) {
                showAppSnackbar(
                  context: context,
                  type: SnackbarType.error,
                  description: "Failed to accept request. Please try again.",
                );
              }
            }
          },
          child: buttonName(context, Icons.done, "Accept"),
        );
      }
    }
    return MaterialButton(
      color: Theme.of(context).colorScheme.primary,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onPressed: () async {
        final result = await notifier.sendRequest();
        if (result == "success" && context.mounted) {
          showAppSnackbar(
            context: context,
            type: SnackbarType.success,
            description: "Request sent successfully!",
          );
        } else {
          if (context.mounted) {
            showAppSnackbar(
              context: context,
              type: SnackbarType.error,
              description: "Failed to send request. Please try again.",
            );
          }
        }
      },
      child: buttonName(context, Icons.person_add, "Add Friend"),
    );
  }

  Widget buttonName(BuildContext context, IconData icon, String name) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: 70, maxWidth: 140, minHeight: 32),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.onPrimary,
              size: 20,
            ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToChat(BuildContext context) async {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final chatId = generateChatID(currentUserId, user.uid);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chatId, otherUser: user),
      ),
    );
  }
}
