import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final bool firebaseReady;

  AppUser? _currentUser;
  bool _isDemoMode = false;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({
    AuthService? authService,
    required this.firebaseReady,
  }) : _authService = authService ?? AuthService();

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isDemoMode => _isDemoMode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (!firebaseReady) {
      _errorMessage =
          'Firebase is not configured yet. Tap "Try Demo Mode" to explore in Chrome, or run flutterfire configure.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      _currentUser =
          await _authService.signIn(email: email, password: password);
      _isDemoMode = false;
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _friendlyAuthError(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Sign-in failed. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (!firebaseReady) {
      _errorMessage =
          'Firebase is not configured yet. Tap "Try Demo Mode" to explore in Chrome, or run flutterfire configure.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      _currentUser = await _authService.signUp(
        displayName: displayName,
        email: email,
        password: password,
      );
      _isDemoMode = false;
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _friendlyAuthError(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Account creation failed. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void enterDemoMode({String displayName = 'Alex Student'}) {
    _isDemoMode = true;
    _errorMessage = null;
    _currentUser = AppUser(
      id: 'demo_user_001',
      displayName:
          displayName.trim().isEmpty ? 'Alex Student' : displayName.trim(),
      email: 'alex.student@anu.demo',
      avatarInitials: 'AS',
      isOnline: true,
      statusText: 'Testing on Chrome Web',
    );
    notifyListeners();
  }

  void updateDisplayName(String newName) {
    final user = _currentUser;
    if (user == null || newName.trim().isEmpty) return;
    final clean = newName.trim();
    final parts = clean.split(RegExp(r'\s+'));
    final initials = parts.length == 1
        ? parts.first[0].toUpperCase()
        : (parts.first[0] + parts.last[0]).toUpperCase();
    _currentUser = AppUser(
      id: user.id,
      displayName: clean,
      email: user.email,
      avatarInitials: initials,
      isOnline: true,
      statusText: user.statusText,
    );
    notifyListeners();
  }

  Future<void> signOut() async {
    final uid = _currentUser?.id;
    if (!_isDemoMode && firebaseReady) {
      await _authService.signOut(uid);
    }
    _currentUser = null;
    _isDemoMode = false;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  String _friendlyAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and retry.';
      default:
        return 'Authentication error ($code).';
    }
  }
}
