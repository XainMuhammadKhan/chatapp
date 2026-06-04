import 'dart:async';
import 'dart:io';

import 'package:chatapp/Models/user_model.dart';
import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/utils/date_time_helper.dart';
import 'package:chatapp/utils/snackbar.dart';
import 'package:chatapp/widgets/call_history.dart';
import 'package:chatapp/widgets/message_and_image_display.dart';
import 'package:chatapp/widgets/user_Chat_Profile.dart';
import 'package:chatapp/widgets/video_audio_call_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final UserModel otherUser;

  const ChatScreen({super.key, required this.chatId, required this.otherUser});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingImage = false;
  final FocusNode _textFieldFocusNode = FocusNode();
  Timer? _typingTimer;
  bool _isCurrentlyTyping = false;
  bool _isTextFieldFocused = false;
  Timer? _typingDebounceTimer;

  @override
  void initState() {
    _textFieldFocusNode.addListener(() {
      if (_textFieldFocusNode.hasFocus) {
        _handleTextFieldFocus();
      } else {
        _handleTextFieldUnFocus();
      }
    });
    super.initState();
  }

  void _handleTextChange(String text) {
    _typingDebounceTimer?.cancel();

    if (text.trim().isNotEmpty && _isTextFieldFocused) {
      if (!_isCurrentlyTyping) {
        _isCurrentlyTyping = true;
        ref.read(typingProvider(widget.chatId).notifier).setTyping(true);
      }
      _typingDebounceTimer = Timer(Duration(seconds: 2), () {
        _handleTypingStop();
      });
    } else {
      _handleTypingStop();
    }
  }

  void _handleTypingStart() {
    if (!_isCurrentlyTyping) {
      _isCurrentlyTyping = true;
      ref.read(typingProvider(widget.chatId).notifier).setTyping(true);
    }
    _typingTimer?.cancel();
  }

  void _handleTypingStop() {
    if (!_isCurrentlyTyping) {
      _isCurrentlyTyping = false;
      ref.read(typingProvider(widget.chatId).notifier).setTyping(false);
    }
    _typingTimer?.cancel();
  }

  void _handleTextFieldFocus() {
    _isTextFieldFocused = true;
    if (_messageController.text.trim().isEmpty) {
      _handleTypingStart();
    }
  }

  void _handleTextFieldUnFocus() {
    _isTextFieldFocused = false;
    _handleTypingStop();
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;
    _messageController.clear();
    _handleTypingStop();
    final chatService = ref.read(chatServiceProvider);
    final result = await chatService.sendMessage(
      chatId: widget.chatId,
      message: message,
    );
    if (result != "success") {
      showAppSnackbar(
        context: context,
        type: SnackbarType.error,
        description: "Failed to send message due to $result. Please try again.",
      );
    }

    WidgetsBinding.instance.addPersistentFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Timer? _readStatusTimer;
  List<String> unreadMessageIds = [];
  Future<void> _markAsRead() async {
    _readStatusTimer?.cancel();
    _readStatusTimer = Timer(Duration(seconds: 2), () async {
      if (unreadMessageIds.isNotEmpty) {
        final chatService = ref.read(chatServiceProvider);
        await chatService.markMessagesAsRead(widget.chatId);
        unreadMessageIds.clear();
      }
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _messageController.dispose();
    _scrollController.dispose();
    _readStatusTimer?.cancel();
    _textFieldFocusNode.dispose();
    _typingTimer?.cancel();
    if (_isCurrentlyTyping) {
      ref.read(typingProvider(widget.chatId).notifier).setTyping(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ref.watch(chatServiceProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        forceMaterialTransparency: true,
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            Theme.of(context).colorScheme.background,
        title: UserChatProfile(widget: widget),
        actions: [
          actionButton(
            false,
            widget.otherUser.uid,
            widget.otherUser.name,
            ref,
            widget.chatId,
          ),
          actionButton(
            true,
            widget.otherUser.uid,
            widget.otherUser.name,
            ref,
            widget.chatId,
          ),
          PopupMenuButton(
            onSelected: (value) async {
              if (value == "unfriend") {
                final result = await showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text("Unfriend ${widget.otherUser.name}?"),
                    content: Text(
                      "Are you sure you want to unfriend ${widget.otherUser.name}?",
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text("Unfriend"),
                      ),
                    ],
                  ),
                );
                if (result == true) {
                  final unfriendResult = await ref
                      .read(chatServiceProvider)
                      .unfriendUser(widget.chatId, widget.otherUser.uid);
                  if (unfriendResult == "success" && context.mounted) {
                    Navigator.pop(context);
                    showAppSnackbar(
                      context: context,
                      type: SnackbarType.success,
                      description:
                          "You have unfriended ${widget.otherUser.name}",
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: "unfriend", child: Text("Unfriend")),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: chatService.getChatMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                final messages = snapshot.data ?? [];
                if (snapshot.hasData && messages.isNotEmpty) {
                  final currentUserId = FirebaseAuth.instance.currentUser!.uid;
                  final hasUnreadMessages = messages.any(
                    (msg) =>
                        msg.senderId != currentUserId &&
                        !(msg.readBy?.containsKey(currentUserId) ?? false),
                  );
                  if (hasUnreadMessages) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _markAsRead();
                    });
                  }
                }
                if (messages.isEmpty) {
                  return Center(
                    child: Text("No messages yet. Start the conversation!"),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe =
                        message.senderId ==
                        FirebaseAuth.instance.currentUser!.uid;
                    final isSystem = message.type == "system";
                    final isVideo = message.callType == "video";
                    final isMissed = message.callStatus == "missed";
                    final showDateHeader = shouldShowDateHeader(
                      messages,
                      index,
                    );
                    return Column(
                      children: [
                        if (isSystem)
                          Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              message.message,
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.color,
                              ),
                            ),
                          )
                        else if (message.type == "call")
                          CallHistory(
                            isMe: isMe,
                            widget: widget,
                            isMissed: isMissed,
                            isVideo: isVideo,
                            message: message,
                          )
                        else
                          MessageAndImageDisplay(
                            isMe: isMe,
                            widget: widget,
                            message: message,
                          ),
                        if (showDateHeader)
                          Container(
                            margin: EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              children: [
                                Expanded(child: Divider()),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    formatDateHeader(message.timestamp),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(
                                        context,
                                      ).textTheme.bodySmall?.color,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider()),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.only(top: 5, right: 10, left: 10, bottom: 15),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.background,
              boxShadow: [
                BoxShadow(
                  blurRadius: 4,
                  spreadRadius: 1,
                  offset: Offset(0, -1),
                  color: Theme.of(context).shadowColor.withAlpha(40),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _isUploadingImage
                      ? null
                      : () => _showImageOptions(),
                  icon: Icon(
                    Icons.image_rounded,
                    size: 30,
                    color: _isUploadingImage
                        ? Theme.of(context).disabledColor
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    focusNode: _textFieldFocusNode,
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Theme.of(
                        context,
                      ).inputDecorationTheme.fillColor,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    maxLength: null,
                    onSubmitted: (value) => _sendMessage(),
                    onChanged: _handleTextChange,
                    onTap: _handleTextFieldFocus,
                  ),
                ),
                SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: _isUploadingImage ? null : _sendMessage,
                  mini: true,
                  elevation: 0,
                  backgroundColor: Theme.of(context).colorScheme.surface,

                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: _isUploadingImage
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.send,
                            color: Theme.of(context).colorScheme.primary,
                            size: 25,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined),
              title: Text("Take Photo"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_rounded),
              title: Text("Pick from Gallery"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.cancel_rounded),
              title: Text("Cancel"),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        final File imageFile = File(pickedFile.path);
      }
    } catch (e) {
      if (mounted) {
        showAppSnackbar(
          context: context,
          type: SnackbarType.error,
          description: "Failed to pick image: $e",
        );
      }
    }
  }

  Future<void> _showImagePreview(File imageFile) async {
    final TextEditingController captionController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.all(16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              constraints: BoxConstraints(maxHeight: 300),
              child: Image.file(imageFile, fit: BoxFit.contain),
            ),
            SizedBox(height: 16),
            TextField(
              controller: captionController,
              decoration: InputDecoration(
                hintText: "Add a caption(optional)...",
                border: OutlineInputBorder(),
              ),
              maxLength: 20,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Send"),
          ),
        ],
      ),
    );
    if (result == true) {}
  }

  Future<void> _sendImageMessage(File imageFile, String caption) async {
    setState(() {
      _isUploadingImage = true;
    });
    try {
      final chatService = ref.read(chatServiceProvider);
      final result = await chatService.sendImageWithUpload(
        chatId: widget.chatId,
        imageFile: imageFile,
        caption: caption.isEmpty ? null : caption,
      );
      if (result == 'success') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0.0,
              duration: Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        if (mounted) {
          showAppSnackbar(
            context: context,
            type: SnackbarType.error,
            description:
                "Failed to send image message due to $result. Please try again.",
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showAppSnackbar(
          context: context,
          type: SnackbarType.error,
          description:
              "Failed to send image message due to $e. Please try again.",
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }
}
