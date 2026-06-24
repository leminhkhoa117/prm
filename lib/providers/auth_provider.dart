import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum AuthStatus { authenticated, unauthenticated, authenticating }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  AuthStatus _status = AuthStatus.authenticating;
  User? _user;
  String? _userFullName;
  String? _userAddress;
  String? _userPhoneNumber;
  String? _role;
  String? _avatarUrl;
  bool _isUploadingAvatar = false;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  AuthStatus get status => _status;
  User? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String get userFullName =>
      _userFullName ?? _user?.email?.split('@').first ?? 'Người dùng ẩn danh';
  String? get userAddress => _userAddress;
  String? get userPhoneNumber => _userPhoneNumber;
  String? get role => _role;
  bool get isAdmin => _role == 'admin';
  String? get avatarUrl => _avatarUrl;
  bool get isUploadingAvatar => _isUploadingAvatar;

  // Lắng nghe thay đổi trạng thái đăng nhập từ Firebase
  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      _userFullName = null;
      _userAddress = null;
      _userPhoneNumber = null;
      _role = null;
      _avatarUrl = null;
      notifyListeners();
    } else {
      _user = firebaseUser;
      _status = AuthStatus.authenticated;
      // Truy vấn thông tin hồ sơ từ Firestore
      try {
        final doc =
            await _firestore.collection('users').doc(firebaseUser.uid).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          _userFullName = data['fullName'] as String?;
          _userAddress = data['address'] as String?;
          _userPhoneNumber = data['phoneNumber'] as String?;
          _role = data['role'] as String?;
          _avatarUrl = data['avatarUrl'] as String?;
        }
      } catch (e) {
        debugPrint('Lỗi truy vấn hồ sơ người dùng: $e');
      }
      notifyListeners();
    }
  }

  // Đăng nhập bằng Email và Mật khẩu
  Future<bool> signIn(String email, String password) async {
    try {
      _status = AuthStatus.authenticating;
      notifyListeners();
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      rethrow;
    }
  }

  // Đăng nhập bằng Google
  Future<bool> signInWithGoogle() async {
    try {
      _status = AuthStatus.authenticating;
      notifyListeners();

      // Đảm bảo đăng xuất khỏi Google trước để luôn hiện bảng chọn tài khoản
      final googleSignIn = GoogleSignIn();
      await googleSignIn.signOut();

      // 1. Kích hoạt luồng xác thực Google
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return false;
      }

      // 2. Lấy chi tiết xác thực từ yêu cầu
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 3. Tạo một thông tin xác thực mới cho Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Đăng nhập vào Firebase bằng thông tin xác thực
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // Kiểm tra xem user đã tồn tại trong Firestore chưa
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        if (!userDoc.exists) {
          // Nếu chưa, tạo profile mặc định
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'fullName': user.displayName ?? 'Người dùng Google',
            'phoneNumber': user.phoneNumber ?? '',
            'email': user.email ?? '',
            'role': 'customer',
            'created_at': FieldValue.serverTimestamp(),
          });
        }
      }

      return true;
    } catch (e) {
      debugPrint('Lỗi đăng nhập Google: $e');
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      rethrow;
    }
  }

  // Đăng ký tài khoản mới kèm hồ sơ người dùng trên Firestore
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      _status = AuthStatus.authenticating;
      notifyListeners();

      // 1. Tạo tài khoản Authentication
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        // 2. Ghi thông tin chi tiết vào Firestore collection 'users'
        await _firestore.collection('users').doc(firebaseUser.uid).set({
          'uid': firebaseUser.uid,
          'fullName': fullName,
          'phoneNumber': phoneNumber,
          'email': email,
          'role': 'customer', // Mặc định là customer
          'created_at': FieldValue.serverTimestamp(),
        });

        _userFullName = fullName;
      }

      return true;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      rethrow;
    }
  }

  // Cập nhật thông tin hồ sơ
  Future<bool> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
  }) async {
    if (_user == null) return false;
    try {
      final Map<String, dynamic> updates = {};
      if (fullName != null) updates['fullName'] = fullName;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (address != null) updates['address'] = address;

      if (updates.isEmpty) return true;

      await _firestore.collection('users').doc(_user!.uid).update(updates);

      if (fullName != null) _userFullName = fullName;
      if (phoneNumber != null) _userPhoneNumber = phoneNumber;
      if (address != null) _userAddress = address;

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Lỗi cập nhật hồ sơ: $e');
      return false;
    }
  }

  /// Upload ảnh đại diện lên Firebase Storage và cập nhật Firestore
  Future<bool> uploadAvatar(File imageFile) async {
    if (_user == null) return false;
    try {
      _isUploadingAvatar = true;
      notifyListeners();

      // 1. Tạo reference trên Firebase Storage: avatars/<uid>.jpg
      final ref = _storage.ref().child('avatars/${_user!.uid}.jpg');

      // 2. Upload file với metadata
      final uploadTask = ref.putFile(
        imageFile,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      // Chờ upload xong
      final snapshot = await uploadTask;

      // 3. Lấy download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // 4. Lưu URL vào Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'avatarUrl': downloadUrl,
      });

      // 5. Cập nhật state local
      _avatarUrl = downloadUrl;

      return true;
    } catch (e) {
      debugPrint('Lỗi upload avatar: $e');
      return false;
    } finally {
      _isUploadingAvatar = false;
      notifyListeners();
    }
  }

  /// Xóa ảnh đại diện
  Future<bool> removeAvatar() async {
    if (_user == null || _avatarUrl == null) return false;
    try {
      _isUploadingAvatar = true;
      notifyListeners();

      // Xóa file trên Storage
      try {
        await _storage.ref().child('avatars/${_user!.uid}.jpg').delete();
      } catch (_) {
        // Bỏ qua nếu file không tồn tại
      }

      // Xóa URL trong Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'avatarUrl': FieldValue.delete(),
      });

      _avatarUrl = null;
      return true;
    } catch (e) {
      debugPrint('Lỗi xóa avatar: $e');
      return false;
    } finally {
      _isUploadingAvatar = false;
      notifyListeners();
    }
  }

  // Đăng xuất
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await GoogleSignIn().signOut();
    } catch (e) {
      debugPrint('Lỗi khi đăng xuất: $e');
    }
  }
}
