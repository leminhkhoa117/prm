import 'package:flutter/material.dart';

class AppConstants {
  // ============================================================
  // Category Icons Helper
  // ============================================================
  static IconData getCategoryIcon(String? id) {
    switch (id) {
      case 'ao':
        return Icons.checkroom_outlined;      // Hanging clothes
      case 'quan':
        return Icons.style_outlined;          // Pants/Style
      case 'vay':
        return Icons.girl_outlined;           // Skirt/Dress/Girl
      case 'ao_khoac':
        return Icons.dry_cleaning_outlined;   // Coat/Dry cleaning
      case 'giay':
        return Icons.ice_skating_outlined;    // Shoes/Skating
      case 'phu_kien':
        return Icons.diamond_outlined;        // Accessories/Diamond
      default:
        return Icons.category_outlined;
    }
  }

  // ============================================================
  // Tên ứng dụng
  // ============================================================
  static const String appName = 'Mona Fashion';
  static const String appSlogan = 'Thời trang thời thượng – Đẳng cấp sang trọng';

  // ============================================================
  // Tài chính
  // ============================================================
  static const double vatRate = 0.10;        // 10% VAT
  static const double shippingFee = 0.0;     // Miễn phí vận chuyển

  // ============================================================
  // Promo Codes
  // ============================================================
  static const Map<String, double> promoCodes = {
    'MONA10': 0.10,     // Giảm 10%
    'WELCOME20': 0.20,  // Giảm 20%
    'FASHION15': 0.15,  // Giảm 15%
  };

  // ============================================================
  // Danh mục sản phẩm
  // ============================================================
  static const List<Map<String, String>> categories = [
    {'id': 'ao',        'name': 'Áo',        'icon': '👔'},
    {'id': 'quan',      'name': 'Quần',      'icon': '👖'},
    {'id': 'vay',       'name': 'Váy',       'icon': '👗'},
    {'id': 'ao_khoac',  'name': 'Áo khoác',  'icon': '🧥'},
    {'id': 'giay',      'name': 'Giày dép',  'icon': '👟'},
    {'id': 'phu_kien',  'name': 'Phụ kiện',  'icon': '👜'},
  ];

  // ============================================================
  // Size thời trang
  // ============================================================
  static const List<String> sizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

  // ============================================================
  // Màu sắc phổ biến
  // ============================================================
  static const List<Map<String, dynamic>> colors = [
    {'name': 'Đen',   'hex': '#000000'},
    {'name': 'Trắng', 'hex': '#FFFFFF'},
    {'name': 'Đỏ',    'hex': '#E74C3C'},
    {'name': 'Xanh',  'hex': '#3498DB'},
    {'name': 'Vàng',  'hex': '#F1C40F'},
    {'name': 'Hồng',  'hex': '#E91E63'},
    {'name': 'Xanh lá','hex': '#2ECC71'},
    {'name': 'Cam',   'hex': '#F39C12'},
    {'name': 'Tím',   'hex': '#9B59B6'},
    {'name': 'Nâu',   'hex': '#795548'},
    {'name': 'Xám',   'hex': '#9E9E9E'},
    {'name': 'Kem',   'hex': '#FFF8E7'},
    {'name': 'Xanh navy', 'hex': '#000080'},
    {'name': 'Xanh mint', 'hex': '#B2DDB6'},
    {'name': 'Hồng nude', 'hex': '#EBB4B4'},
    {'name': 'Nâu caramel', 'hex': '#8B5A2B'},
    {'name': 'Xanh đậm', 'hex': '#1A237E'},
    {'name': 'Xanh nhạt', 'hex': '#90CAF9'},
    {'name': 'Xanh wash', 'hex': '#7986CB'},
    {'name': 'Hoa văn xanh', 'hex': '#0D47A1'},
    {'name': 'Hoa văn đỏ', 'hex': '#B71C1C'},
  ];

  // ============================================================
  // Trạng thái đơn hàng
  // ============================================================
  static const String statusPending    = 'pending';
  static const String statusProcessing = 'processing';
  static const String statusShipping   = 'shipping';
  static const String statusDelivered  = 'delivered';
  static const String statusCancelled  = 'cancelled';
  static const String statusRefund     = 'refund';

  static const Map<String, String> statusLabels = {
    'pending':    'Chờ xác nhận',
    'processing': 'Đang xử lý',
    'shipping':   'Đang giao hàng',
    'delivered':  'Đã giao hàng',
    'cancelled':  'Đã hủy',
    'refund':     'Yêu cầu hoàn trả',
  };

  // ============================================================
  // Phương thức thanh toán
  // ============================================================
  static const String paymentCOD   = 'cod';
  static const String paymentPayOS = 'payos';

  // ============================================================
  // Firestore Collections
  // ============================================================
  static const String colProducts      = 'products';
  static const String colOrders        = 'orders';
  static const String colUsers         = 'users';
  static const String colNotifications = 'notifications';
  static const String colReviews       = 'reviews';

  // ============================================================
  // Sắp xếp sản phẩm
  // ============================================================
  static const String sortPopular    = 'popular';
  static const String sortNewest     = 'newest';
  static const String sortPriceLow   = 'price_low';
  static const String sortPriceHigh  = 'price_high';

  // ============================================================
  // PayOS Config (thay bằng key thực tế của bạn)
  // ============================================================
  static const String payOSClientId   = 'YOUR_PAYOS_CLIENT_ID';
  static const String payOSApiKey     = 'YOUR_PAYOS_API_KEY';
  static const String payOSChecksumKey = 'YOUR_PAYOS_CHECKSUM_KEY';
  static const String payOSBaseUrl    = 'https://api-merchant.payos.vn';
  static const String payOSReturnUrl  = 'https://mona-fashion.app/payment/success';
  static const String payOSCancelUrl  = 'https://mona-fashion.app/payment/cancel';
}
