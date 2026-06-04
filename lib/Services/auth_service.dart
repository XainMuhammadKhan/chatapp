import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

// Using google_sign_in for native Google account picker and then exchange tokens with Firebase
class AuthMethod {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Use the package singleton API (initialize/authenticate) from google_sign_in
  Future<String> signUpUser({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      if (email.isEmpty || password.isEmpty || name.isEmpty) {
        return "Please enter all fields";
      }
      UserCredential cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Update user profile
      await cred.user!.updateDisplayName(name);
      // FIXED: Store user data with consistent field names
      await _firestore.collection("users").doc(cred.user!.uid).set({
        "uid": cred.user!.uid,
        "name": name,
        "email": email,
        // use consistent `photoUrl` key
        "photoUrl": null,
        "isOnline": false, // Set to true when user signs up
        "provider": "email",
        'lastSeen': FieldValue.serverTimestamp(),
        "createdAt": FieldValue.serverTimestamp(),
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // Login with online status update
  Future<String> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      if (email.isEmpty || password.isEmpty) {
        return "Please enter all fields";
      }
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      // Update online status after login
      if (_auth.currentUser != null) {
        await _firestore.collection('users').doc(_auth.currentUser!.uid).update(
          {'isOnline': true, 'lastSeen': FieldValue.serverTimestamp()},
        );
      }
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  //Logout with online status update
  Future<void> signOut() async {
    if (_auth.currentUser != null) {
      // Set offline before signing out
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'isOnline': false,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    }
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  // Sign in with Google and create Firestore profile if new
  Future<String> signInWithGoogle() async {
    try {
        // Run interactive auth flow (GoogleSignIn singleton initialized at app start)
        final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final GoogleSignInAuthentication googleAuth = account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCred = await _auth.signInWithCredential(
        credential,
      );

      final user = userCred.user;
      if (user == null) return 'Failed to sign in with Google';

      // If new user, write record
      final isNew = userCred.additionalUserInfo?.isNewUser ?? false;
      if (isNew) {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': user.displayName ?? '',
          'email': user.email ?? '',
          // use consistent `photoUrl` key
          'photoUrl': user.photoURL,
          'isOnline': true,
          'provider': 'google',
          'lastSeen': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Update online status
        await _firestore.collection('users').doc(user.uid).update({
          'isOnline': true,
          'lastSeen': FieldValue.serverTimestamp(),
        });
      }

      return 'success';
    } on FirebaseAuthException catch (e, st) {
      // Log detailed FirebaseAuthException for debugging
      print('FirebaseAuthException during Google sign-in: code=${e.code}, message=${e.message}');
      print(st);
      return 'FirebaseAuthException: ${e.code} - ${e.message}';
    } catch (e, st) {
      // Generic error
      print('Exception during Google sign-in: $e');
      print(st);
      return e.toString();
    }
  }
}

final authMethodProvider = Provider<AuthMethod>((ref) {
  return AuthMethod();
});
