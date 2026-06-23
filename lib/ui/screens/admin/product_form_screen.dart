import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../data/models/product_model.dart';
import '../../../providers/product_provider.dart';

class ProductFormScreen extends StatefulWidget {
  final ProductModel? product;
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late bool _isEditMode;
  
  // Controllers
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _salePriceController = TextEditingController();
  final _materialController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _careGuideController = TextEditingController();
  final _stockController = TextEditingController();
  final _tagsController = TextEditingController();
  
  // State variables
  String _selectedCategoryId = 'ao';
  List<String> _selectedSizes = [];
  List<String> _selectedColors = [];
  List<String> _imageUrls = [];
  final _imageUrlController = TextEditingController();

  final List<String> _availableSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL', '36', '37', '38', '39', '40', 'One Size'];
  final List<String> _availableColors = ['Trắng', 'Đen', 'Đỏ', 'Xanh', 'Nâu', 'Xám', 'Kem', 'Hồng', 'Vàng'];

  // Sample image URLs to pick quickly
  final List<String> _sampleImages = [
    'https://images.unsplash.com/photo-1602810316498-ab67cf68c8e1?w=600',
    'https://images.unsplash.com/photo-1594938298603-c8148c4b3d25?w=600',
    'https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=600',
    'https://images.unsplash.com/photo-1551537482-f2075a1d41f2?w=600',
    'https://images.unsplash.com/photo-1543163521-1bf539c55dd2?w=600',
    'https://images.unsplash.com/photo-1591348278863-a8fb3887e2aa?w=600',
  ];

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.product != null;
    
