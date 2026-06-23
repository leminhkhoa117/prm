import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/app_constants.dart';

/// PayOS Payment Service
/// Tài liệu: https://payos.vn/docs
class PayOSService {
  static const String _baseUrl = AppConstants.payOSBaseUrl;
  static const String _clientId = AppConstants.payOSClientId;
  static const String _apiKey = AppConstants.payOSApiKey;
  static const String _checksumKey = AppConstants.payOSChecksumKey;

  // ============================================================
  // Tạo chữ ký HMAC-SHA256
  // ============================================================
  static String _createSignature(Map<String, dynamic> params) {
    // Sắp xếp theo alphabet và tạo chuỗi key=value&key=value
    final sortedKeys = params.keys.toList()..sort();
    final dataStr = sortedKeys
        .where((k) => params[k] != null)
        .map((k) => '$k=${params[k]}')
        .join('&');

    final key = utf8.encode(_checksumKey);
    final data = utf8.encode(dataStr);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(data);
    return digest.toString();
  }

  // ============================================================
  // Tạo mã đơn hàng (orderCode) từ timestamp
  // ============================================================
  static int generateOrderCode() {
    // PayOS yêu cầu orderCode là số nguyên < 9007199254740991
    // Dùng milliseconds epoch đảm bảo tính duy nhất
    final now = DateTime.now().millisecondsSinceEpoch;
    return now % 9007199254740991;
  }

  // ============================================================
  // Tạo lệnh thanh toán mới
  // ============================================================
  static Future<PayOSResponse> createPaymentRequest({
    required int orderCode,
    required int amount,          // Số tiền VND (nguyên)
    required String description,  // Tối đa 25 ký tự
    List<PayOSItem>? items,
  }) async {
    // Dữ liệu để tạo chữ ký (chỉ các trường bắt buộc theo tài liệu PayOS)
    final signatureData = {
      'amount': amount,
      'cancelUrl': AppConstants.payOSCancelUrl,
      'description': description,
      'orderCode': orderCode,
      'returnUrl': AppConstants.payOSReturnUrl,
    };

    final signature = _createSignature(signatureData);

    final body = {
      'orderCode': orderCode,
      'amount': amount,
      'description': description,
      'items': items?.map((i) => i.toMap()).toList() ?? [],
      'cancelUrl': AppConstants.payOSCancelUrl,
      'returnUrl': AppConstants.payOSReturnUrl,
      'signature': signature,
      'expiredAt': (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 1800, // 30 phút
    };

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/v2/payment-requests'),
        headers: {
          'Content-Type': 'application/json',
          'x-client-id': _clientId,
          'x-api-key': _apiKey,
        },
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));

      final data = json.decode(response.body) as Map<String, dynamic>;
      final code = data['code'] as String?;
      final desc = data['desc'] as String? ?? '';
      final responseData = data['data'] as Map<String, dynamic>?;

      if (code == '00' && responseData != null) {
        return PayOSResponse(
          success: true,
          orderCode: orderCode,
          checkoutUrl: responseData['checkoutUrl'] as String? ?? '',
          qrCodeUrl: responseData['qrCode'] as String? ?? '',
          paymentLinkId: responseData['paymentLinkId'] as String? ?? '',
        );
      } else {
        return PayOSResponse(success: false, errorMessage: desc);
      }
    } catch (e) {
      return PayOSResponse(success: false, errorMessage: 'Lỗi kết nối: $e');
    }
  }

  // ============================================================
  // Kiểm tra trạng thái thanh toán
  // ============================================================
  static Future<PayOSStatus> checkPaymentStatus(int orderCode) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/v2/payment-requests/$orderCode'),
        headers: {
          'x-client-id': _clientId,
          'x-api-key': _apiKey,
        },
      ).timeout(const Duration(seconds: 10));

      final data = json.decode(response.body) as Map<String, dynamic>;
      final code = data['code'] as String?;
      final responseData = data['data'] as Map<String, dynamic>?;

      if (code == '00' && responseData != null) {
        final status = responseData['status'] as String? ?? 'PENDING';
        return PayOSStatus(
          status: status,
          amountPaid: (responseData['amountPaid'] as num?)?.toInt() ?? 0,
        );
      }
      return const PayOSStatus(status: 'PENDING');
    } catch (e) {
      return const PayOSStatus(status: 'PENDING');
    }
  }

  // ============================================================
  // Hủy lệnh thanh toán
  // ============================================================
  static Future<bool> cancelPayment(int orderCode) async {
    final signatureData = {'orderCode': orderCode};
    final signature = _createSignature(signatureData);

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/v2/payment-requests/$orderCode/cancel'),
        headers: {
          'Content-Type': 'application/json',
          'x-client-id': _clientId,
          'x-api-key': _apiKey,
        },
        body: json.encode({'signature': signature}),
      ).timeout(const Duration(seconds: 10));

      final data = json.decode(response.body) as Map<String, dynamic>;
      return (data['code'] as String?) == '00';
    } catch (_) {
      return false;
    }
  }
}

// ============================================================
// Data Classes
// ============================================================

class PayOSResponse {
  final bool success;
  final int? orderCode;
  final String? checkoutUrl;
  final String? qrCodeUrl;
  final String? paymentLinkId;
  final String? errorMessage;

  PayOSResponse({
    required this.success,
    this.orderCode,
    this.checkoutUrl,
    this.qrCodeUrl,
    this.paymentLinkId,
    this.errorMessage,
  });
}

class PayOSStatus {
  final String status; // PENDING | PAID | CANCELLED | EXPIRED
  final int amountPaid;

  const PayOSStatus({required this.status, this.amountPaid = 0});

  bool get isPaid => status == 'PAID';
  bool get isCancelled => status == 'CANCELLED' || status == 'EXPIRED';
}

class PayOSItem {
  final String name;
  final int quantity;
  final int price;

  PayOSItem({required this.name, required this.quantity, required this.price});

  Map<String, dynamic> toMap() => {
    'name': name.length > 50 ? name.substring(0, 50) : name,
    'quantity': quantity,
    'price': price,
  };
}
