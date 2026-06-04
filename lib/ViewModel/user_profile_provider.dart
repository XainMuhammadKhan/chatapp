import 'dart:async';
import 'dart:io';

import 'package:chatapp/Models/user_profile_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class ProfileNotifier extends StateNotifier<ProfileState> {
  late final StreamSubscription _authSubscription;

  ProfileNotifier() : super(ProfileState(isLoading: true)) {
    _listenToAuthChanges();
    // If a user is already signed in when the provider is created, load data once.
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      // debug log
      // ignore: avoid_print
      print(
        'ProfileNotifier: found existing user ${currentUser.uid}, loading data.',
      );
      loadUserData();
    } else {
      // ignore: avoid_print
      print('ProfileNotifier: no current user at creation time.');
    }
  }

  void _listenToAuthChanges() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      // debug logs for auth events
      // ignore: avoid_print
      print('ProfileNotifier: authStateChanges event, user=${user?.uid}');
      if (user != null) {
        if (state.userId != user.uid) {
          loadUserData();
        }
      } else {
        state = ProfileState(isLoading: false);
      }
    });
  }

  Future<void> loadUserData({User? user}) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      state = ProfileState(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      // debug: show whether document exists and its data
      // ignore: avoid_print
      print(
        'ProfileNotifier: fetched user doc exists=${doc.exists}, data=${doc.data()}',
      );
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final photoUrl =
            (data['photoUrl'] as String?) ?? (data['photoURL'] as String?);
        final name =
            (data['name'] as String?) ??
            (data['displayName'] as String?) ??
            '--';
        final email =
            (data['email'] as String?) ?? (data['emailAddress'] as String?);
        DateTime? createdAt;
        final createdVal = data['createdAt'] ?? data['created_at'];
        if (createdVal is Timestamp) {
          createdAt = createdVal.toDate();
        } else if (createdVal is DateTime) {
          createdAt = createdVal;
        }

        state = ProfileState(
          photoUrl: photoUrl,
          name: name,
          email: email,
          createdAt: createdAt,
          userId: currentUser.uid,
          isLoading: false,
        );
      } else {
        state = ProfileState(userId: currentUser.uid, isLoading: false);
      }
    } catch (e) {
      // debug: log the exception
      // ignore: avoid_print
      print('ProfileNotifier: error loading user data: $e');
      state = ProfileState(userId: currentUser.uid, isLoading: false);
    }
  }

  void refresh() {
    loadUserData();
  }

  Future<bool> updateProfilePicture() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Future.value(false);
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return Future.value(false);
    state = state.copyWith(isUploading: true);

    File file = File(pickedFile.path);
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child("profile_pictures")
          .child("${user.uid}.jpg");
      await storageRef.putFile(file);
      final newUrl = await storageRef.getDownloadURL();
      await FirebaseFirestore.instance.collection("users").doc(user.uid).update(
        {"photoUrl": newUrl},
      );
      state = state.copyWith(photoUrl: newUrl, isUploading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isUploading: false);
      return false;
    }
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((
  ref,
) {
  return ProfileNotifier();
});
