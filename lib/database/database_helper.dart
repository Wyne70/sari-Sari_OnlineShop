// lib/database/database_helper.dart (COMPLETE WITH addReview METHOD)
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

// Order status constants (No Flutter dependency)
class OrderStatus {
  static const String pending = 'pending';
  static const String accepted = 'accepted';
  static const String preparing = 'preparing';
  static const String packed = 'packed';
  static const String outForDelivery = 'out_for_delivery';
  static const String delivered = 'delivered';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
  static const String returned = 'returned';
  static const String refunded = 'refunded';
  
  static List<String> get allStatuses => [
    pending, accepted, preparing, packed, outForDelivery, 
    delivered, completed, cancelled, returned, refunded
  ];
  
  static List<String> get ownerStatuses => [
    pending, accepted, preparing, packed, outForDelivery, delivered
  ];
  
  static List<String> get customerStatuses => [
    pending, accepted, preparing, packed, outForDelivery, delivered, completed
  ];
  
  static String getDisplayName(String status) {
    switch (status) {
      case pending: return 'Pending';
      case accepted: return 'Accepted';
      case preparing: return 'Preparing';
      case packed: return 'Packed';
      case outForDelivery: return 'Out for Delivery';
      case delivered: return 'Delivered';
      case completed: return 'Completed';
      case cancelled: return 'Cancelled';
      case returned: return 'Returned';
      case refunded: return 'Refunded';
      default: return status;
    }
  }
  
