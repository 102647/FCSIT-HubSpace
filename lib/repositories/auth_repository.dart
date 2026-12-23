import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

/// Thrown when login fails. [message] is safe to show to the user.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Custom interface (SDS 3.4) so tests can use a fake repository.
abstract class IAuthRepository {
  Future<AppUser> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  });
  Future<AppUser> register({
    required String name,
    required String matricNo,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
}

class AuthRepository implements IAuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = cred.user;
      if (firebaseUser == null) {
        throw AuthException('Login failed. Please try again.');
      }

      // The role comes from Firestore, never from the button the user tapped.
      final doc = await _db.collection('users').doc(firebaseUser.uid).get();
      if (!doc.exists || doc.data() == null) {
        await _auth.signOut();
        throw AuthException(
          'Account profile not found. Please contact the PERTEKMA secretariat.',
        );
      }

      final user = AppUser.fromMap(firebaseUser.uid, doc.data()!);
      if (user.role != expectedRole) {
        await _auth.signOut();
        throw AuthException(
          'This account is not registered as ${expectedRole.label}.',
        );
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    } on FirebaseException catch (e) {
      debugPrint('Profile load failed: ${e.code} - ${e.message}');
      await _auth.signOut();
      throw AuthException('Could not load your profile. Please try again.');
    }
  }

  @override
  Future<AppUser> register({
    required String name,
    required String matricNo,
    required String email,
    required String password,
  }) async {
    UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Register failed: ${e.code} - ${e.message}');
      throw AuthException(_messageFor(e.code));
    }

    final firebaseUser = cred.user;
    if (firebaseUser == null) {
      throw AuthException('Registration failed. Please try again.');
    }

    final cleanName = name.trim();
    final cleanMatric = matricNo.trim().toUpperCase();
    final cleanEmail = email.trim();

    try {
      // Self-registration can only ever create a student account.
      await _db.collection('users').doc(firebaseUser.uid).set({
        'name': cleanName,
        'matricNo': cleanMatric,
        'email': cleanEmail,
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      debugPrint('Profile save failed: ${e.code} - ${e.message}');
      // Avoid leaving a login account without a profile.
      try {
        await firebaseUser.delete();
      } catch (_) {}
      throw AuthException('Could not save your profile. Please try again.');
    }

    return AppUser(
      uid: firebaseUser.uid,
      name: cleanName,
      email: cleanEmail,
      role: UserRole.student,
      matricNo: cleanMatric,
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
