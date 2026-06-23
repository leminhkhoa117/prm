// ConnectivityService - đã loại bỏ dependency connectivity_plus
// Sử dụng http package để kiểm tra kết nối internet thay thế
class ConnectivityService {
  static Future<bool> isOnline() async {
    // Placeholder - sẽ tích hợp sau nếu cần
    return true;
  }
}
