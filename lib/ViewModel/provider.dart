import 'dart:async';

import 'package:chatapp/Models/chat_model.dart';
import 'package:chatapp/Models/message_request_model.dart';
import 'package:chatapp/Models/user_model.dart';
import 'package:chatapp/Services/chat_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final chatServiceProvider = Provider<ChatService>((ref) => ChatService());

class UserNotifier extends StateNotifier<AsyncValue<List<UserModel>>> {
  final ChatService _chatService;
  StreamSubscription<List<UserModel>>? _subscription;
  UserNotifier(this._chatService) : super(AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _subscription?.cancel();
    _subscription = _chatService.getAllUsers().listen(
      (users) => state = AsyncValue.data(users),
      onError: (error, StackTrace stack) =>
          state = AsyncValue.error(error, stack),
    );
  }

  void refresh() => _init();
  @override
  void dispose() {
    // TODO: implement dispose
    _subscription?.cancel();
    super.dispose();
  }
}

final userProvider =
    StateNotifierProvider<UserNotifier, AsyncValue<List<UserModel>>>((ref) {
      final chatService = ref.watch(chatServiceProvider);
      return UserNotifier(chatService);
    });

class RequestNotifier
    extends StateNotifier<AsyncValue<List<MessageRequestModel>>> {
  final ChatService _chatService;
  StreamSubscription<List<MessageRequestModel>>? _subscription;
  RequestNotifier(this._chatService) : super(AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _subscription?.cancel();
    _subscription = _chatService.getPendingRequests().listen(
      (requests) => state = AsyncValue.data(requests),
      onError: (error, stack) => state = AsyncValue.error(error, stack),
    );
  }

  Future<void> acceptRequest(String requestId, String senderId) async {
    await _chatService.acceptMessageRequest(requestId, senderId);
  }

  Future<void> rejectRequest(String requestId) async {
    await _chatService.rejectMessageRequest(requestId);
  }

  void refresh() => _init();
  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final requestProvider =
    StateNotifierProvider<
      RequestNotifier,
      AsyncValue<List<MessageRequestModel>>
    >((ref) {
      final chatService = ref.watch(chatServiceProvider);
      return RequestNotifier(chatService);
    });

final autoRefreshUserProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) {
    next.whenData((user) {
      if (user != null) {
        Future.delayed(Duration(milliseconds: 500), () {
          ref.read(userProvider.notifier).refresh();
          ref.read(requestProvider.notifier).refresh();
        });
      }
    });
  });
});

class ChatsNotifier extends StateNotifier<AsyncValue<List<ChatModel>>> {
  final ChatService _chatService;
  StreamSubscription<List<ChatModel>>? _subscription;
  Timer? _fallbackTimer;
  ChatsNotifier(this._chatService) : super(AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _subscription?.cancel();
    try {
      // Debug log: starting chats subscription
      print('ChatsNotifier: subscribing to user chats stream');
      _subscription = _chatService.getUserChats().listen(
        (chats) {
          if (!mounted) return;
          print('ChatsNotifier: received ${chats.length} chats');
          state = AsyncValue.data(chats);
        },
        onError: (error, stack) {
          if (!mounted) return;
          print('ChatsNotifier: stream error: $error');
          // Surface error but also keep a fallback empty list so UI can render
          state = AsyncValue.error(error, stack);
        },
      );
      // Fallback: if no data or error within 5s, set empty list to avoid stuck loading
      _fallbackTimer?.cancel();
      _fallbackTimer = Timer(Duration(seconds: 5), () {
        if (!mounted) return;
        if (state is AsyncLoading) {
          print(
            'ChatsNotifier: fallback - no data after 5s, setting empty list',
          );
          state = AsyncValue.data([]);
        }
      });
    } catch (e, st) {
      print('ChatsNotifier: subscription failed: $e');
      state = AsyncValue.error(e, st);
    }
  }

  void refresh() => _init();
  @override
  void dispose() {
    _subscription?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }
}

final chatsProvider =
    StateNotifierProvider<ChatsNotifier, AsyncValue<List<ChatModel>>>((ref) {
      final chatService = ref.watch(chatServiceProvider);
      return ChatsNotifier(chatService);
    });

final searchQueryProvider = StateProvider<String>((ref) => '');

final filteredUsersProvider = Provider<AsyncValue<List<UserModel>>>((ref) {
  final usersAsync = ref.watch(userProvider);
  final searchQuery = ref.watch(searchQueryProvider);
  return usersAsync.when(
    data: (users) {
      if (searchQuery.isEmpty) return AsyncValue.data(users);
      return AsyncValue.data(
        users
            .where(
              (u) =>
                  u.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  u.email.toLowerCase().contains(searchQuery.toLowerCase()),
            )
            .toList(),
      );
    },
    error: (error, stackTrace) => AsyncValue.error(error, stackTrace),
    loading: () => AsyncValue.loading(),
  );
});

class TypingNotifier extends StateNotifier<Map<String, bool>> {
  final ChatService _chatService;
  final String chatId;
  StreamSubscription<Map<String, bool>>? _subscription;
  TypingNotifier(this._chatService, this.chatId) : super({}) {
    _listenToTypingStatus();
  }

  void _listenToTypingStatus() {
    _subscription?.cancel();
    _subscription = _chatService
        .getTypingStatus(chatId)
        .listen(
          (typingData) => state = Map<String, bool>.from(typingData),
          onError: (error) => state = {},
        );
  }

  Future<void> setTyping(bool isTyping) async {
    await _chatService.setTypingStatus(chatId, isTyping);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final typingProvider =
    StateNotifierProvider.family<TypingNotifier, Map<String, bool>, String>((
      ref,
      chatId,
    ) {
      final service = ref.watch(chatServiceProvider);
      return TypingNotifier(service, chatId);
    });
