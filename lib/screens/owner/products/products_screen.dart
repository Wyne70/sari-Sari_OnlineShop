import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sari_sari_app/theme/app_theme.dart';
import '../../../providers/product_provider.dart';
import '../../../core/theme/app_theme.dart';
import 'package:image_picker/image_picker.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _costController = TextEditingController();
  final _stockController = TextEditingController();
  final _descController = TextEditingController();
  String _selectedCategory = 'Snacks';
  bool _isPublished = true;
  File? _productImage;
  bool _isUploading = false;
  bool _isSaving = false;
  double _profitAmount = 0;
  double _profitMargin = 0;
  
  final List<String> _categories = [
    'Beverages', 'Snacks', 'Canned Goods', 'Noodles', 
    'Rice & Grains', 'Frozen', 'Personal Care', 'Household'
  ];
  
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _priceController.addListener(_calculateProfit);
    _costController.addListener(_calculateProfit);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _stockController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _calculateProfit() {
    final selling = double.tryParse(_priceController.text) ?? 0;
    final cost = double.tryParse(_costController.text) ?? 0;
    
    setState(() {
      _profitAmount = selling - cost;
      _profitMargin = selling > 0 ? ((selling - cost) / selling) * 100 : 0;
    });
  }

  Future<void> _pickImage() async {
    setState(() => _isUploading = true);
    await Future.delayed(const Duration(milliseconds: 500));
    
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _productImage = File(picked.path);
        _isUploading = false;
      });
    } else {
      setState(() => _isUploading = false);
    }
  }

  void _removeImage() {
    setState(() => _productImage = null);
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields'), backgroundColor: Colors.red),
      );
      return;
    }
    
    if (_productImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload a product image'), backgroundColor: Colors.red),
      );
      return;
    }
    
    setState(() => _isSaving = true);
    
    await Future.delayed(const Duration(milliseconds: 1000));
    
    final productData = {
      'name': _nameController.text,
      'price': double.parse(_priceController.text),
      'cost': double.tryParse(_costController.text) ?? 0,
      'stock': int.parse(_stockController.text),
      'description': _descController.text,
      'category': _selectedCategory,
      'status': _isPublished ? 'published' : 'draft',
    };
    
    final success = await Provider.of<ProductProvider>(context, listen: false).addProduct(productData);
    
    setState(() => _isSaving = false);
    
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_nameController.text} has been added!'), backgroundColor: Colors.green),
      );
      _resetForm();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save product'), backgroundColor: Colors.red),
      );
    }
  }

  void _resetForm() {
    _nameController.clear();
    _priceController.clear();
    _costController.clear();
    _stockController.clear();
    _descController.clear();
    setState(() {
      _productImage = null;
      _selectedCategory = 'Snacks';
      _isPublished = true;
      _profitAmount = 0;
      _profitMargin = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add New Product',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column
              Expanded(
                flex: 1,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Product Media', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              border: Border.all(color: _productImage != null ? AppTheme.primaryColor : Colors.grey.shade300, width: 2),
                              borderRadius: BorderRadius.circular(16),
                              color: _productImage != null ? Colors.grey.shade50 : Colors.transparent,
                            ),
                            child: _isUploading
                                ? const Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SizedBox(width: 40, height: 40, child: CircularProgressIndicator(strokeWidth: 2)),
                                        SizedBox(height: 12),
                                        Text('Uploading...'),
                                      ],
                                    ),
                                  )
                                : _productImage != null
                                    ? Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(14),
                                            child: Image.file(_productImage!, fit: BoxFit.cover),
                                          ),
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: GestureDetector(
                                              onTap: _removeImage,
                                              child: Container(
                                                padding: const EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withOpacity(0.6),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(Icons.close, color: Colors.white, size: 16),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.cloud_upload, size: 48, color: Colors.grey.shade400),
                                          const SizedBox(height: 12),
                                          Text('Click to upload image', style: TextStyle(color: Colors.grey.shade600)),
                                        ],
                                      ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        
                        const Text('Product Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(labelText: 'Product Name *', border: OutlineInputBorder()),
                                validator: (v) => v?.isEmpty == true ? 'Required' : null,
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                value: _selectedCategory,
                                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                                items: _categories.map((cat) {
                                  return DropdownMenuItem(value: cat, child: Text(cat));
                                }).toList(),
                                onChanged: (v) => setState(() => _selectedCategory = v!),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _descController,
                                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                                maxLines: 3,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              
              // Right Column
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pricing & Inventory', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            
                            TextFormField(
                              controller: _priceController,
                              decoration: const InputDecoration(labelText: 'Selling Price (₱) *', border: OutlineInputBorder()),
                              keyboardType: TextInputType.number,
                              validator: (v) => v?.isEmpty == true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            
                            TextFormField(
                              controller: _costController,
                              decoration: const InputDecoration(labelText: 'Cost Price (₱)', border: OutlineInputBorder()),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 16),
                            
                            TextFormField(
                              controller: _stockController,
                              decoration: const InputDecoration(labelText: 'Stock Quantity *', border: OutlineInputBorder()),
                              keyboardType: TextInputType.number,
                              validator: (v) => v?.isEmpty == true ? 'Required' : null,
                            ),
                            const SizedBox(height: 24),
                            
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _profitAmount >= 0 ? Colors.green.shade50 : Colors.red.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Profit Amount', style: TextStyle(fontSize: 12)),
                                      Text('₱${_profitAmount.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _profitAmount >= 0 ? Colors.green : Colors.red)),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('Profit Margin', style: TextStyle(fontSize: 12)),
                                      Text('${_profitMargin.toStringAsFixed(1)}%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _profitMargin >= 0 ? Colors.green : Colors.red)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Publishing', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_isPublished ? 'Published' : 'Draft', style: TextStyle(color: _isPublished ? Colors.green : Colors.grey)),
                                    Text(_isPublished ? 'Visible to customers' : 'Hidden from customers', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                                GestureDetector(
                                  onTap: () => setState(() => _isPublished = !_isPublished),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 50,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: _isPublished ? AppTheme.primaryColor : Colors.grey.shade300,
                                    ),
                                    child: AnimatedAlign(
                                      duration: const Duration(milliseconds: 200),
                                      alignment: _isPublished ? Alignment.centerRight : Alignment.centerLeft,
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        margin: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            
                            GestureDetector(
                              onTap: _saveProduct,
                              child: Container(
                                width: double.infinity,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: _isSaving
                                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : const Text('Add Product', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          const Text('Your Products', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          productProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : productProvider.products.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(48),
                        child: Column(
                          children: [
                            Icon(Icons.inventory, size: 64, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            const Text('No products yet'),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        childAspectRatio: 0.8,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: productProvider.products.length,
                      itemBuilder: (context, index) {
                        final product = productProvider.products[index];
                        return Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 100,
                                width: double.infinity,
                                color: Colors.grey.shade100,
                                child: const Icon(Icons.image, size: 40, color: Colors.grey),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1),
                                    const SizedBox(height: 4),
                                    Text('₱${product['price']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: product['status'] == 'published' ? Colors.green.shade100 : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        product['status'] == 'published' ? 'Live' : 'Draft',
                                        style: TextStyle(fontSize: 10, color: product['status'] == 'published' ? Colors.green : Colors.grey),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }
}
