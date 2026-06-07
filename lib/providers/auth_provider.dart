// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _currentUser;
  bool _isLoading = false;
  bool _disposed = false;

  Map<String, dynamic>? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;
  bool get isOwner => _currentUser?['role'] == 'owner';
  bool get isCustomer => _currentUser?['role'] == 'customer';
  String get userId => _currentUser?['id'] ?? '';

  Future<bool> register(Map<String, dynamic> userData, {Map<String, dynamic>? shopData}) async {
    if (_disposed) return false;
    _setLoading(true);
    
    try {
      // Check if user already exists
      final existing = await DatabaseHelper.instance.getUserByEmail(userData['email']);
      if (existing != null) {
        _setLoading(false);
        return false;
      }
      
      // Create new user
      final userId = DateTime.now().millisecondsSinceEpoch.toString();
      userData['id'] = userId;
      userData['created_at'] = DateTime.now().toIso8601String();
      
      await DatabaseHelper.instance.insertUser(userData);
      _currentUser = userData;
      
      // Save to SharedPreferences for persistent login
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', userId);
      await prefs.setString('user_email', userData['email']);
      await prefs.setString('user_name', userData['full_name']);
      await prefs.setString('user_role', userData['role']);
      await prefs.setBool('is_logged_in', true);
      
      // Save shop data separately for owners
      if (userData['role'] == 'owner' && shopData != null) {
        final shopProfile = {
          'id': userId,
          'shop_name': shopData['shop_name'] ?? 'My Store',
          'description': shopData['shop_description'] ?? '',
          'address': shopData['shop_address'] ?? '',
          'phone': userData['phone_number'] ?? '',
          'email': userData['email'],
          'is_open': 1,
          'rating': 0,
          'total_reviews': 0,
          'total_followers': 0,
          'updated_at': DateTime.now().toIso8601String(),
        };
        await DatabaseHelper.instance.insertOrUpdateShopProfile(shopProfile);
      }
      
      _setLoading(false);
      _safeNotify();
      return true;
    } catch (e) {
      print('Register error: $e');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    if (_disposed) return false;
    _setLoading(true);
    
    try {
      final user = await DatabaseHelper.instance.getUserByEmail(email);
      
      if (user != null && user['password'] == password) {
        _currentUser = user;
        
        // Save to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_id', user['id']);
        await prefs.setString('user_email', user['email']);
        await prefs.setString('user_name', user['full_name']);
        await prefs.setString('user_role', user['role']);
        await prefs.setBool('is_logged_in', true);
        
        _setLoading(false);
        _safeNotify();
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      print('Login error: $e');
      _setLoading(false);
      return false;
    }
  }

  Future<void> logout() async {
    if (_disposed) return;
    
    // Clear SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
    await prefs.remove('user_role');
    await prefs.setBool('is_logged_in', false);
    
    _currentUser = null;
    _safeNotify();
  }
  
  Future<void> loadStoredUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      
      if (isLoggedIn) {
        final userId = prefs.getString('user_id');
        if (userId != null) {
          final user = await DatabaseHelper.instance.getUserById(userId);
          if (user != null) {
            _currentUser = user;
            _safeNotify();
          }
        }
      }
    } catch (e) {
      print('Load stored user error: $e');
    }
  }

  void _setLoading(bool loading) {
    if (_disposed) return;
    _isLoading = loading;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed && hasListeners) {
      try { notifyListeners(); } catch (e) {}
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _currentUser = null;
    super.dispose();
  }

  Future updateProfile(Map<String, String> map) async {}

  Future changePassword(String text, String text2) async {}
}