// lib/providers/cart_provider.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';

class CartProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _cartItems = [];
  bool _isLoading = false;
  bool _disposed = false;
  String? _currentUserId;

  List<Map<String, dynamic>> get cartItems => _cartItems;
  bool get isLoading => _isLoading;

  double get totalAmount {
    double sum = 0;
    for (var item in _cartItems) {
      sum += (item['price'] as double) * (item['quantity'] as int);
    }
    return sum;
  }

  double get deliveryFee => totalAmount > 500 ? 0 : 50;
  
  double get grandTotal => totalAmount + deliveryFee;
  
  String get formattedTotalAmount {
    final format = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
    return format.format(totalAmount);
  }
  
  String get formattedDeliveryFee {
    if (deliveryFee == 0) return 'Free';
    final format = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
    return format.format(deliveryFee);
  }
  
  String get formattedGrandTotal {
    final format = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
    return format.format(grandTotal);
  }

  int get itemCount {
    return _cartItems.fold(0, (sum, item) => sum + (item['quantity'] as int));
  }

  void setUserId(String userId) {
    _currentUserId = userId;
    loadUserCart(userId);
  }

  Future<void> loadCart() async {
    if (_disposed) return;
    _isLoading = true;
    _safeNotify();
    try {
      _cartItems = await DatabaseHelper.instance.getCart();
    } catch (e) {
      print('Load cart error: $e');
    }
    if (!_disposed) {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> loadUserCart(String userId) async {
    if (_disposed) return;
    _isLoading = true;
    _safeNotify();
    try {
      _cartItems = await DatabaseHelper.instance.getUserCart(userId);
    } catch (e) {
      print('Load user cart error: $e');
    }
    if (!_disposed) {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> addToCart(Map<String, dynamic> product) async {
    if (_disposed) return;
    try {
      final existingIndex = _cartItems.indexWhere(
          (item) => item['product_id'] == product['id']);
      if (existingIndex != -1) {
        final newQty = _cartItems[existingIndex]['quantity'] + 1;
        _cartItems[existingIndex]['quantity'] = newQty;
        if (_currentUserId != null) {
          await DatabaseHelper.instance.updateUserCartQuantityById(
              _cartItems[existingIndex]['id'], newQty);
        } else {
          await DatabaseHelper.instance.updateCartQuantity(
              _cartItems[existingIndex]['id'], newQty);
        }
      } else {
        final cartItem = {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'product_id': product['id'],
          'name': product['name'],
          'price': product['price'],
          'quantity': 1,
          'image_url': product['image_url'] ?? product['image'] ?? '',
          'created_at': DateTime.now().toIso8601String(),
        };
        
        if (_currentUserId != null) {
          cartItem['user_id'] = _currentUserId;
          await DatabaseHelper.instance.addToUserCart(_currentUserId!, cartItem);
        } else {
          await DatabaseHelper.instance.addToCart(cartItem);
        }
        _cartItems.add(cartItem);
      }
      _safeNotify();
    } catch (e) {
      print('Add to cart error: $e');
    }
  }

  Future<void> addToUserCart(String userId, Map<String, dynamic> product) async {
    if (_disposed) return;
    try {
      final existingIndex = _cartItems.indexWhere(
          (item) => item['product_id'] == product['id']);
      if (existingIndex != -1) {
        final newQty = _cartItems[existingIndex]['quantity'] + 1;
        _cartItems[existingIndex]['quantity'] = newQty;
        await DatabaseHelper.instance.updateUserCartQuantityById(
            _cartItems[existingIndex]['id'], newQty);
      } else {
        final cartItem = {
          'product_id': product['id'],
          'name': product['name'],
          'price': product['price'],
          'quantity': 1,
          'image_url': product['image_url'] ?? product['image'] ?? '',
        };
        await DatabaseHelper.instance.addToUserCart(userId, cartItem);
        await loadUserCart(userId);
      }
      _safeNotify();
    } catch (e) {
      print('Add to user cart error: $e');
    }
  }

  Future<void> updateQuantity(String cartItemId, int quantity) async {
    if (_disposed) return;
    final index = _cartItems.indexWhere((item) => item['id'] == cartItemId);
    if (index == -1) return;
    
    if (quantity <= 0) {
      await removeFromCart(cartItemId);
    } else {
      _cartItems[index]['quantity'] = quantity;
      if (_currentUserId != null) {
        await DatabaseHelper.instance.updateUserCartQuantityById(cartItemId, quantity);
      } else {
        await DatabaseHelper.instance.updateCartQuantity(cartItemId, quantity);
      }
      _safeNotify();
    }
  }

  Future<void> updateProductQuantity(String productId, int quantity) async {
    if (_disposed) return;
    final index = _cartItems.indexWhere((item) => item['product_id'] == productId);
    if (index == -1) return;
    
    if (quantity <= 0) {
      await removeFromCartByProductId(productId);
    } else {
      _cartItems[index]['quantity'] = quantity;
      if (_currentUserId != null) {
        await DatabaseHelper.instance.updateUserCartQuantityById(_cartItems[index]['id'], quantity);
      } else {
        await DatabaseHelper.instance.updateCartQuantity(_cartItems[index]['id'], quantity);
      }
      _safeNotify();
    }
  }

  Future<void> removeFromCart(String cartItemId) async {
    if (_disposed) return;
    _cartItems.removeWhere((item) => item['id'] == cartItemId);
    if (_currentUserId != null) {
      await DatabaseHelper.instance.deleteDeliveryAddress(cartItemId);
    } else {
      await DatabaseHelper.instance.removeFromCart(cartItemId);
    }
    _safeNotify();
  }

  Future<void> removeFromCartByProductId(String productId) async {
    if (_disposed) return;
    _cartItems.removeWhere((item) => item['product_id'] == productId);
    if (_currentUserId != null) {
      await DatabaseHelper.instance.removeFromUserCart(_currentUserId!, productId);
    } else {
      await DatabaseHelper.instance.removeFromCartByProductId(productId);
    }
    _safeNotify();
  }

  Future<void> clearCart() async {
    if (_disposed) return;
    _cartItems.clear();
    if (_currentUserId != null) {
      await DatabaseHelper.instance.clearUserCart(_currentUserId!);
    } else {
      await DatabaseHelper.instance.clearCart();
    }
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
    _cartItems.clear();
    super.dispose();
  }
}