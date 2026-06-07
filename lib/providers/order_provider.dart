import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class OrderProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = false;
  bool _disposed = false;
  
  List<Map<String, dynamic>> get orders => _orders;
  bool get isLoading => _isLoading;
  
  Future<void> loadOrders(String userId) async {
    if (_disposed) return;
    _setLoading(true);
    try {
      _orders = await DatabaseHelper.instance.getOrders(userId);
    } catch (e) {
      print('Load orders error: $e');
    }
    _setLoading(false);
  }
  
  Future<void> loadAllOrders() async {
    if (_disposed) return;
    _setLoading(true);
    try {
      _orders = await DatabaseHelper.instance.getAllOrders();
    } catch (e) {
      print('Load all orders error: $e');
    }
    _setLoading(false);
  }
  
  Future<bool> updateOrderStatus(String orderId, String status) async {
    if (_disposed) return false;
    _setLoading(true);
    try {
      final result = await DatabaseHelper.instance.updateOrderStatus(orderId, status);
      if (result > 0) {
        final index = _orders.indexWhere((o) => o['id'] == orderId);
        if (index != -1) {
          _orders[index]['status'] = status;
        }
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      print('Update order status error: $e');
      _setLoading(false);
      return false;
    }
  }
  
  Future<bool> cancelOrder(String orderId) async {
    return await updateOrderStatus(orderId, 'cancelled');
  }
  
  void _setLoading(bool loading) {
    if (_disposed) return;
    _isLoading = loading;
    notifyListeners();
  }
  
  @override
  void dispose() {
    _disposed = true;
    _orders.clear();
    super.dispose();
  }
}