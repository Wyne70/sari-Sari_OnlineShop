import 'dart:async';


import 'api_service.dart';
import 'offline/database_service.dart';

/// Offline-first sync service.
///
/// Current implementation responsibilities:
/// - When online: fetch authoritative products/orders from backend and cache to sqflite.
/// - When offline: UI continues to use sqflite; mutating actions should be queued
///   by the relevant providers (cart/order). This file focuses on read sync + periodic refresh.
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  Timer? _syncTimer;
  bool _isSyncing = false;
  
  get SharedPreferences => null;

  void startSync({Duration interval = const Duration(minutes: 5)}) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(interval, (_) => syncOnce());
  }

  Future<void> syncOnce() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null || token.isEmpty) return;

      // Sync products from server to local cache.
      final productsResponse = await ApiService.getProducts();
      if (productsResponse['success'] == true) {
        final data = productsResponse['data'];
        if (data is List) {
          // cacheProducts() is synchronous w.r.t. our local state.
          DatabaseService().cacheProducts(
            data.cast<Map<String, dynamic>>(),
          );
        }
      }

      // Sync orders (if backend supports it for this role/user).
      final ordersResponse = await ApiService.getOrders();
      if (ordersResponse['success'] == true && ordersResponse['data'] != null) {
        // TODO: implement DatabaseService.cacheOrders(...) once backend/cart/order models are finalized.
        // For now, we only sync products to ensure realtime browsing correctness.
      }
    } catch (e) {
      // Retry via periodic timer
      // ignore: avoid_print
      print('Sync error: $e');
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> dispose() async {
    _syncTimer?.cancel();
    _syncTimer = null;
  }
}

class getOrders {
}
