// lib/screens/customer/wishlist_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../theme/dark_theme.dart';
import 'product_detail_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  List<Map<String, dynamic>> _wishlist = [];
  bool _isLoading = true;
  
  final NumberFormat currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
  
  @override
  void initState() {
    super.initState();
    _loadWishlist();
  }
  
  Future<void> _loadWishlist() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?['id'];
      
      if (userId != null) {
        _wishlist = await DatabaseHelper.instance.getWishlist(userId);
        
        // Update wishlist provider
        final wishlistProvider = Provider.of<WishlistProvider>(context, listen: false);
        await wishlistProvider.loadWishlist();
        
        print('Wishlist loaded: ${_wishlist.length} items');
      }
    } catch (e) {
      print('Error loading wishlist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading wishlist: $e'),
          backgroundColor: DarkTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _removeFromWishlist(String productId, String productName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from Wishlist'),
        content: Text('Remove "$productName" from your wishlist?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: DarkTheme.errorColor)),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final userId = authProvider.currentUser?['id'];
        
        if (userId != null) {
          await DatabaseHelper.instance.removeFromWishlist(userId, productId);
          await _loadWishlist();
          
          // Update wishlist provider
          final wishlistProvider = Provider.of<WishlistProvider>(context, listen: false);
          await wishlistProvider.loadWishlist();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Removed from wishlist'),
                backgroundColor: DarkTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } catch (e) {
        print('Error removing from wishlist: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing from wishlist: $e'),
            backgroundColor: DarkTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
  Future<void> _moveToCart(Map<String, dynamic> item) async {
    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final wishlistProvider = Provider.of<WishlistProvider>(context, listen: false);
      
      // Get full product details
      final product = await DatabaseHelper.instance.getProduct(item['product_id']);
      
      if (product != null) {
        // Add to cart with quantity 1
        await cartProvider.addToCart(product);
        
        // Remove from wishlist
        await wishlistProvider.removeFromWishlist(item['product_id']);
        
        // Reload wishlist
        await _loadWishlist();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${product['name']} moved to cart'),
              backgroundColor: DarkTheme.successColor,
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'VIEW CART',
                textColor: Colors.black,
                onPressed: () {
                  Navigator.pushNamed(context, '/cart');
                },
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product not available'),
              backgroundColor: DarkTheme.errorColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      print('Error moving to cart: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error moving to cart: $e'),
            backgroundColor: DarkTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
  Future<void> _clearWishlist() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Wishlist'),
        content: const Text('Are you sure you want to remove all items from your wishlist? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: DarkTheme.errorColor)),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final userId = authProvider.currentUser?['id'];
        
        if (userId != null) {
          for (var item in _wishlist) {
            await DatabaseHelper.instance.removeFromWishlist(userId, item['product_id']);
          }
          await _loadWishlist();
          
          // Update wishlist provider
          final wishlistProvider = Provider.of<WishlistProvider>(context, listen: false);
          await wishlistProvider.loadWishlist();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Wishlist cleared'),
                backgroundColor: DarkTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } catch (e) {
        print('Error clearing wishlist: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error clearing wishlist: $e'),
            backgroundColor: DarkTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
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
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('My Wishlist'),
        backgroundColor: DarkTheme.surfaceColor,
        foregroundColor: Colors.white,
        actions: [
          if (_wishlist.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearWishlist,
              tooltip: 'Clear all',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadWishlist,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _wishlist.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.favorite_border, size: 80, color: DarkTheme.textSecondary),
                      const SizedBox(height: 16),
                      const Text(
                        'Your wishlist is empty',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Save your favorite products here',
                        style: TextStyle(color: DarkTheme.textSecondary),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.storefront),
                        label: const Text('Continue Shopping'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DarkTheme.primaryColor,
                          foregroundColor: Colors.black,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadWishlist,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.7,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: _wishlist.length,
                    itemBuilder: (context, index) {
                      final item = _wishlist[index];
                      final imageUrl = item['image_url'] ?? '';
                      final isOutOfStock = (item['stock'] ?? 0) <= 0;
                      final isLowStock = (item['stock'] ?? 0) < 10 && (item['stock'] ?? 0) > 0;
                      
                      return GestureDetector(
                        onTap: () async {
                          final product = await DatabaseHelper.instance.getProduct(item['product_id']);
                          if (product != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProductDetailScreen(
                                  product: product,
                                  onCartUpdated: _loadWishlist,
                                ),
                              ),
                            );
                          }
                        },
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                    child: _buildProductImage(imageUrl, height: 120),
                                  ),
                                  if (isOutOfStock)
                                    Container(
                                      height: 120,
                                      width: double.infinity,
                                      color: Colors.black54,
                                      child: const Center(
                                        child: Text(
                                          'OUT OF STOCK',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isLowStock && !isOutOfStock)
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.orange,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'Low Stock',
                                          style: TextStyle(color: Colors.white, fontSize: 9),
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
                                      item['name'],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Colors.white,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['category'] ?? 'Uncategorized',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: DarkTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      currencyFormat.format(item['price']),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: DarkTheme.primaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Stock: ${item['stock'] ?? 0}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isLowStock ? Colors.orange : DarkTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: isOutOfStock ? null : () => _moveToCart(item),
                                            icon: const Icon(Icons.shopping_cart, size: 14),
                                            label: const Text('Move to Cart', style: TextStyle(fontSize: 11)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: isOutOfStock ? Colors.grey : DarkTheme.primaryColor,
                                              foregroundColor: Colors.black,
                                              padding: const EdgeInsets.symmetric(vertical: 8),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          decoration: BoxDecoration(
                                            color: DarkTheme.errorColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 18),
                                            color: DarkTheme.errorColor,
                                            onPressed: () => _removeFromWishlist(item['product_id'], item['name']),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}