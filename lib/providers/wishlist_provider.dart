// lib/providers/wishlist_provider.dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class WishlistProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  bool _disposed = false;
  String? _userId;
  
  List<Map<String, dynamic>> get items => _items;
  bool get isLoading => _isLoading;
  int get count => _items.length;
  
  void setUserId(String userId) {
    _userId = userId;
    loadWishlist();
  }
  
  Future<void> loadWishlist() async {
    if (_disposed || _userId == null) return;
    _isLoading = true;
    _safeNotify();
    
    try {
      _items = await DatabaseHelper.instance.getWishlistItems(_userId!);
    } catch (e) {
      print('Error loading wishlist: $e');
    }
    
    if (!_disposed) {
      _isLoading = false;
      _safeNotify();
    }
  }
  
  Future<bool> addToWishlist(Map<String, dynamic> product) async {
    if (_disposed || _userId == null) return false;
    
    try {
      // Check if already exists
      final exists = await DatabaseHelper.instance.isInWishlist(_userId!, product['id']);
      if (exists) return false;
      
      final wishlistItem = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': _userId,
        'product_id': product['id'],
        'name': product['name'],
        'price': product['price'],
        'image_url': product['image_url'] ?? product['image'] ?? '',
        'category': product['category'] ?? '',
        'created_at': DateTime.now().toIso8601String(),
      };
      
      await DatabaseHelper.instance.addToWishlist(wishlistItem);
      _items.insert(0, wishlistItem);
      _safeNotify();
      return true;
    } catch (e) {
      print('Error adding to wishlist: $e');
      return false;
    }
  }
  
  Future<void> removeFromWishlist(String productId) async {
    if (_disposed || _userId == null) return;
    
    try {
      await DatabaseHelper.instance.removeFromWishlist(_userId!, productId);
      _items.removeWhere((item) => item['product_id'] == productId);
      _safeNotify();
    } catch (e) {
      print('Error removing from wishlist: $e');
    }
  }
  
  Future<void> moveToCart(Map<String, dynamic> wishlistItem, Function(Map<String, dynamic>) addToCart) async {
    if (_disposed) return;
    
    // Create product object from wishlist item
    final product = {
      'id': wishlistItem['product_id'],
      'name': wishlistItem['name'],
      'price': wishlistItem['price'],
      'image_url': wishlistItem['image_url'],
      'category': wishlistItem['category'],
    };
    
    // Add to cart
    addToCart(product);
    
    // Remove from wishlist
    await removeFromWishlist(wishlistItem['product_id']);
  }
  
  Future<void> clearWishlist() async {
    if (_disposed || _userId == null) return;
    
    try {
      // Delete all wishlist items for this user
      for (var item in _items) {
        await DatabaseHelper.instance.removeFromWishlist(_userId!, item['product_id']);
      }
      _items.clear();
      _safeNotify();
    } catch (e) {
      print('Error clearing wishlist: $e');
    }
  }
  
  bool isInWishlist(String productId) {
    return _items.any((item) => item['product_id'] == productId);
  }
  
  void _safeNotify() {
    if (!_disposed && hasListeners) {
      try { notifyListeners(); } catch (e) {}
    }
  }
  
  @override
  void dispose() {
    _disposed = true;
    _items.clear();
    super.dispose();
  }
}