// lib/screens/owner/owner_dashboard.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../theme/dark_theme.dart';

// Settings Screen Component
class OwnerSettingsScreen extends StatefulWidget {
  const OwnerSettingsScreen({super.key});

  @override
  State<OwnerSettingsScreen> createState() => _OwnerSettingsScreenState();
}

class _OwnerSettingsScreenState extends State<OwnerSettingsScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _shopDescController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isLoading = false;
  Map<String, dynamic>? _shopProfile;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _shopNameController.dispose();
    _shopDescController.dispose();
    _shopAddressController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    final shopProfile = await DatabaseHelper.instance.getShopProfile();
    
    _nameController.text = user?['full_name'] ?? '';
    _emailController.text = user?['email'] ?? '';
    _phoneController.text = user?['phone_number'] ?? '';
    _shopNameController.text = shopProfile['shop_name'] ?? '';
    _shopDescController.text = shopProfile['description'] ?? '';
    _shopAddressController.text = shopProfile['address'] ?? '';
    _shopProfile = shopProfile;
    
    setState(() => _isLoading = false);
  }
  
  Future<void> _updateProfile() async {
    if (_nameController.text.isEmpty) {
      _showSnackbar('Please enter your name', isError: true);
      return;
    }
    
    setState(() => _isLoading = true);
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.updateProfile({
      'full_name': _nameController.text,
      'phone_number': _phoneController.text,
    });
    
    if (success) {
      _showSnackbar('Profile updated successfully');
    } else {
      _showSnackbar('Failed to update profile', isError: true);
    }
    
    setState(() => _isLoading = false);
  }
  
  Future<void> _updateShopProfile() async {
    setState(() => _isLoading = true);
    
    final shopProfile = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'shop_name': _shopNameController.text,
      'description': _shopDescController.text,
      'address': _shopAddressController.text,
      'phone': _phoneController.text,
      'email': _emailController.text,
      'is_open': 1,
      'rating': _shopProfile?['rating'] ?? 0,
      'total_reviews': _shopProfile?['total_reviews'] ?? 0,
      'total_followers': _shopProfile?['total_followers'] ?? 0,
      'updated_at': DateTime.now().toIso8601String(),
    };
    
    await DatabaseHelper.instance.insertOrUpdateShopProfile(shopProfile);
    _showSnackbar('Shop information updated successfully');
    
    setState(() => _isLoading = false);
  }
  
  Future<void> _changePassword() async {
    if (_currentPasswordController.text.isEmpty || _newPasswordController.text.isEmpty) {
      _showSnackbar('Please fill all password fields', isError: true);
      return;
    }
    
    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showSnackbar('New passwords do not match', isError: true);
      return;
    }
    
    if (_newPasswordController.text.length < 6) {
      _showSnackbar('Password must be at least 6 characters', isError: true);
      return;
    }
    
    setState(() => _isLoading = true);
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.changePassword(
      _currentPasswordController.text,
      _newPasswordController.text,
    );
    
    if (success) {
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showSnackbar('Password changed successfully');
    } else {
      _showSnackbar('Current password is incorrect', isError: true);
    }
    
    setState(() => _isLoading = false);
  }
  
  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? DarkTheme.errorColor : DarkTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _showStoreInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Store Information'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _shopNameController,
                decoration: const InputDecoration(labelText: 'Store Name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _shopDescController,
                decoration: const InputDecoration(labelText: 'Store Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _shopAddressController,
                decoration: const InputDecoration(labelText: 'Store Address'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Contact Number'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              _updateShopProfile();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
  
  void _showProfileDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profile Information'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                enabled: false,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              _updateProfile();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
  
  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current Password'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm New Password'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              _changePassword();
              Navigator.pop(context);
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    );
  }
  
  void _showNotificationsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifications'),
        content: const Text('Notification settings will be available in the next update.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 24),
          
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.of(context).size.width >= 900 ? 3 : 2,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: 1.2,
            children: [
              _buildSettingsCard(
                icon: Icons.store,
                title: 'Store Information',
                subtitle: 'Update your store details',
                color: Colors.blue,
                onTap: _showStoreInfoDialog,
              ),
              _buildSettingsCard(
                icon: Icons.person,
                title: 'Profile',
                subtitle: 'Update your personal information',
                color: Colors.green,
                onTap: _showProfileDialog,
              ),
              _buildSettingsCard(
                icon: Icons.notifications,
                title: 'Notifications',
                subtitle: 'Manage notification preferences',
                color: Colors.orange,
                onTap: _showNotificationsDialog,
              ),
              _buildSettingsCard(
                icon: Icons.security,
                title: 'Security',
                subtitle: 'Change password and security settings',
                color: Colors.purple,
                onTap: _showChangePasswordDialog,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          Card(
            color: DarkTheme.errorColor.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.logout, color: DarkTheme.errorColor),
              title: const Text('Logout', style: TextStyle(color: DarkTheme.errorColor)),
              subtitle: const Text('Sign out of your account'),
              trailing: const Icon(Icons.arrow_forward, color: DarkTheme.errorColor),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          auth.logout();
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text('Logout', style: TextStyle(color: DarkTheme.errorColor)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Main OwnerDashboard Class
class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _selectedIndex = 0;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _deletedProducts = [];
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _customers = [];
  bool _isLoading = true;
  bool _isProcessing = false;
  String _ownerName = '';
  String _shopName = '';
  XFile? _selectedImage;
  String? _editingProductId;
  
  // Stats
  double _totalRevenue = 0;
  int _totalOrders = 0;
  int _pendingOrders = 0;
  int _deliveredOrders = 0;
  int _totalCustomers = 0;
  
  final NumberFormat currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
  
  // Product form controllers
  final TextEditingController _productNameController = TextEditingController();
  final TextEditingController _productPriceController = TextEditingController();
  final TextEditingController _productCategoryController = TextEditingController();
  final TextEditingController _productStockController = TextEditingController();
  final TextEditingController _productDescController = TextEditingController();
  
  // Customer search
  String _customerSearchQuery = '';
  
  // Mobile drawer state
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ImagePicker _picker = ImagePicker();
  
  @override
  void initState() {
    super.initState();
    _loadAllData();
    _loadProfile();
  }
  
  @override
  void dispose() {
    _productNameController.dispose();
    _productPriceController.dispose();
    _productCategoryController.dispose();
    _productStockController.dispose();
    _productDescController.dispose();
    super.dispose();
  }
  
  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadProducts(),
      _loadOrders(),
      _loadCustomers(),
      _calculateStats(),
    ]);
    setState(() => _isLoading = false);
  }
  
  Future<void> _loadProducts() async {
    _products = await DatabaseHelper.instance.getProducts();
    _deletedProducts = await DatabaseHelper.instance.getDeletedProducts();
  }
  
  Future<void> _loadOrders() async {
    _orders = await DatabaseHelper.instance.getAllOrders();
    for (int i = 0; i < _orders.length; i++) {
      final items = await DatabaseHelper.instance.getOrderItems(_orders[i]['id']);
      _orders[i]['items'] = items;
    }
  }
  
  Future<void> _loadCustomers() async {
    final users = await DatabaseHelper.instance.getAllUsers();
    _customers = users.where((u) => u['role'] == 'customer').toList();
    _totalCustomers = _customers.length;
  }
  
  Future<void> _calculateStats() async {
    _totalRevenue = _orders.fold(0.0, (sum, o) => sum + ((o['total_price'] as num?)?.toDouble() ?? 0));
    _totalOrders = _orders.length;
    _pendingOrders = _orders.where((o) => o['status'] == 'pending').length;
    _deliveredOrders = _orders.where((o) => o['status'] == 'delivered' || o['status'] == 'completed').length;
  }
  
  Future<void> _loadProfile() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    final profileData = await DatabaseHelper.instance.getShopProfile();
    
    setState(() {
      _ownerName = user?['full_name'] ?? 'Owner';
      _shopName = profileData['shop_name'] ?? 'SariSari Store';
    });
  }
  
  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null && mounted) {
      setState(() => _selectedImage = picked);
    }
  }
  
  Future<void> _addProduct() async {
    if (_productNameController.text.isEmpty || _productPriceController.text.isEmpty) {
      _showSnackbar('Please fill product name and price', isError: true);
      return;
    }
    
    final productId = DateTime.now().millisecondsSinceEpoch.toString();
    String? savedImagePath = _selectedImage?.path;
    
    final product = {
      'id': productId,
      'name': _productNameController.text,
      'price': double.parse(_productPriceController.text),
      'category': _productCategoryController.text.isEmpty ? 'Uncategorized' : _productCategoryController.text,
      'stock': int.tryParse(_productStockController.text) ?? 0,
      'description': _productDescController.text,
      'image_url': savedImagePath ?? '',
      'status': 'live',
      'shop_name': _shopName,
      'created_at': DateTime.now().toIso8601String(),
    };
    
    await DatabaseHelper.instance.insertProduct(product);
    await _loadProducts();
    
    _clearProductForm();
    if (mounted) {
      Navigator.pop(context);
      _showSnackbar('Product added!');
    }
  }
  
  Future<void> _updateProduct() async {
    if (_editingProductId == null) return;
    
    final updateData = {
      'name': _productNameController.text,
      'price': double.parse(_productPriceController.text),
      'category': _productCategoryController.text.isEmpty ? 'Uncategorized' : _productCategoryController.text,
      'stock': int.tryParse(_productStockController.text) ?? 0,
      'description': _productDescController.text,
      if (_selectedImage != null) 'image_url': _selectedImage!.path,
    };
    
    await DatabaseHelper.instance.updateProduct(_editingProductId!, updateData);
    await _loadProducts();
    
    _clearProductForm();
    if (mounted) {
      Navigator.pop(context);
      _showSnackbar('Product updated!');
    }
  }
  
  void _clearProductForm() {
    _productNameController.clear();
    _productPriceController.clear();
    _productCategoryController.clear();
    _productStockController.clear();
    _productDescController.clear();
    setState(() {
      _selectedImage = null;
      _editingProductId = null;
    });
  }
  
  void _showAddProductDialog() {
    _clearProductForm();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add New Product'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await _pickImage();
                        setDialogState(() {});
                      },
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: DarkTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DarkTheme.cardBorder),
                          image: _selectedImage != null
                              ? DecorationImage(image: FileImage(File(_selectedImage!.path)), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _selectedImage == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate, size: 50, color: DarkTheme.textSecondary),
                                  const SizedBox(height: 8),
                                  Text('Tap to add product image', style: TextStyle(color: DarkTheme.textSecondary)),
                                ],
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _productNameController,
                      decoration: const InputDecoration(labelText: 'Product Name', prefixIcon: Icon(Icons.production_quantity_limits)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productPriceController,
                      decoration: const InputDecoration(labelText: 'Price (₱)', prefixIcon: Icon(Icons.attach_money)),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productCategoryController,
                      decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productStockController,
                      decoration: const InputDecoration(labelText: 'Stock Quantity', prefixIcon: Icon(Icons.inventory)),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productDescController,
                      decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.description)),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(onPressed: _addProduct, child: const Text('Add Product')),
            ],
          );
        },
      ),
    );
  }
  
  void _showEditProductDialog(Map<String, dynamic> product) {
    setState(() {
      _editingProductId = product['id'];
      _productNameController.text = product['name'];
      _productPriceController.text = product['price'].toString();
      _productCategoryController.text = product['category'] ?? '';
      _productStockController.text = product['stock'].toString();
      _productDescController.text = product['description'] ?? '';
      _selectedImage = product['image_url'] != null && product['image_url'].isNotEmpty
          ? XFile(product['image_url'])
          : null;
    });
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Product'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await _pickImage();
                        setDialogState(() {});
                      },
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: DarkTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DarkTheme.cardBorder),
                          image: _selectedImage != null
                              ? DecorationImage(image: FileImage(File(_selectedImage!.path)), fit: BoxFit.cover)
                              : null,
                        ),
                        child: _selectedImage == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate, size: 50, color: DarkTheme.textSecondary),
                                  const SizedBox(height: 8),
                                  Text('Tap to change product image', style: TextStyle(color: DarkTheme.textSecondary)),
                                ],
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _productNameController,
                      decoration: const InputDecoration(labelText: 'Product Name', prefixIcon: Icon(Icons.production_quantity_limits)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productPriceController,
                      decoration: const InputDecoration(labelText: 'Price (₱)', prefixIcon: Icon(Icons.attach_money)),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productCategoryController,
                      decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productStockController,
                      decoration: const InputDecoration(labelText: 'Stock Quantity', prefixIcon: Icon(Icons.inventory)),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _productDescController,
                      decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.description)),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(onPressed: _updateProduct, child: const Text('Save Changes')),
            ],
          );
        },
      ),
    );
  }
  
  Future<void> _deleteProduct(String id, {bool permanent = false}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(permanent ? 'Permanently delete this product? This cannot be undone.' : 'Move this product to trash?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: DarkTheme.errorColor))),
        ],
      ),
    );
    
    if (confirm == true) {
      if (permanent) {
        await DatabaseHelper.instance.deleteDeletedProduct(id);
        _showSnackbar('Product permanently deleted', isError: true);
      } else {
        final product = _products.firstWhere((p) => p['id'] == id);
        final deletedProduct = Map<String, dynamic>.from(product);
        deletedProduct['product_id'] = id;
        deletedProduct['deleted_at'] = DateTime.now().toIso8601String();
        await DatabaseHelper.instance.insertDeletedProduct(deletedProduct);
        await DatabaseHelper.instance.deleteProduct(id);
        _showSnackbar('Product moved to trash');
      }
      await _loadProducts();
    }
  }
  
  Future<void> _restoreProduct(Map<String, dynamic> product) async {
    final restoredProduct = {
      'id': product['product_id'],
      'name': product['name'],
      'description': product['description'],
      'price': product['price'],
      'stock': product['stock'],
      'category': product['category'],
      'image_url': product['image_url'],
      'status': product['status'],
      'shop_name': product['shop_name'] ?? _shopName,
      'created_at': DateTime.now().toIso8601String(),
    };
    await DatabaseHelper.instance.insertProduct(restoredProduct);
    await DatabaseHelper.instance.deleteDeletedProduct(product['product_id']);
    await _loadProducts();
    _showSnackbar('Product restored!');
  }
  
  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    setState(() => _isProcessing = true);
    
    try {
      await DatabaseHelper.instance.updateOrderStatus(orderId, newStatus);
      
      await DatabaseHelper.instance.addOrderStatusHistory({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'order_id': orderId,
        'status': newStatus,
        'note': 'Order status updated by owner',
        'created_at': DateTime.now().toIso8601String(),
      });
      
      final order = _orders.firstWhere((o) => o['id'] == orderId);
      final userId = order['user_id'];
      
      await DatabaseHelper.instance.addNotification({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': userId,
        'title': 'Order Status Update',
        'message': 'Your order #${order['order_number']} is now ${_getStatusText(newStatus)}',
        'type': 'order_update',
        'is_read': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      await _loadOrders();
      await _calculateStats();
      
      _showSnackbar('Order status updated to ${_getStatusText(newStatus)}');
    } catch (e) {
      _showSnackbar('Error updating order: $e', isError: true);
    } finally {
      setState(() => _isProcessing = false);
    }
  }
  
  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? DarkTheme.errorColor : DarkTheme.successColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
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
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    
    if (isDesktop) {
      return _buildDesktopLayout();
    } else {
      return _buildMobileLayout();
    }
  }
  
  // ==================== DESKTOP LAYOUT ====================
  Widget _buildDesktopLayout() {
    final screens = [
      _buildDashboard(),
      _buildProductsManagement(),
      _buildTrashManagement(),
      _buildOrdersManagement(),
      _buildCustomersManagement(),
      const OwnerSettingsScreen(),
    ];
    
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      body: Row(
        children: [
          Container(
            width: 280,
            decoration: BoxDecoration(color: DarkTheme.surfaceColor, border: Border(right: BorderSide(color: DarkTheme.cardBorder))),
            child: Column(
              children: [
                const SizedBox(height: 40),
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(color: DarkTheme.primaryColor, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.store, size: 35, color: Colors.black),
                ),
                const SizedBox(height: 16),
                Text(_shopName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                  child: const Text('Owner Dashboard', style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
                const SizedBox(height: 40),
                Expanded(
                  child: Column(
                    children: [
                      _buildDesktopNavItem(Icons.dashboard, 'Dashboard', 0),
                      _buildDesktopNavItem(Icons.inventory, 'Products', 1),
                      _buildDesktopNavItem(Icons.delete, 'Trash', 2),
                      _buildDesktopNavItem(Icons.shopping_bag, 'Orders', 3),
                      _buildDesktopNavItem(Icons.people, 'Customers', 4),
                      _buildDesktopNavItem(Icons.settings, 'Settings', 5),
                    ],
                  ),
                ),
                const Divider(color: DarkTheme.cardBorder),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildDesktopNavItem(Icons.logout, 'Log Out', -1, isLogout: true),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(index: _selectedIndex, children: screens),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDesktopNavItem(IconData icon, String title, int index, {bool isLogout = false}) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () {
        if (isLogout) {
          _logout();
        } else {
          setState(() => _selectedIndex = index);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
            Text(title, style: TextStyle(color: isLogout ? DarkTheme.errorColor : (isSelected ? DarkTheme.primaryColor : DarkTheme.textSecondary))),
            const Spacer(),
            if (isSelected) Icon(Icons.check_circle, color: DarkTheme.primaryColor, size: 16),
          ],
        ),
      ),
    );
  }
  
  // ==================== MOBILE LAYOUT ====================
  Widget _buildMobileLayout() {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_shopName),
        backgroundColor: DarkTheme.surfaceColor,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddProductDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAllData,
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
                    child: Icon(Icons.store, size: 40, color: DarkTheme.primaryColor),
                  ),
                  const SizedBox(height: 12),
                  Text(_ownerName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(_shopName, style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            _buildMobileDrawerItem(Icons.dashboard, 'Dashboard', 0),
            _buildMobileDrawerItem(Icons.inventory, 'Products', 1),
            _buildMobileDrawerItem(Icons.delete, 'Trash', 2),
            _buildMobileDrawerItem(Icons.shopping_bag, 'Orders', 3),
            _buildMobileDrawerItem(Icons.people, 'Customers', 4),
            _buildMobileDrawerItem(Icons.settings, 'Settings', 5),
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
                _buildDashboard(),
                _buildProductsManagement(),
                _buildTrashManagement(),
                _buildOrdersManagement(),
                _buildCustomersManagement(),
                const OwnerSettingsScreen(),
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
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Products'),
          BottomNavigationBarItem(icon: Icon(Icons.delete), label: 'Trash'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_bag), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Customers'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
  
  Widget _buildMobileDrawerItem(IconData icon, String title, int index, {bool isLogout = false}) {
    return ListTile(
      leading: Icon(icon, color: isLogout ? DarkTheme.errorColor : DarkTheme.textSecondary),
      title: Text(title, style: TextStyle(color: isLogout ? DarkTheme.errorColor : DarkTheme.textSecondary)),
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
  
  // ==================== DASHBOARD ====================
  Widget _buildDashboard() {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [DarkTheme.primaryColor.withOpacity(0.2), DarkTheme.successColor.withOpacity(0.1)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome back, $_ownerName! 👋', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 4),
                Text(DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()), style: TextStyle(color: DarkTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          // Stats Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isDesktop ? 4 : 2,
            childAspectRatio: 1.5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildStatCard('Total Products', _products.length.toString(), Icons.inventory, Colors.blue),
              _buildStatCard('Total Orders', _totalOrders.toString(), Icons.shopping_bag, Colors.green),
              _buildStatCard('Revenue', currencyFormat.format(_totalRevenue), Icons.attach_money, Colors.orange),
              _buildStatCard('Pending Orders', _pendingOrders.toString(), Icons.pending, Colors.red),
              _buildStatCard('Delivered Orders', _deliveredOrders.toString(), Icons.check_circle, DarkTheme.successColor),
              _buildStatCard('Total Customers', _totalCustomers.toString(), Icons.people, Colors.purple),
            ],
          ),
          const SizedBox(height: 20),
          
          Text('Recent Orders', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _orders.isEmpty
                  ? const Center(child: Text('No orders yet'))
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _orders.length > 5 ? 5 : _orders.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        return ListTile(
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: _getStatusColor(order['status']).withOpacity(0.1),
                            child: Icon(Icons.receipt, color: _getStatusColor(order['status']), size: 16),
                          ),
                          title: Text('Order #${order['order_number']?.substring(0, 8) ?? order['id'].substring(0, 8)}', style: const TextStyle(fontSize: 13, color: Colors.white)),
                          subtitle: Text(currencyFormat.format(order['total_price']), style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: _getStatusColor(order['status']).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                            child: Text(_getStatusText(order['status']), style: TextStyle(fontSize: 10, color: _getStatusColor(order['status']))),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DarkTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DarkTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(fontSize: isDesktop ? 11 : 10, color: DarkTheme.textSecondary)),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: isDesktop ? 20 : 18, fontWeight: FontWeight.bold, color: Colors.white)),
        ],
      ),
    );
  }
  
  Widget _buildProductsManagement() {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final crossAxisCount = isDesktop ? 3 : 2;
    
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: _showAddProductDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Product'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('No products yet'))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    final isLowStock = (product['stock'] ?? 0) < 10 && (product['stock'] ?? 0) > 0;
                    return Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              Container(
                                height: isDesktop ? 120 : 100,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: DarkTheme.surfaceColor,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                ),
                                child: _buildProductImage(product['image_url'], height: isDesktop ? 120 : 100),
                              ),
                              if (isLowStock)
                                Positioned(
                                  top: 4, right: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(8)),
                                    child: const Text('Low Stock', style: TextStyle(color: Colors.white, fontSize: 8)),
                                  ),
                                ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(currencyFormat.format(product['price']), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: DarkTheme.primaryColor)),
                                Text('Stock: ${product['stock']}', style: TextStyle(fontSize: 10, color: isLowStock ? Colors.orange : DarkTheme.textSecondary)),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 16, color: Colors.blue),
                                      onPressed: () => _showEditProductDialog(product),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 16, color: DarkTheme.errorColor),
                                      onPressed: () => _deleteProduct(product['id']),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
  
  Widget _buildTrashManagement() {
    return _deletedProducts.isEmpty
        ? const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline, size: 48, color: Colors.grey),
                SizedBox(height: 16),
                Text('Trash is empty', style: TextStyle(fontSize: 16)),
              ],
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _deletedProducts.length,
            itemBuilder: (context, index) {
              final product = _deletedProducts[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: Text(product['name'], style: const TextStyle(fontSize: 14, color: Colors.white)),
                  subtitle: Text('Deleted: ${product['deleted_at']?.toString().split('T')[0] ?? 'Unknown'}', style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.restore, color: DarkTheme.successColor),
                        onPressed: () => _restoreProduct(product),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_forever, color: DarkTheme.errorColor),
                        onPressed: () => _deleteProduct(product['product_id'], permanent: true),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }
  
  Widget _buildOrdersManagement() {
    if (_orders.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('No orders yet', style: TextStyle(fontSize: 16)),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _orders.length,
      itemBuilder: (context, index) {
        final order = _orders[index];
        final orderItems = order['items'] as List<dynamic>? ?? [];
        final customer = _customers.firstWhere(
          (c) => c['id'] == order['user_id'],
          orElse: () => {'full_name': 'Unknown Customer'},
        );
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            leading: CircleAvatar(
              radius: 20,
              backgroundColor: _getStatusColor(order['status']).withOpacity(0.1),
              child: Icon(Icons.receipt, color: _getStatusColor(order['status']), size: 20),
            ),
            title: Text('Order #${order['order_number']?.substring(0, 8)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
            subtitle: Text(currencyFormat.format(order['total_price']), style: TextStyle(fontSize: 12, color: DarkTheme.primaryColor)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: _getStatusColor(order['status']).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text(_getStatusText(order['status']), style: TextStyle(fontSize: 10, color: _getStatusColor(order['status']))),
                ),
                if (order['status'] != 'completed' && order['status'] != 'cancelled')
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) => _updateOrderStatus(order['id'], value),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'accepted', child: Text('Accept Order')),
                      const PopupMenuItem(value: 'preparing', child: Text('Preparing')),
                      const PopupMenuItem(value: 'packed', child: Text('Packed')),
                      const PopupMenuItem(value: 'out_for_delivery', child: Text('Out for Delivery')),
                      const PopupMenuItem(value: 'delivered', child: Text('Delivered')),
                      if (order['status'] == 'pending')
                        const PopupMenuItem(value: 'cancelled', child: Text('Cancel Order')),
                    ],
                  ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: DarkTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(customer['full_name'], style: const TextStyle(fontSize: 12)),
                          Text(order['shipping_address'] ?? 'Store Pickup', style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                          Text(order['payment_method'] ?? 'COD', style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Items', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 4),
                    ...orderItems.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${item['quantity']}x ${item['product_name']}', style: const TextStyle(fontSize: 11)),
                          Text(currencyFormat.format((item['price'] as num).toDouble() * (item['quantity'] as int)), style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    )),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(currencyFormat.format(order['total_price']), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    
                    if (order['history'] != null && (order['history'] as List).isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Status History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 8),
                      ...(order['history'] as List).map((history) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, size: 12, color: _getStatusColor(history['status'])),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_getStatusText(history['status'])} - ${DateFormat('MMM dd, hh:mm a').format(DateTime.parse(history['created_at']))}',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildCustomersManagement() {
    final filteredCustomers = _customerSearchQuery.isEmpty
        ? _customers
        : _customers.where((c) =>
            c['full_name'].toLowerCase().contains(_customerSearchQuery.toLowerCase()) ||
            (c['email'] ?? '').toLowerCase().contains(_customerSearchQuery.toLowerCase())).toList();
    
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (value) => setState(() => _customerSearchQuery = value),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search customers...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _customerSearchQuery.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear, color: Colors.grey), onPressed: () => setState(() => _customerSearchQuery = ''))
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              filled: true,
              fillColor: DarkTheme.surfaceColor,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ),
        Expanded(
          child: filteredCustomers.isEmpty
              ? const Center(child: Text('No customers found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = filteredCustomers[index];
                    final customerOrders = _orders.where((o) => o['user_id'] == customer['id']).toList();
                    final totalSpent = customerOrders.fold(0.0, (sum, o) => sum + ((o['total_price'] as num?)?.toDouble() ?? 0));
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: DarkTheme.primaryColor.withOpacity(0.1),
                          child: Text(customer['full_name'][0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(customer['full_name'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text(customer['email'] ?? 'No email', style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text('Phone: ${customer['phone_number'] ?? 'N/A'}', style: const TextStyle(fontSize: 11)),
                                Text('Member since: ${DateFormat('MMM dd, yyyy').format(DateTime.parse(customer['created_at']))}', style: const TextStyle(fontSize: 11)),
                                const SizedBox(height: 12),
                                const Text('Order History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                const SizedBox(height: 4),
                                if (customerOrders.isNotEmpty)
                                  ...customerOrders.map((order) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.receipt, size: 14, color: _getStatusColor(order['status'])),
                                    title: Text('Order #${order['order_number']?.substring(0, 8)}', style: const TextStyle(fontSize: 11)),
                                    trailing: Text(currencyFormat.format(order['total_price']), style: const TextStyle(fontSize: 11)),
                                  ))
                                else
                                  const Text('No orders yet', style: TextStyle(fontSize: 11, color: DarkTheme.textSecondary)),
                                const SizedBox(height: 8),
                                Text('Total Spent: ${currencyFormat.format(totalSpent)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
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
          errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
        );
      } else {
        final file = File(imageUrl);
        if (file.existsSync()) {
          return Image.file(
            file,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
          );
        }
      }
    }
    return _buildImagePlaceholder();
  }
  
  Widget _buildImagePlaceholder() {
    return Container(
      color: DarkTheme.surfaceColor,
      child: const Icon(Icons.image, size: 30, color: Colors.grey),
    );
  }
  
  Color _getStatusColor(String? status) {
    switch (status) {
      case 'completed': return DarkTheme.successColor;
      case 'delivered': return Colors.green;
      case 'out_for_delivery': return Colors.blue;
      case 'packed': return Colors.cyan;
      case 'preparing': return Colors.purple;
      case 'accepted': return DarkTheme.primaryColor;
      case 'pending': return Colors.orange;
      case 'cancelled': return DarkTheme.errorColor;
      default: return Colors.grey;
    }
  }
  
  String _getStatusText(String? status) {
    switch (status) {
      case 'completed': return 'Completed';
      case 'delivered': return 'Delivered';
      case 'out_for_delivery': return 'Out for Delivery';
      case 'packed': return 'Packed';
      case 'preparing': return 'Preparing';
      case 'accepted': return 'Accepted';
      case 'pending': return 'Pending';
      case 'cancelled': return 'Cancelled';
      default: return status ?? 'Unknown';
    }
  }
}