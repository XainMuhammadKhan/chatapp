import 'package:chatapp/Models/user_model.dart';
import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/ViewModel/user_status_provider.dart';
import 'package:chatapp/screens/chat_screen.dart';
import 'package:chatapp/screens/request_screen.dart';
import 'package:chatapp/utils/time_format.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(requestProvider);
      ref.invalidate(chatsProvider);
    });
    // TODO: implement initState
    super.initState();
  }

  Future<void> _onRefresh() async {
    ref.invalidate(requestProvider);
    ref.invalidate(chatsProvider);
    await Future.delayed(Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    final pendingRequests = ref.watch(requestProvider);
    final chats = ref.watch(chatsProvider);
    final requestCount = pendingRequests.when(
      data: (requests) => requests.length,
      loading: () => 0,
      error: (e, st) => 0,
    );
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            Theme.of(context).colorScheme.background,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: Text(
          "Chats",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (requestCount > 0)
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => RequestScreen()),
              ),
              icon: Stack(
                children: [
                  Icon(Icons.notifications_rounded),
                  Positioned(
                    right: 0,
                    top: 0,

                    child: Container(
                      padding: EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.error,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$requestCount',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onError,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: chats.when(
          data: (chatsList) {
            if (chatsList.isEmpty) {
              return ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 200),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 64,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        SizedBox(height: 16),
                        Text(
                          "No Chats Yet!",
                          style: TextStyle(
                            fontSize: 18,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          textAlign: TextAlign.center,
                          "Go To Users Tab and start chatting with your friends!",
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              physics: AlwaysScrollableScrollPhysics(),
              itemCount: chatsList.length,
              itemBuilder: (context, index) {
                final chat = chatsList[index];
                return FutureBuilder<UserModel?>(
                  future: _getOtherUser(chat.participants),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return SizedBox();
                    final otherUser = snapshot.data!;
                    final currentUserId =
                        FirebaseAuth.instance.currentUser?.uid;
                    if (currentUserId == null) return SizedBox();
                    final unreadCount = chat.unreadCount[currentUserId] ?? 0;
                    final shouldShowUnread =
                        unreadCount > 0 && chat.LastSenderId != currentUserId;
                    return ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundImage: otherUser.photoUrl.isNotEmpty
                                ? NetworkImage(otherUser.photoUrl)
                                : null,
                            child: otherUser.photoUrl.isEmpty
                                ? Text(
                                    otherUser.name.isNotEmpty
                                        ? otherUser.name[0].toLowerCase()
                                        : "U",
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 2,
                            child: Consumer(
                              builder: (context, ref, _) {
                                final statusAsync = ref.watch(
                                  userStatusProvider(otherUser.uid),
                                );
                                return statusAsync.when(
                                  data: (isOnline) => CircleAvatar(
                                    radius: 5,
                                    backgroundColor: isOnline
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(
                                            context,
                                          ).textTheme.bodySmall?.color,
                                  ),
                                  error: (_, __) => Text(otherUser.email),
                                  loading: () => Text(otherUser.email),
                                );
                              },
                            ),
                          ),
                        ],
                      ),

                      title: Text(
                        otherUser.name,
                        style: TextStyle(
                          fontWeight: shouldShowUnread
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        chat.lastMessage.isNotEmpty
                            ? chat.lastMessage
                            : "You can now start a coversation",
                        style: TextStyle(
                          fontWeight: shouldShowUnread
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            formatTime(chat.lastMessageTime),
                            style: TextStyle(
                              fontSize: 12,
                              color: shouldShowUnread
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(
                                      context,
                                    ).textTheme.bodySmall?.color,
                            ),
                          ),
                          if (shouldShowUnread)
                            Container(
                              margin: EdgeInsets.only(top: 4),
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$unreadCount',
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            chatId: chat.chatId,
                            otherUser: otherUser,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },

          error: (error, _) => ListView(
            children: [
              SizedBox(height: 200),
              Center(
                child: Column(
                  children: [
                    Text("Error: $error"),
                    SizedBox(height: 16),
                    ElevatedButton(onPressed: _onRefresh, child: Text("Retry")),
                  ],
                ),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Future<UserModel?> _getOtherUser(List<String> participants) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return null;
    final otherUserId = participants.firstWhere((id) => id != currentUserId);
    try {
      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(otherUserId)
          .get();
      return doc.exists ? UserModel.fromMap(doc.data()!) : null;
    } catch (e) {
      print("Error fetching other user: $e");
      return null;
    }
  }
}
