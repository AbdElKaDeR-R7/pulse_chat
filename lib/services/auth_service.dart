import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (doc.exists && doc.data() != null) {
      await _firestore.collection('users').doc(user.uid).update({
        'isOnline': true,
      });
      return AppUser.fromMap(user.uid, doc.data()!);
    }
    final fallback = AppUser(
      id: user.uid,
      displayName: user.displayName ?? email.split('@').first,
      email: user.email ?? email.trim(),
      avatarInitials: (user.displayName ?? email).substring(0, 1).toUpperCase(),
      isOnline: true,
    );
    await _firestore.collection('users').doc(user.uid).set(fallback.toMap());
    return fallback;
  }

  Future<AppUser> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(displayName.trim());

    final appUser = AppUser(
      id: user.uid,
      displayName: displayName.trim(),
      email: email.trim(),
      avatarInitials: _initials(displayName),
      isOnline: true,
    );
    await _firestore.collection('users').doc(user.uid).set(appUser.toMap());
    return appUser;
  }

  Future<void> signOut(String? userId) async {
    if (userId != null) {
      try {
        await _firestore.collection('users').doc(userId).update({
          'isOnline': false,
        });
      } catch (_) {
        // Ignore network errors while signing out.
      }
    }
    await _auth.signOut();
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