  static String getColorHex(String status) {
    switch (status) {
      case pending: return '#FF9800';
      case accepted: return '#2196F3';
      case preparing: return '#9C27B0';
      case packed: return '#00BCD4';
      case outForDelivery: return '#3F51B5';
      case delivered: return '#4CAF50';
      case completed: return '#8BC34A';
      case cancelled: return '#F44336';
      case returned: return '#795548';
      case refunded: return '#009688';
      default: return '#9E9E9E';
    }
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  DatabaseHelper._init() {
    if (!kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }
  
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sari_sari.db');
    return _database!;
  }
  
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    
    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }
  
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    print('🔄 Upgrading database from version $oldVersion to $newVersion');
    if (oldVersion < 2) {
      await _createNewTables(db);
      await _migrateToVersion2(db);
    }
    if (oldVersion < 3) {
      await _migrateToVersion3(db);
    }
    if (oldVersion < 4) {
      await _createOwnerTables(db);
    }
    if (oldVersion < 5) {
      await _updateOrderStatuses(db);
    }
    print('✅ Database upgrade completed');
  }
  
  Future<void> _updateOrderStatuses(Database db) async {
    try {
      await db.execute('''
        UPDATE orders 
        SET status = 'pending' 
        WHERE status = 'Processing' OR status = 'processing'
      ''');
      
      await db.execute('''
        UPDATE orders 
        SET status = 'delivered' 
        WHERE status = 'Completed' OR status = 'completed'
      ''');
      
      print('✅ Order statuses updated');
    } catch (e) {
      print('Error updating order statuses: $e');
    }
  }
  
  Future<void> _createOwnerTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS shop_profile(
        id TEXT PRIMARY KEY,
        shop_name TEXT NOT NULL,
        shop_logo TEXT,
        shop_banner TEXT,
        description TEXT,
        address TEXT,
        phone TEXT,
        email TEXT,
        business_hours TEXT,
        latitude REAL,
        longitude REAL,
        is_open INTEGER DEFAULT 1,
        rating REAL DEFAULT 0,
        total_reviews INTEGER DEFAULT 0,
        total_followers INTEGER DEFAULT 0,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS shop_followers(
        id TEXT PRIMARY KEY,
        shop_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_images(
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        image_url TEXT NOT NULL,
        is_primary INTEGER DEFAULT 0,
        display_order INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_tags(
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        tag TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_history(
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        action TEXT NOT NULL,
        old_value TEXT,
        new_value TEXT,
        user_id TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS inventory_history(
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        old_quantity INTEGER,
        new_quantity INTEGER,
        change_type TEXT,
        notes TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS promotions(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        discount_type TEXT,
        discount_value REAL,
        code TEXT,
        start_date TEXT,
        end_date TEXT,
        is_active INTEGER DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS promotion_products(
        id TEXT PRIMARY KEY,
        promotion_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        FOREIGN KEY (promotion_id) REFERENCES promotions(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS review_replies(
        id TEXT PRIMARY KEY,
        review_id TEXT NOT NULL,
        reply TEXT NOT NULL,
        user_id TEXT NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (review_id) REFERENCES reviews(id) ON DELETE CASCADE
      )
    ''');
  }
  
  Future<void> _migrateToVersion2(Database db) async {
    try {
      final columns = await db.rawQuery("PRAGMA table_info(products)");
      final hasShopName = columns.any((col) => col['name'] == 'shop_name');
      if (!hasShopName) {
        await db.execute('ALTER TABLE products ADD COLUMN shop_name TEXT');
      }
    } catch (e) { print('Migration error: $e'); }
  }
  
  Future<void> _migrateToVersion3(Database db) async {
    try {
      final columns = await db.rawQuery("PRAGMA table_info(products)");
      if (!columns.any((col) => col['name'] == 'owner_id')) {
        await db.execute('ALTER TABLE products ADD COLUMN owner_id TEXT');
      }
      if (!columns.any((col) => col['name'] == 'created_by')) {
        await db.execute('ALTER TABLE products ADD COLUMN created_by TEXT');
      }
      if (!columns.any((col) => col['name'] == 'cost')) {
        await db.execute('ALTER TABLE products ADD COLUMN cost REAL DEFAULT 0');
      }
      if (!columns.any((col) => col['name'] == 'sku')) {
        await db.execute('ALTER TABLE products ADD COLUMN sku TEXT');
      }
    } catch (e) { print('Migration error: $e'); }
  }
  
  Future<void> _createNewTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wishlist (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        image_url TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reviews (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        order_id TEXT NOT NULL,
        rating INTEGER NOT NULL,
        comment TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notifications (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        type TEXT NOT NULL,
        is_read INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS delivery_addresses (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        recipient_name TEXT NOT NULL,
        phone_number TEXT NOT NULL,
        address_line1 TEXT NOT NULL,
        address_line2 TEXT,
        city TEXT NOT NULL,
        province TEXT NOT NULL,
        postal_code TEXT,
        is_default INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS payment_methods (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT NOT NULL UNIQUE,
        icon_url TEXT,
        is_active INTEGER DEFAULT 1
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_cart (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER DEFAULT 1,
        image_url TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS order_status_history (
        id TEXT PRIMARY KEY,
        order_id TEXT NOT NULL,
        status TEXT NOT NULL,
        note TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (order_id) REFERENCES orders(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE IF NOT EXISTS chat_messages (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        message TEXT NOT NULL,
        is_from_user INTEGER DEFAULT 1,
        is_read INTEGER DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
  }
  
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        full_name TEXT NOT NULL,
        phone_number TEXT,
        role TEXT NOT NULL,
        profile_image TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE profile(
        key TEXT PRIMARY KEY,
        value TEXT,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE products(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        cost REAL DEFAULT 0,
        stock INTEGER DEFAULT 0,
        category TEXT,
        sku TEXT,
        brand TEXT,
        image_url TEXT,
        status TEXT DEFAULT 'draft',
        shop_name TEXT,
        owner_id TEXT,
        created_by TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE cart(
        id TEXT PRIMARY KEY,
        product_id TEXT,
        name TEXT,
        price REAL,
        quantity INTEGER,
        image_url TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await db.execute('''
      CREATE TABLE orders(
        id TEXT PRIMARY KEY,
        order_number TEXT UNIQUE,
        user_id TEXT,
        total_price REAL,
        status TEXT DEFAULT 'pending',
        shipping_address TEXT,
        payment_method TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE order_items(
        id TEXT PRIMARY KEY,
        order_id TEXT,
        product_id TEXT,
        product_name TEXT,
        quantity INTEGER,
        price REAL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (order_id) REFERENCES orders(id)
      )
    ''');
    
    await db.execute('''
      CREATE TABLE deleted_products(
        id TEXT PRIMARY KEY,
        product_id TEXT,
        name TEXT,
        description TEXT,
        price REAL,
        stock INTEGER,
        category TEXT,
        image_url TEXT,
        status TEXT,
        shop_name TEXT,
        deleted_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');
    
    await _createNewTables(db);
    await _createOwnerTables(db);
    
    await db.insert('payment_methods', {
      'id': '1',
      'name': 'Cash on Delivery',
      'code': 'COD',
      'is_active': 1,
    });
    
    await db.insert('payment_methods', {
      'id': '2',
      'name': 'GCash',
      'code': 'GCASH',
      'is_active': 1,
    });
    
    await db.insert('payment_methods', {
      'id': '3',
      'name': 'Bank Transfer',
      'code': 'BANK_TRANSFER',
      'is_active': 1,
    });
    
    print('✅ Database created successfully');
  }

  // ==================== USER OPERATIONS ====================
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await database;
    final result = await db.query('users', where: 'email = ?', whereArgs: [email]);
    return result.isNotEmpty ? result.first : null;
  }
  
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    final db = await database;
    final result = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    return result.isNotEmpty ? result.first : null;
  }
  
  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.insert('users', user);
  }
  
  Future<int> updateUser(String id, Map<String, dynamic> user) async {
    final db = await database;
    return await db.update('users', user, where: 'id = ?', whereArgs: [id]);
  }
  
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await database;
    return await db.query('users', orderBy: 'created_at DESC');
  }

  // ==================== PRODUCT OPERATIONS ====================
  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;
    return await db.query('products', orderBy: 'created_at DESC');
  }
  
  Future<List<Map<String, dynamic>>> getLiveProducts() async {
    final db = await database;
    return await db.query('products', where: 'status = ?', whereArgs: ['live'], orderBy: 'created_at DESC');
  }
  
  Future<Map<String, dynamic>?> getProduct(String id) async {
    final db = await database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }
  
  Future<int> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.insert('products', product);
  }
  
  Future<int> updateProduct(String id, Map<String, dynamic> product) async {
    final db = await database;
    return await db.update('products', product, where: 'id = ?', whereArgs: [id]);
  }
  
  Future<int> deleteProduct(String id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }
  
  Future<List<Map<String, dynamic>>> getDeletedProducts() async {
    final db = await database;
    return await db.query('deleted_products', orderBy: 'deleted_at DESC');
  }
  
  Future<int> insertDeletedProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.insert('deleted_products', product);
  }
  
  Future<int> deleteDeletedProduct(String productId) async {
    final db = await database;
    return await db.delete('deleted_products', where: 'product_id = ?', whereArgs: [productId]);
  }
  
  // ==================== SHOP METHODS ====================
  Future<List<Map<String, dynamic>>> getProductsByShop(String shopName) async {
    final db = await database;
    return await db.query('products', where: 'shop_name = ? AND status = ?', whereArgs: [shopName, 'live']);
  }
  
  Future<Map<String, dynamic>> getShopInfo(String shopName) async {
    final db = await database;
    final profile = await getAllProfile();
    final products = await db.query('products', where: 'shop_name = ?', whereArgs: [shopName]);
    return {
      'name': shopName,
      'logo': profile['shopLogo'] ?? '',
      'banner': profile['shopBanner'] ?? '',
      'description': profile['shopDescription'] ?? 'Welcome to our store!',
      'address': profile['shopAddress'] ?? 'Store Address Not Set',
      'phone': profile['shopPhone'] ?? 'Contact Not Set',
      'totalProducts': products.length,
      'rating': 4.8,
      'reviewCount': 127,
    };
  }
  
  // ==================== CART OPERATIONS ====================
  Future<List<Map<String, dynamic>>> getCart() async {
    final db = await database;
    return await db.query('cart', orderBy: 'created_at DESC');
  }
  
  Future<List<Map<String, dynamic>>> getUserCart(String userId) async {
    final db = await database;
    return await db.query('user_cart', where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
  }
  
  Future<int> addToCart(Map<String, dynamic> item) async {
    final db = await database;
    return await db.insert('cart', item);
  }
  
  Future<void> addToUserCart(String userId, Map<String, dynamic> cartItem) async {
    final db = await database;
    final existing = await db.query('user_cart', where: 'user_id = ? AND product_id = ?', whereArgs: [userId, cartItem['product_id']]);
    if (existing.isNotEmpty) {
      final newQuantity = (existing.first['quantity'] as int) + (cartItem['quantity'] ?? 1);
      await db.update('user_cart', {'quantity': newQuantity}, where: 'id = ?', whereArgs: [existing.first['id']]);
    } else {
      cartItem['id'] = DateTime.now().millisecondsSinceEpoch.toString();
      cartItem['user_id'] = userId;
      cartItem['created_at'] = DateTime.now().toIso8601String();
      await db.insert('user_cart', cartItem);
    }
  }
  
  Future<int> removeFromCart(String id) async {
    final db = await database;
    return await db.delete('cart', where: 'id = ?', whereArgs: [id]);
  }
  
  Future<int> removeFromCartByProductId(String productId) async {
    final db = await database;
    return await db.delete('cart', where: 'product_id = ?', whereArgs: [productId]);
  }
  
  Future<void> removeFromUserCart(String userId, String productId) async {
    final db = await database;
    await db.delete('user_cart', where: 'user_id = ? AND product_id = ?', whereArgs: [userId, productId]);
  }
  
  Future<int> updateCartQuantity(String id, int quantity) async {
    final db = await database;
    return await db.update('cart', {'quantity': quantity}, where: 'id = ?', whereArgs: [id]);
  }
  
  Future<void> updateUserCartQuantityById(String cartItemId, int quantity) async {
    final db = await database;
    if (quantity <= 0) {
      await db.delete('user_cart', where: 'id = ?', whereArgs: [cartItemId]);
    } else {
      await db.update('user_cart', {'quantity': quantity}, where: 'id = ?', whereArgs: [cartItemId]);
    }
  }
  
  Future<void> clearCart() async {
    final db = await database;
    await db.delete('cart');
  }
  
  Future<void> clearUserCart(String userId) async {
    final db = await database;
    await db.delete('user_cart', where: 'user_id = ?', whereArgs: [userId]);
  }
  
  // ==================== ORDER OPERATIONS ====================
  Future<int> insertOrder(Map<String, dynamic> order) async {
    final db = await database;
    return await db.insert('orders', order);
  }
  
  Future<int> insertOrderItem(Map<String, dynamic> item) async {
    final db = await database;
    return await db.insert('order_items', item);
  }
  
  Future<Map<String, dynamic>?> getOrder(String orderId) async {
    final db = await database;
    final result = await db.query('orders', where: 'id = ?', whereArgs: [orderId]);
    if (result.isNotEmpty) {
      final order = result.first;
      final items = await getOrderItems(orderId);
      order['items'] = items;
      return order;
    }
    return null;
  }
  
  Future<List<Map<String, dynamic>>> getOrders(String userId) async {
    final db = await database;
    final orders = await db.query('orders', where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
    for (var order in orders) {
      final items = await getOrderItems(order['id'] as String);
      order['items'] = items;
    }
    return orders;
  }
  
  Future<List<Map<String, dynamic>>> getAllOrders() async {
    final db = await database;
    final orders = await db.query('orders', orderBy: 'created_at DESC');
    for (var order in orders) {
      final items = await getOrderItems(order['id'] as String);
      order['items'] = items;
    }
    return orders;
  }
  
  Future<List<Map<String, dynamic>>> getOrderItems(String orderId) async {
    final db = await database;
    return await db.query('order_items', where: 'order_id = ?', whereArgs: [orderId]);
  }
  
  Future<int> updateOrderStatus(String orderId, String status) async {
    final db = await database;
    return await db.update('orders', {'status': status}, where: 'id = ?', whereArgs: [orderId]);
  }
  
  Future<int> addOrderStatusHistory(Map<String, dynamic> history) async {
    final db = await database;
    return await db.insert('order_status_history', history);
  }
  
  Future<List<Map<String, dynamic>>> getOrderStatusHistory(String orderId) async {
    final db = await database;
    return await db.query('order_status_history', where: 'order_id = ?', whereArgs: [orderId], orderBy: 'created_at ASC');
  }
  
  // ==================== WISHLIST OPERATIONS ====================
  Future<List<Map<String, dynamic>>> getWishlist(String userId) async {
    final db = await database;
    return await db.query('wishlist', where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
  }
  
  Future<List<Map<String, dynamic>>> getWishlistItems(String userId) async {
    return await getWishlist(userId);
  }
  
  Future<int> addToWishlist(Map<String, dynamic> item) async {
    final db = await database;
    return await db.insert('wishlist', item);
  }
  
  Future<int> removeFromWishlist(String userId, String productId) async {
    final db = await database;
    return await db.delete('wishlist', where: 'user_id = ? AND product_id = ?', whereArgs: [userId, productId]);
  }
  
  Future<bool> isInWishlist(String userId, String productId) async {
    final db = await database;
    final result = await db.query('wishlist', where: 'user_id = ? AND product_id = ?', whereArgs: [userId, productId]);
    return result.isNotEmpty;
  }
  
  // ==================== REVIEWS ====================
  Future<int> addReview(Map<String, dynamic> review) async {
    final db = await database;
    return await db.insert('reviews', review);
  }
  
  // ==================== NOTIFICATION OPERATIONS ====================
  Future<List<Map<String, dynamic>>> getNotifications(String userId) async {
    final db = await database;
    return await db.query('notifications', where: 'user_id = ?', whereArgs: [userId], orderBy: 'created_at DESC');
  }
  
  Future<List<Map<String, dynamic>>> getUnreadNotifications(String userId) async {
    final db = await database;
    return await db.query('notifications', where: 'user_id = ? AND is_read = 0', whereArgs: [userId]);
  }
  
  Future<int> addNotification(Map<String, dynamic> notification) async {
    final db = await database;
    return await db.insert('notifications', notification);
  }
  
  Future<int> markNotificationAsRead(String notificationId) async {
    final db = await database;
    return await db.update('notifications', {'is_read': 1}, where: 'id = ?', whereArgs: [notificationId]);
  }
  
  Future<int> markAllNotificationsAsRead(String userId) async {
    final db = await database;
    return await db.update('notifications', {'is_read': 1}, where: 'user_id = ?', whereArgs: [userId]);
  }
  
  Future<int> deleteNotification(String notificationId) async {
    final db = await database;
    return await db.delete('notifications', where: 'id = ?', whereArgs: [notificationId]);
  }
  
  // ==================== NOTIFICATION BROADCAST ====================
  Future<void> sendBroadcastToAllCustomers(String title, String message, {String type = 'broadcast'}) async {
    final db = await database;
    final customers = await db.query('users', where: 'role = ?', whereArgs: ['customer']);
    for (var customer in customers) {
      final notification = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': customer['id'],
        'title': title,
        'message': message,
        'type': type,
        'is_read': 0,
        'created_at': DateTime.now().toIso8601String(),
      };
      await db.insert('notifications', notification);
    }
    print('📢 Broadcast sent to ${customers.length} customers');
  }
  
  // ==================== DELIVERY ADDRESS OPERATIONS ====================
  Future<Map<String, dynamic>?> getDefaultDeliveryAddress(String userId) async {
    final db = await database;
    final result = await db.query('delivery_addresses', where: 'user_id = ? AND is_default = 1', whereArgs: [userId]);
    return result.isNotEmpty ? result.first : null;
  }
  
  Future<int> addDeliveryAddress(Map<String, dynamic> address) async {
    final db = await database;
    if (address['is_default'] == 1) {
      await db.update('delivery_addresses', {'is_default': 0}, where: 'user_id = ?', whereArgs: [address['user_id']]);
    }
    return await db.insert('delivery_addresses', address);
  }
  
  Future<int> deleteDeliveryAddress(String id) async {
    final db = await database;
    return await db.delete('delivery_addresses', where: 'id = ?', whereArgs: [id]);
  }
  
  // ==================== PROFILE OPERATIONS ====================
  Future<void> saveProfile(String key, String value) async {
    final db = await database;
    await db.insert('profile', {'key': key, 'value': value, 'updated_at': DateTime.now().toIso8601String()}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  
  Future<String?> getProfile(String key) async {
    final db = await database;
    final result = await db.query('profile', where: 'key = ?', whereArgs: [key]);
    return result.isNotEmpty ? result.first['value'] as String? : null;
  }
  
  Future<Map<String, String>> getAllProfile() async {
    final db = await database;
    final result = await db.query('profile');
    final map = <String, String>{};
    for (var row in result) {
      map[row['key'] as String] = row['value'] as String;
    }
    return map;
  }
  
  // ==================== STATS OPERATIONS ====================
  Future<Map<String, dynamic>> getStats() async {
    final products = await getProducts();
    final orders = await getAllOrders();
    final users = await getAllUsers();
    final customers = users.where((u) => u['role'] == 'customer').toList();
    final lowStock = products.where((p) => (p['stock'] ?? 0) < 10 && (p['stock'] ?? 0) > 0).toList();
    
    double totalRevenue = 0;
    for (var order in orders) {
      if (order['status'] == OrderStatus.delivered || order['status'] == OrderStatus.completed) {
        totalRevenue += (order['total_price'] as num?)?.toDouble() ?? 0;
      }
    }
    
    return {
      'totalProducts': products.length,
      'liveProducts': products.where((p) => p['status'] == 'live').length,
      'draftProducts': products.where((p) => p['status'] == 'draft').length,
      'totalOrders': orders.length,
      'pendingOrders': orders.where((o) => o['status'] == OrderStatus.pending).length,
      'completedOrders': orders.where((o) => o['status'] == OrderStatus.delivered || o['status'] == OrderStatus.completed).length,
      'totalRevenue': totalRevenue,
      'totalCustomers': customers.length,
      'lowStockCount': lowStock.length,
    };
  }
  
  // ==================== CHAT OPERATIONS ====================
  Future<int> getUnreadChatCount(String userId) async {
    final db = await database;
    final result = await db.query('chat_messages', where: 'user_id = ? AND is_read = 0 AND is_from_user = 0', whereArgs: [userId]);
    return result.length;
  }
  
  // ==================== SHOP PROFILE OPERATIONS ====================
  Future<Map<String, dynamic>> getShopProfile() async {
    final db = await database;
    final result = await db.query('shop_profile', limit: 1);
    if (result.isEmpty) {
      return {
        'shop_name': 'My Store',
        'description': '',
        'address': '',
        'phone': '',
        'email': '',
        'is_open': 1,
        'rating': 0,
        'total_reviews': 0,
        'total_followers': 0,
      };
    }
    return result.first;
  }
  
  Future<void> insertOrUpdateShopProfile(Map<String, dynamic> profile) async {
    final db = await database;
    await db.insert('shop_profile', profile, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  
  // ==================== PRODUCT IMAGES OPERATIONS ====================
  Future<void> addProductImage(String productId, String imageUrl, {required bool isPrimary}) async {
    final db = await database;
    final images = await getProductImages(productId);
    final displayOrder = images.length;
    
    await db.insert('product_images', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'product_id': productId,
      'image_url': imageUrl,
      'is_primary': isPrimary ? 1 : 0,
      'display_order': displayOrder,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  Future<List<Map<String, dynamic>>> getProductImages(String productId) async {
    final db = await database;
    return await db.query(
      'product_images',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'display_order ASC',
    );
  }
  
  // ==================== PRODUCT TAGS OPERATIONS ====================
  Future<void> addProductTags(String productId, List<String> tags) async {
    final db = await database;
    for (var tag in tags) {
      await db.insert('product_tags', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'product_id': productId,
        'tag': tag,
      });
    }
  }
  
  Future<List<String>> getProductTags(String productId) async {
    final db = await database;
    final result = await db.query('product_tags', where: 'product_id = ?', whereArgs: [productId]);
    return result.map((r) => r['tag'] as String).toList();
  }
  
  // ==================== PRODUCT HISTORY OPERATIONS ====================
  Future<void> addProductHistory(String productId, String action, {String? oldValue, String? newValue}) async {
    final db = await database;
    await db.insert('product_history', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'product_id': productId,
      'action': action,
      'old_value': oldValue,
      'new_value': newValue,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  // ==================== DATABASE UTILITIES ====================
  Future<void> closeDatabase() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}