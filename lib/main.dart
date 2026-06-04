import 'package:chatapp/ViewModel/provider.dart';
import 'package:chatapp/secret/secret.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';
import 'firebase_options.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'utils/images.dart';
import 'utils/colors.dart';
import 'ViewModel/theme_provider.dart';

final navigatorKey = GlobalKey<NavigatorState>();

String? _zegoInitializedForUser;

Future<void> _ensureZegoInitializedForUser(
  String userId,
  String userName,
) async {
  if (_zegoInitializedForUser == userId) return;
  try {
    ZegoUIKitPrebuiltCallInvitationService().setNavigatorKey(navigatorKey);
    await ZegoUIKitPrebuiltCallInvitationService().init(
      appID: ZegoConfig.appID,
      appSign: ZegoConfig.appSign,
      userID: userId,
      userName: userName,
      plugins: [ZegoUIKitSignalingPlugin()],
      invitationEvents: ZegoUIKitPrebuiltCallInvitationEvents(),
    );
    _zegoInitializedForUser = userId;
    // ignore: avoid_print
    print('Zego initialized for user: $userId');
  } catch (e) {
    // ignore: avoid_print
    print('Zego initialization error: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await requestPermission();
  // Initialize Firebase before accessing FirebaseAuth.instance
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Initialize GoogleSignIn singleton once per app lifecycle (required by google_sign_in 7.x)
  try {
    await GoogleSignIn.instance.initialize();
  } catch (e) {
    // ignore: avoid_print
    print('GoogleSignIn initialize error: $e');
  }
  runApp(ProviderScope(child: MyApp(navigatorKey: navigatorKey)));
}

Future<void> requestPermission() async {
  await [
    Permission.camera,
    Permission.microphone,
    Permission.notification,
  ].request();
}

class MyApp extends ConsumerWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  const MyApp({super.key, required this.navigatorKey});

  Future<FirebaseApp> _initialize() async {
    // Firebase is initialized in main(); return the default app.
    return Future.value(Firebase.app());
  }

  Widget _buildSplash(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final splashDim = (size.width * 0.45).clamp(160.0, 260.0) as double;
    return Container(
      color: AppColors.backgroundLight,
      child: Center(
        child: SizedBox(
          width: splashDim,
          height: splashDim,
          child: Image.asset(Images.splash, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Chat App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: FutureBuilder<FirebaseApp>(
        future: _initialize(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _buildSplash(context);
          }

          // Firebase initialized — use Riverpod authStateProvider
          final authAsync = ref.watch(authStateProvider);
          return authAsync.when(
            data: (user) {
              if (user != null) {
                // Initialize Zego for the authenticated user (non-blocking)
                _ensureZegoInitializedForUser(
                  user.uid,
                  user.displayName ?? 'Guest',
                );
                return const HomeScreen();
              }
              return const LoginScreen();
            },
            loading: () =>
                Scaffold(body: Center(child: CircularProgressIndicator())),
            error: (e, st) => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error,
                      size: 64,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text('Error: $e', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(authStateProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
