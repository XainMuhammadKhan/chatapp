import 'dart:async';

import 'package:chatapp/screens/home_screen.dart';
import 'package:chatapp/wrapper_state/app_state_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthenticationWrapper extends ConsumerStatefulWidget {
  const AuthenticationWrapper({super.key});

  @override
  ConsumerState<AuthenticationWrapper> createState() =>
      _AuthenticationWrapperState();
}

class _AuthenticationWrapperState extends ConsumerState<AuthenticationWrapper> {
  bool _isInitialized = false;
  @override
  void initState() {
    _initializedSession();
    super.initState();
  }

  Future<void> _initializedSession() async {
    try {
      final appManager = ref.read(appStateManagerProvider);
      await Future.any([
        appManager.initializeUserSession(),
        Future.delayed(Duration(seconds: 10),()=>throw TimeoutException("Session Initialization timed out")),
      ]);
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      print("error initializing session: $e");
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text("Setting up your Account..."),
            ],
          ),
        ),
      );
    }
    return const HomeScreen();
  }
}
