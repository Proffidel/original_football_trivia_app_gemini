// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'; // For debugPrint
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _userDisplayName; // Store the display name locally

  // Private constructor
  AuthService._privateConstructor();

  // Singleton instance
  static final AuthService _instance = AuthService._privateConstructor();

  // Factory constructor to return the singleton instance
  factory AuthService() {
    return _instance;
  }

  // Sign in anonymously
  Future<User?> signInAnonymously() async {
    try {
      // Check if a user is already signed in
      if (_auth.currentUser == null) {
        UserCredential result = await _auth.signInAnonymously();
        User? user = result.user;
        debugPrint('Signed in anonymously: ${user?.uid}');
        return user;
      } else {
        debugPrint('Already signed in anonymously: ${_auth.currentUser?.uid}');
        return _auth.currentUser;
      }
    } catch (e) {
      debugPrint('Error signing in anonymously: $e');
      return null;
    }
  }

  // Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // Get user's display name
  String? getDisplayName() {
    return _userDisplayName;
  }

  // Set user's display name and persist it
  Future<void> setDisplayName(String name) async {
    _userDisplayName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('displayName', name);
    // Optionally update Firebase profile if desired, though not strictly needed for anonymous users
    // await _auth.currentUser?.updateDisplayName(name);
    debugPrint('Display name set to: $name');
  }
}
