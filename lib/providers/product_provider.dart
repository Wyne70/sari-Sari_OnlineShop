// lib/providers/product_provider.dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class ProductProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _deletedProducts = [];
  bool _isLoading = false;
  
  List<Map<String, dynamic>> get products => _products;
  List<Map<String, dynamic>> get liveProducts => _products.where((p) => p['status'] == 'live').toList();
  List<Map<String, dynamic>> get draftProducts => _products.where((p) => p['status'] == 'draft').toList();
  List<Map<String, dynamic>> get deletedProducts => _deletedProducts;
  bool get isLoading => _isLoading;
  
  Future<void> loadProducts() async {
    _setLoading(true);
    _products = await DatabaseHelper.instance.getProducts();
    _deletedProducts = await DatabaseHelper.instance.getDeletedProducts();
    _setLoading(false);
    notifyListeners();
  }
  
  Future<bool> addProduct(Map<String, dynamic> product) async {
    _setLoading(true);
    try {
      product['id'] = DateTime.now().millisecondsSinceEpoch.toString();
      product['created_at'] = DateTime.now().toIso8601String();
      
      final result = await DatabaseHelper.instance.insertProduct(product);
      if (result > 0) {
        await loadProducts();
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }
  
  Future<bool> updateProduct(String id, Map<String, dynamic> product) async {
    _setLoading(true);
    try {
      final result = await DatabaseHelper.instance.updateProduct(id, product);
      if (result > 0) {
        await loadProducts();
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }
  
  Future<bool> deleteProduct(String id, {bool permanent = false}) async {
    _setLoading(true);
    try {
      int result;
      if (permanent) {
        result = await DatabaseHelper.instance.deleteDeletedProduct(id);
      } else {
        final product = _products.firstWhere((p) => p['id'] == id);
        final deletedProduct = {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'product_id': id,
          'name': product['name'],
          'description': product['description'],
          'price': product['price'],
          'stock': product['stock'],
          'category': product['category'],
          'image_url': product['image_url'],
          'status': product['status'],
          'deleted_at': DateTime.now().toIso8601String(),
        };
        
        await DatabaseHelper.instance.insertDeletedProduct(deletedProduct);
        result = await DatabaseHelper.instance.deleteProduct(id);
      }
      
      if (result > 0) {
        await loadProducts();
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }
  
  Future<bool> restoreProduct(String productId) async {
    _setLoading(true);
    try {
      final deletedProduct = _deletedProducts.firstWhere((p) => p['product_id'] == productId);
      final restoredProduct = {
        'id': deletedProduct['product_id'],
        'name': deletedProduct['name'],
        'description': deletedProduct['description'],
        'price': deletedProduct['price'],
        'stock': deletedProduct['stock'],
        'category': deletedProduct['category'],
        'image_url': deletedProduct['image_url'],
        'status': deletedProduct['status'],
        'created_at': DateTime.now().toIso8601String(),
      };
      
      await DatabaseHelper.instance.insertProduct(restoredProduct);
      final result = await DatabaseHelper.instance.deleteDeletedProduct(productId);
      
      if (result > 0) {
        await loadProducts();
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      _setLoading(false);
      return false;
    }
  }
  
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}