import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_auth_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  late FirebaseAuthAPI authService;
  late Stream<User?> uStream;
  bool _hasSeenOnboarding;

  bool get hasSeenOnboarding => _hasSeenOnboarding;

  Stream<List<UserModel>>? _leaderboardStream;
  Stream<List<UserModel>>? get leaderboardStream => _leaderboardStream;

  void fetchLeaderboard() {
    _leaderboardStream = authService.getLeaderboard();
    notifyListeners();
  }

  AuthProvider({bool hasSeenOnboarding = false})
    : _hasSeenOnboarding = hasSeenOnboarding {
    authService = FirebaseAuthAPI();
    uStream = authService.getUser();
  }

  Stream<User?> get userStream => uStream;

  Future<void> setHasSeenOnboarding(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', value);
    _hasSeenOnboarding = value;
    notifyListeners();
  }

  void fetchAuthentication() {
    uStream = authService.getUser();
    notifyListeners();
  }

  Future<String?> signUp(
    String email,
    String password,
    String username,
    int range,
    List<String> preferences,
    double? latitude,
    double? longitude,
    bool isVerified,
  ) async {
    String? error = await authService.signUp(
      email,
      password,
      username,
      range,
      preferences,
      latitude,
      longitude,
      isVerified,
    );
    notifyListeners();
    return error;
  }

  Future<String?> signIn(String email, String password) async {
    String? error = await authService.signIn(email, password);
    notifyListeners();
    return error;
  }

  Future<void> signOut() async {
    await authService.signOut();
    notifyListeners();
  }

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Future<Map<String, dynamic>?> fetchCurrentUserInfo() async {
    return await authService.getCurrentUserInfo(
      FirebaseAuth.instance.currentUser!.uid,
    );
  }

  final Map<String, String> _usernameCache = {};

  Future<String?> getUsername(String uid) async {
    if (_usernameCache.containsKey(uid)) return _usernameCache[uid];
    final username = await authService.getUsername(uid);
    if (username != null) _usernameCache[uid] = username;
    return username;
  }

  Future<String?> updateProfile(Map<String, dynamic> data) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 'User not logged in';
    final error = await authService.updateUserProfile(uid, data);
    notifyListeners();
    return error;
  }
}
