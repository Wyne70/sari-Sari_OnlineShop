
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../theme/dark_theme.dart';
import 'cart_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';
import 'notifications_screen.dart';
import 'pabili_portal_screen.dart';
import 'product_detail_screen.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _selectedIndex = 0;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'newest';
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  bool _isLoading = true;
  String _userName = '';
  String _storeName = '';
  int _unreadNotifications = 0;
  int _wishlistCount = 0;
  
  final List<String> _categories = ['All', 'Beverages', 'Snacks', 'Noodles', 'Household', 'Canned Goods', 'Personal Care'];
  final currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadData();
    _loadUserData();
    _loadStoreInfo();
    _loadCounts();
    Provider.of<CartProvider>(context, listen: false).loadCart();
  }
  
  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _products = await DatabaseHelper.instance.getLiveProducts();
      _applyFilters();
    } catch (e) {
      print('Error loading products: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }
  
  Future<void> _loadUserData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    setState(() => _userName = user?['full_name']?.split(' ')[0] ?? 'Customer');
  }
  
  Future<void> _loadStoreInfo() async {
    final profileData = await DatabaseHelper.instance.getAllProfile();
    setState(() => _storeName = profileData['shopName'] ?? 'SariSari Store');
  }
  
  Future<void> _loadCounts() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    if (userId != null) {
      final notifications = await DatabaseHelper.instance.getUnreadNotifications(userId);
      final wishlist = await DatabaseHelper.instance.getWishlist(userId);
      if (mounted) {
        setState(() {
          _unreadNotifications = notifications.length;
          _wishlistCount = wishlist.length;
        });
      }
    }
  }
  
  void _applyFilters() {
    var filtered = _products.where((p) {
      final matchesSearch = _searchQuery.isEmpty || 
          p['name'].toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory == 'All' || 
          p['category'] == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
    
    switch (_sortBy) {
      case 'price_low':
        filtered.sort((a, b) => (a['price'] as double).compareTo(b['price'] as double));
        break;
      case 'price_high':
        filtered.sort((a, b) => (b['price'] as double).compareTo(a['price'] as double));
        break;
      case 'newest':
        filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
        break;
    }
    setState(() => _filteredProducts = filtered);
  }
  
  void _addToCart(Map<String, dynamic> product) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    cartProvider.addToCart(product);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product['name']} added to cart'), backgroundColor: DarkTheme.successColor),
    );
  }
  
  void _buyNow(Map<String, dynamic> product) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    cartProvider.clearCart();
    cartProvider.addToCart(product);
    Navigator.pushNamed(context, '/cart');
  }
  
  Future<void> _addToWishlist(Map<String, dynamic> product) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    if (userId == null) return;
    
    final isInWishlist = await DatabaseHelper.instance.isInWishlist(userId, product['id']);
    
    if (!isInWishlist) {
      await DatabaseHelper.instance.addToWishlist({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': userId,
        'product_id': product['id'],
        'name': product['name'],
        'price': product['price'],
        'image_url': product['image_url'],
        'created_at': DateTime.now().toIso8601String(),
      });
      _loadCounts();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to wishlist'), backgroundColor: DarkTheme.primaryColor),
      );
    }
  }
  
  void _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout', style: TextStyle(color: DarkTheme.errorColor))),
        ],
      ),
    );
    if (confirm == true) {
      await Provider.of<AuthProvider>(context, listen: false).logout();
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    
    if (isDesktop) {
      return _buildDesktopLayout(cartProvider);
    } else {
      return _buildMobileLayout(cartProvider);
    }
  }
  
  // ==================== DESKTOP LAYOUT ====================
  Widget _buildDesktopLayout(CartProvider cartProvider) {
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      body: Row(
        children: [
          // Desktop Sidebar
          Container(
            width: 280,
            decoration: BoxDecoration(
              color: DarkTheme.surfaceColor,
              border: Border(right: BorderSide(color: DarkTheme.cardBorder)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 32),
                // Logo
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: DarkTheme.primaryColor, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.store, color: Colors.black, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _storeName,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // User Info
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: DarkTheme.primaryColor.withOpacity(0.2),
                        child: Text(_userName[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            const Text('Customer', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(color: DarkTheme.cardBorder),
                const SizedBox(height: 16),
                // Navigation
                Expanded(
                  child: Column(
                    children: [
                      _buildDesktopNavItem(Icons.home, 'Home', 0),
                      _buildDesktopNavItem(Icons.shopping_cart, 'Cart', 1, badge: cartProvider.itemCount),
                      _buildDesktopNavItem(Icons.favorite_border, 'Wishlist', 2, badge: _wishlistCount),
                      _buildDesktopNavItem(Icons.receipt_long, 'Orders', 3),
                      _buildDesktopNavItem(Icons.notifications, 'Notifications', 4, badge: _unreadNotifications),
                      _buildDesktopNavItem(Icons.person, 'Profile', 5),
                    ],
                  ),
                ),
                const Divider(color: DarkTheme.cardBorder),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildDesktopNavItem(Icons.logout, 'Logout', -1, isLogout: true),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          
          // Main Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(
                    index: _selectedIndex,
                    children: [
                      _buildHomeScreen(),
                      const CartScreen(),
                      const WishlistScreen(),
                      const OrdersScreen(),
                      const NotificationsScreen(),
                      const ProfileScreen(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDesktopNavItem(IconData icon, String label, int index, {int? badge, bool isLogout = false}) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => isLogout ? _logout() : setState(() => _selectedIndex = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? DarkTheme.primaryColor.withOpacity(0.1) : Colors.transparent,
          border: isSelected ? Border.all(color: DarkTheme.primaryColor.withOpacity(0.3)) : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: isLogout ? DarkTheme.errorColor : (isSelected ? DarkTheme.primaryColor : DarkTheme.textSecondary), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isLogout ? DarkTheme.errorColor : (isSelected ? DarkTheme.primaryColor : DarkTheme.textSecondary),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            if (badge != null && badge > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11)),
              ),
            if (isSelected) Icon(Icons.check_circle, color: DarkTheme.primaryColor, size: 16),
          ],
        ),
      ),
    );
  }
  
  // ==================== MOBILE LAYOUT ====================
  Widget _buildMobileLayout(CartProvider cartProvider) {
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_storeName),
        backgroundColor: DarkTheme.surfaceColor,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () => Navigator.pushNamed(context, '/notifications'),
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 8, top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
                    child: Text('$_unreadNotifications', style: const TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                ),
            ],
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () => setState(() => _selectedIndex = 2),
              ),
              if (cartProvider.cartItems.isNotEmpty)
                Positioned(
                  right: 8, top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                    child: Text('${cartProvider.itemCount}', style: const TextStyle(color: Colors.white, fontSize: 9)),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: DarkTheme.surfaceColor,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [DarkTheme.primaryColor, DarkTheme.successColor]),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 40, color: DarkTheme.primaryColor),
                  ),
                  const SizedBox(height: 12),
                  Text(_userName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const Text('Customer', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            _buildMobileDrawerItem(Icons.home, 'Home', 0),
            _buildMobileDrawerItem(Icons.shopping_cart, 'Cart', 2, badge: cartProvider.itemCount),
            _buildMobileDrawerItem(Icons.favorite_border, 'Wishlist', 3, badge: _wishlistCount),
            _buildMobileDrawerItem(Icons.receipt_long, 'Orders', 4),
            _buildMobileDrawerItem(Icons.notifications, 'Notifications', 5, badge: _unreadNotifications),
            _buildMobileDrawerItem(Icons.person, 'Profile', 6),
            const Spacer(),
            const Divider(color: DarkTheme.cardBorder),
            _buildMobileDrawerItem(Icons.logout, 'Logout', -1, isLogout: true),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _selectedIndex,
              children: [
                _buildHomeScreen(),
                const WishlistScreen(),
                const CartScreen(),
                const OrdersScreen(),
                const NotificationsScreen(),
                const ProfileScreen(),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: DarkTheme.primaryColor,
        unselectedItemColor: Colors.grey,
        backgroundColor: DarkTheme.surfaceColor,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'Wishlist'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'Cart'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
  
  Widget _buildMobileDrawerItem(IconData icon, String label, int index, {int? badge, bool isLogout = false}) {
    return ListTile(
      leading: Icon(icon, color: isLogout ? DarkTheme.errorColor : DarkTheme.textSecondary),
      title: Text(label, style: TextStyle(color: isLogout ? DarkTheme.errorColor : DarkTheme.textSecondary)),
      trailing: badge != null && badge > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
              child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11)),
            )
          : null,
      onTap: () {
        Navigator.pop(context);
        if (isLogout) {
          _logout();
        } else {
          setState(() => _selectedIndex = index);
        }
      },
    );
  }
  
  // ==================== HOME SCREEN (Shared between desktop and mobile) ====================
  Widget _buildHomeScreen() {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    
    return Column(
      children: [
        // Welcome Banner
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [DarkTheme.primaryColor.withOpacity(0.2), DarkTheme.successColor.withOpacity(0.1)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome back,', style: TextStyle(color: DarkTheme.textSecondary)),
                    const SizedBox(height: 4),
                    Text('$_userName! 👋', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Ready to shop at $_storeName?', style: TextStyle(color: DarkTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: DarkTheme.primaryColor.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    Text('$_wishlistCount', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: DarkTheme.primaryColor)),
                    const Text('Wishlist', style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              _searchQuery = value;
              _applyFilters();
            },
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _searchQuery = '';
                        _applyFilters();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: DarkTheme.surfaceColor,
            ),
          ),
        ),
        
        // Category Chips
        SizedBox(
          height: 45,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = _selectedCategory == category;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(category, style: TextStyle(fontSize: isDesktop ? 13 : 12)),
                  selected: isSelected,
                  onSelected: (selected) => setState(() {
                    _selectedCategory = selected ? category : 'All';
                    _applyFilters();
                  }),
                  backgroundColor: DarkTheme.surfaceColor,
                  selectedColor: DarkTheme.primaryColor.withOpacity(0.2),
                  checkmarkColor: DarkTheme.primaryColor,
                ),
              );
            },
          ),
        ),
        
        // Sort Option
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Sort by:', style: TextStyle(color: DarkTheme.textSecondary, fontSize: 12)),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _sortBy,
                dropdownColor: DarkTheme.surfaceColor,
                underline: const SizedBox(),
                style: const TextStyle(fontSize: 12),
                items: const [
                  DropdownMenuItem(value: 'newest', child: Text('Newest')),
                  DropdownMenuItem(value: 'price_low', child: Text('Price: Low to High')),
                  DropdownMenuItem(value: 'price_high', child: Text('Price: High to Low')),
                ],
                onChanged: (value) => setState(() {
                  _sortBy = value!;
                  _applyFilters();
                }),
              ),
            ],
          ),
        ),
        
        // Products Grid
        Expanded(
          child: _filteredProducts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory, size: 64, color: DarkTheme.textSecondary),
                      const SizedBox(height: 16),
                      Text('No products found', style: TextStyle(color: DarkTheme.textSecondary)),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isDesktop ? 4 : (MediaQuery.of(context).size.width < 600 ? 2 : 3),
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _filteredProducts.length,
                  itemBuilder: (context, index) => _buildProductCard(_filteredProducts[index]),
                ),
        ),
      ],
    );
  }
  
  Widget _buildProductCard(Map<String, dynamic> product) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final isOutOfStock = (product['stock'] as int) <= 0;
    final isLowStock = (product['stock'] as int) < 10 && (product['stock'] as int) > 0;
    final imageUrl = product['image_url'] ?? '';
    
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product, onCartUpdated: _loadData)),
      ),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: _buildProductImage(imageUrl, height: isDesktop ? 140 : 120),
                ),
                if (isOutOfStock)
                  Container(
                    height: isDesktop ? 140 : 120,
                    width: double.infinity,
                    color: Colors.black54,
                    child: const Center(
                      child: Text('OUT OF STOCK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                    ),
                  ),
                if (isLowStock && !isOutOfStock)
                  Positioned(
                    top: 8, right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
                      child: const Text('Low Stock', style: TextStyle(color: Colors.white, fontSize: 9)),
                    ),
                  ),
                Positioned(
                  top: 8, left: 8,
                  child: GestureDetector(
                    onTap: () => _addToWishlist(product),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: Icon(Icons.favorite_border, size: isDesktop ? 16 : 14, color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'],
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: isDesktop ? 14 : 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product['category'] ?? 'Uncategorized',
                    style: TextStyle(fontSize: isDesktop ? 11 : 10, color: DarkTheme.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currencyFormat.format(product['price']),
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: isDesktop ? 16 : 14, color: DarkTheme.primaryColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stock: ${product['stock']}',
                    style: TextStyle(fontSize: 10, color: isLowStock ? Colors.orange : DarkTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isOutOfStock ? null : () => _addToCart(product),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isOutOfStock ? Colors.grey : DarkTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            minimumSize: const Size(double.infinity, 32),
                          ),
                          child: Text(isOutOfStock ? 'Out' : 'Add', style: TextStyle(fontSize: isDesktop ? 12 : 11)),
                        ),
                      ),
                    ],
                  ),
                  if (!isOutOfStock && !isDesktop)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: OutlinedButton(
                        onPressed: () => _buyNow(product),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(double.infinity, 32),
                        ),
                        child: const Text('Buy Now', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductImage(String? imageUrl, {double height = 120}) {
    if (imageUrl != null && imageUrl.isNotEmpty) {
      if (imageUrl.startsWith('http')) {
        return Image.network(
          imageUrl,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            height: height,
            color: DarkTheme.surfaceColor,
            child: const Icon(Icons.image, size: 40, color: Colors.grey),
          ),
        );
      } else {
        final file = File(imageUrl);
        if (file.existsSync()) {
          return Image.file(
            file,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: height,
              color: DarkTheme.surfaceColor,
              child: const Icon(Icons.image, size: 40, color: Colors.grey),
            ),
          );
        }
      }
    }
    return Container(
      height: height,
      color: DarkTheme.surfaceColor,
      child: const Icon(Icons.image, size: 40, color: Colors.grey),
    );
  }
}