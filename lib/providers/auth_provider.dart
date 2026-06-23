import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

enum AuthStatus { authenticated, unauthenticated, authenticating }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  AuthStatus _status = AuthStatus.unauthenticated;
  User? _user;
  String? _userFullName;
  String? _role;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  AuthStatus get status => _status;
  User? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  String get userFullName => _userFullName ?? _user?.email?.split('@').first ?? 'Người dùng ẩn danh';
  String? get role => _role;
  bool get isAdmin => _role == 'admin';

  // Lắng nghe thay đổi trạng thái đăng nhập từ Firebase
  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      _userFullName = null;
      _role = null;
      notifyListeners();
    } else {
      _user = firebaseUser;
      _status = AuthStatus.authenticated;
      // Truy vấn thông tin Họ tên từ Firestore
      try {
        final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
        if (doc.exists && doc.data() != null) {
          _userFullName = doc.data()!['fullName'] as String?;
          _role = doc.data()!['role'] as String?;
        }
      } catch (e) {
        print("Lỗi truy vấn hồ sơ người dùng: $e");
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

  // Đăng xuất
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