    if (_isEditMode) {
      final p = widget.product!;
      _nameController.text = p.name;
      _priceController.text = p.price.toStringAsFixed(0);
      _salePriceController.text = p.salePrice != null ? p.salePrice!.toStringAsFixed(0) : '';
      _materialController.text = p.material;
      _descriptionController.text = p.description;
      _careGuideController.text = p.careGuide;
      _stockController.text = p.stock.toString();
      _tagsController.text = p.tags.join(', ');
      
      _selectedCategoryId = p.categoryId;
      _selectedSizes = List.from(p.sizes);
      _selectedColors = List.from(p.colors);
      _imageUrls = List.from(p.images);
    } else {
      _selectedCategoryId = AppConstants.categories.first['id']!;
      _stockController.text = '50';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _salePriceController.dispose();
    _materialController.dispose();
    _descriptionController.dispose();
    _careGuideController.dispose();
    _stockController.dispose();
    _tagsController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng thêm ít nhất 1 ảnh sản phẩm!')),
      );
      return;
    }

    if (_selectedSizes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 kích cỡ!')),
      );
      return;
    }

    if (_selectedColors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn hoặc nhập ít nhất 1 màu sắc!')),
      );
      return;
    }

    final price = double.parse(_priceController.text.trim());
    final salePriceText = _salePriceController.text.trim();
    final double? salePrice = salePriceText.isNotEmpty ? double.parse(salePriceText) : null;
    final stock = int.parse(_stockController.text.trim());
    final tags = _tagsController.text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

    final product = ProductModel(
      id: _isEditMode ? widget.product!.id : '',
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId,
      price: price,
      salePrice: salePrice,
      images: _imageUrls,
      sizes: _selectedSizes,
      colors: _selectedColors,
      material: _materialController.text.trim(),
      description: _descriptionController.text.trim(),
      careGuide: _careGuideController.text.trim(),
      rating: _isEditMode ? widget.product!.rating : 5.0,
      reviewCount: _isEditMode ? widget.product!.reviewCount : 0,
      tags: tags,
      isNew: _isEditMode ? widget.product!.isNew : true,
      isFeatured: _isEditMode ? widget.product!.isFeatured : false,
      stock: stock,
      createdAt: _isEditMode ? widget.product!.createdAt : DateTime.now(),
    );

    final productProvider = context.read<ProductProvider>();
    bool success;
    
    if (_isEditMode) {
      success = await productProvider.updateProduct(product);
    } else {
      success = await productProvider.addProduct(product);
    }

    if (context.mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEditMode ? 'Cập nhật sản phẩm thành công!' : 'Thêm sản phẩm thành công!')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${productProvider.error ?? "Không xác định"}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(_isEditMode ? 'Chỉnh Sửa Sản Phẩm' : 'Thêm Sản Phẩm Mới', style: AppTextStyles.headlineMedium),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tên & Danh mục
              _buildSectionTitle('Thông tin cơ bản'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Tên sản phẩm *'),
                validator: (val) => val == null || val.trim().isEmpty ? 'Không được để trống' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                style: AppTextStyles.bodyLarge,
                dropdownColor: AppColors.surfaceCard,
                decoration: const InputDecoration(labelText: 'Danh mục sản phẩm'),
                items: AppConstants.categories.map((e) {
                  return DropdownMenuItem(value: e['id']!, child: Text(e['name']!));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategoryId = val);
                },
              ),
              const SizedBox(height: 20),

              // Giá & Tồn kho
              _buildSectionTitle('Giá cả & Tồn kho'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(labelText: 'Giá gốc (đ) *'),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Bắt buộc';
                        if (double.tryParse(val) == null) return 'Sai định dạng';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _salePriceController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(labelText: 'Giá khuyến mãi (đ)'),
                      validator: (val) {
                        if (val != null && val.isNotEmpty && double.tryParse(val) == null) return 'Sai định dạng';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Số lượng tồn kho *'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Bắt buộc';
                  if (int.tryParse(val) == null) return 'Sai định dạng';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Kích cỡ & Màu sắc
              _buildSectionTitle('Kích cỡ & Màu sắc'),
              const SizedBox(height: 12),
              Text('Kích cỡ (chọn ít nhất 1):', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableSizes.map((size) {
                  final isSelected = _selectedSizes.contains(size);
                  return FilterChip(
                    label: Text(size),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    checkmarkColor: Colors.black,
                    labelStyle: TextStyle(color: isSelected ? Colors.black : AppColors.textPrimary),
                    backgroundColor: AppColors.surfaceCard,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSizes.add(size);
                        } else {
                          _selectedSizes.remove(size);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Màu sắc (chọn màu có sẵn hoặc nhập thêm):', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableColors.map((color) {
                  final isSelected = _selectedColors.contains(color);
                  return FilterChip(
                    label: Text(color),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    checkmarkColor: Colors.black,
                    labelStyle: TextStyle(color: isSelected ? Colors.black : AppColors.textPrimary),
                    backgroundColor: AppColors.surfaceCard,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedColors.add(color);
                        } else {
                          _selectedColors.remove(color);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Ảnh sản phẩm
              _buildSectionTitle('Hình ảnh sản phẩm (URLs)'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _imageUrlController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Nhập URL hình ảnh sản phẩm',
                        hintText: 'https://...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final url = _imageUrlController.text.trim();
                      if (url.isNotEmpty && url.startsWith('http')) {
                        setState(() {
                          _imageUrls.add(url);
                          _imageUrlController.clear();
                        });
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('URL không hợp lệ!')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: const Icon(Icons.add, color: Colors.black),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Chọn nhanh ảnh mẫu:', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _sampleImages.length,
                  itemBuilder: (_, idx) {
                    final imgUrl = _sampleImages[idx];
                    return GestureDetector(
                      onTap: () {
                        if (!_imageUrls.contains(imgUrl)) {
                          setState(() => _imageUrls.add(imgUrl));
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                          image: DecorationImage(image: NetworkImage(imgUrl), fit: BoxFit.cover),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (_imageUrls.isNotEmpty) ...[
                Text('Ảnh đã thêm:', style: AppTextStyles.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _imageUrls.map((url) {
                    return Stack(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary, width: 1),
                            image: DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
                          ),
                        ),
                        Positioned(
                          top: -4,
                          right: -4,
                          child: GestureDetector(
                            onTap: () => setState(() => _imageUrls.remove(url)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                              child: const Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),

              // Thông tin khác
              _buildSectionTitle('Thông tin chi tiết khác'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _materialController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Chất liệu vải'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Mô tả chi tiết sản phẩm'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _careGuideController,
                maxLines: 2,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Hướng dẫn bảo quản'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tagsController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Tags (nhập cách nhau bởi dấu phẩy)',
                  hintText: 'somi, lua, denim',
                ),
              ),
              const SizedBox(height: 40),

              // Button Submit
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _submitForm,
                  child: Text(
                    _isEditMode ? 'CẬP NHẬT SẢN PHẨM' : 'THÊM MỚI SẢN PHẨM',
                    style: AppTextStyles.titleMedium.copyWith(color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
          const SizedBox(height: 4),
          const Divider(color: AppColors.border, height: 1),
        ],
      ),
    );
  }
}
