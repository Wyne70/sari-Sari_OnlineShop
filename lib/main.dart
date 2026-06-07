// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/wishlist_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/owner_register_screen.dart';
import 'screens/customer/customer_dashboard.dart';
import 'screens/owner/owner_dashboard.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/customer/orders_screen.dart';
import 'screens/customer/profile_screen.dart';
import 'screens/customer/wishlist_screen.dart';
import 'screens/customer/notifications_screen.dart';
import 'screens/customer/pabili_portal_screen.dart';
import 'screens/customer/categories_screen.dart';
import 'screens/customer/product_detail_screen.dart';
import 'screens/customer/chat_screen.dart';
import 'screens/customer/settings_screen.dart';
import 'screens/customer/shop_profile_screen.dart';
import 'theme/dark_theme.dart';
import 'database/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database
  await DatabaseHelper.instance.database;
  
  // Run migrations
  await _runMigrations();
  
  runApp(const MyApp());
}

Future<void> _runMigrations() async {
  try {
    final db = await DatabaseHelper.instance.database;
    print('✅ Database initialized successfully');
  } catch (e) {
    print('❌ Database initialization error: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()..loadCart()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
      ],
      child: MaterialApp(
        title: 'SariSari Store',
        theme: DarkTheme.theme,
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          // Authentication Routes
          '/': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/owner-register': (context) => const OwnerRegisterScreen(),
          
          // Dashboard Routes
          '/customer-dashboard': (context) => const CustomerDashboard(),
          '/owner-dashboard': (context) => const OwnerDashboard(),
          
          // Customer Routes
          '/cart': (context) => const CartScreen(),
          '/orders': (context) => const OrdersScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/wishlist': (context) => const WishlistScreen(),
          '/notifications': (context) => const NotificationsScreen(),
          '/pabili': (context) => const PabiliPortalScreen(),
          '/categories': (context) => const CategoriesScreen(),
          '/chat': (context) => const ChatScreen(),
          '/settings': (context) => const SettingsScreen(),
          
          // Shop Profile Route
          '/shop-profile': (context) => const ShopProfileScreen(shopId: '', shopName: ''),
        },
        onGenerateRoute: (settings) {
          // Handle dynamic routes with arguments
          if (settings.name == '/product-detail') {
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => ProductDetailScreen(
                product: args['product'],
                onCartUpdated: args['onCartUpdated'],
              ),
            );
          }
          
          if (settings.name == '/shop-profile') {
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => ShopProfileScreen(
                shopId: args['shopId'],
                shopName: args['shopName'],
              ),
            );
          }
          
          return null;
        },
      ),
    );
  }
}