// lib/screens/customer/product_detail_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../database/database_helper.dart';
import '../../theme/dark_theme.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  final VoidCallback? onCartUpdated;  // Made optional with ?
  
  const ProductDetailScreen({super.key, required this.product, this.onCartUpdated});  // Removed 'required' from onCartUpdated

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  bool _isLoading = false;
  bool _isInWishlist = false;
  
  final currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
  
  @override
  void initState() {
    super.initState();
    _checkWishlist();
  }
  
  Future<void> _checkWishlist() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    if (userId != null) {
      final wishlist = await DatabaseHelper.instance.getWishlist(userId);
      if (mounted) {
        setState(() {
          _isInWishlist = wishlist.any((w) => w['product_id'] == widget.product['id']);
        });
      }
    }
  }
  
  Future<void> _toggleWishlist() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    
    if (userId != null) {
      if (_isInWishlist) {
        await DatabaseHelper.instance.removeFromWishlist(userId, widget.product['id']);
        setState(() => _isInWishlist = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from wishlist'), backgroundColor: Colors.orange),
        );
      } else {
        await DatabaseHelper.instance.addToWishlist({
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'user_id': userId,
          'product_id': widget.product['id'],
          'name': widget.product['name'],
          'price': widget.product['price'],
          'image_url': widget.product['image'],
          'created_at': DateTime.now().toIso8601String(),
        });
        setState(() => _isInWishlist = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Added to wishlist'), backgroundColor: DarkTheme.successColor),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final stock = widget.product['stock'] ?? 0;
    final isOutOfStock = stock <= 0;
    
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: Text(widget.product['name']),
        backgroundColor: DarkTheme.surfaceColor,
        actions: [
          IconButton(
            icon: Icon(_isInWishlist ? Icons.favorite : Icons.favorite_border, color: DarkTheme.primaryColor),
            onPressed: _toggleWishlist,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 300,
              width: double.infinity,
              color: DarkTheme.surfaceColor,
              child: _buildProductImage(widget.product['image']),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.product['name'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: DarkTheme.surfaceColor, borderRadius: BorderRadius.circular(20)),
                    child: Text(widget.product['category'] ?? 'Uncategorized', style: TextStyle(fontSize: 12, color: DarkTheme.textSecondary)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Price', style: TextStyle(fontSize: 12, color: DarkTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(currencyFormat.format(widget.product['price']), style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: DarkTheme.primaryColor)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Availability', style: TextStyle(fontSize: 12, color: DarkTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: isOutOfStock ? DarkTheme.errorColor.withOpacity(0.1) : DarkTheme.successColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text(isOutOfStock ? 'Out of Stock' : 'In Stock ($stock left)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isOutOfStock ? DarkTheme.errorColor : DarkTheme.successColor)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (widget.product['description']?.isNotEmpty ?? false) ...[
                    const Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Text(widget.product['description'], style: TextStyle(fontSize: 14, height: 1.5, color: DarkTheme.textSecondary)),
                  ],
                  const SizedBox(height: 24),
                  if (!isOutOfStock) ...[
                    const Text('Quantity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(border: Border.all(color: DarkTheme.cardBorder), borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            children: [
                              IconButton(icon: const Icon(Icons.remove, size: 18), onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null),
                              Container(width: 50, alignment: Alignment.center, child: Text(_quantity.toString(), style: const TextStyle(color: Colors.white))),
                              IconButton(icon: const Icon(Icons.add, size: 18), onPressed: _quantity < stock ? () => setState(() => _quantity++) : null),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(currencyFormat.format(_quantity * (widget.product['price'] as num).toDouble()), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: DarkTheme.primaryColor)),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isOutOfStock ? null : _toggleWishlist,
                          icon: Icon(_isInWishlist ? Icons.favorite : Icons.favorite_border),
                          label: Text(_isInWishlist ? 'Saved' : 'Wishlist'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: isOutOfStock || _isLoading ? null : _addToCart,
                          icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_shopping_cart),
                          label: Text(_isLoading ? 'Adding...' : 'Add to Cart'),
                          style: ElevatedButton.styleFrom(backgroundColor: isOutOfStock ? Colors.grey : DarkTheme.primaryColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!isOutOfStock)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _buyNow,
                        child: const Text('Buy Now'),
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
  
  Widget _buildProductImage(String? imageUrl) {
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: Image.network(imageUrl, fit: BoxFit.cover, width: double.infinity, height: 300,
          errorBuilder: (context, error, stackTrace) => Container(height: 300, color: DarkTheme.surfaceColor, child: const Icon(Icons.image, size: 80, color: Colors.grey)),
        ),
      );
    }
    return Container(height: 300, color: DarkTheme.surfaceColor, child: const Icon(Icons.image, size: 80, color: Colors.grey));
  }
  
  Future<void> _addToCart() async {
    setState(() => _isLoading = true);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    for (int i = 0; i < _quantity; i++) {
      cartProvider.addToCart(widget.product);
    }
    setState(() => _isLoading = false);
    if (widget.onCartUpdated != null) {
      widget.onCartUpdated!();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${_quantity}x ${widget.product['name']} to cart'), backgroundColor: DarkTheme.successColor),
      );
      Navigator.pop(context);
      Navigator.pushNamed(context, '/cart');
    }
  }
  
  void _buyNow() {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    cartProvider.clearCart();
    for (int i = 0; i < _quantity; i++) {
      cartProvider.addToCart(widget.product);
    }
    if (widget.onCartUpdated != null) {
      widget.onCartUpdated!();
    }
    Navigator.pushNamed(context, '/cart');
  }
}