import 'package:firebase_auth/firebase_auth.dart';

/// Encapsulates Firebase Auth operations and maps errors to clear Turkish messages.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthFailure(
        'Giriş yapılırken beklenmeyen bir hata oluştu. Demo moduyla devam edebilirsiniz.',
      );
    }
  }

  Future<UserCredential> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final trimmedName = displayName.trim();
      if (trimmedName.isNotEmpty) {
        try {
          await credential.user?.updateDisplayName(trimmedName);
        } catch (_) {
          // Non-critical; displayName is also saved in UserProfile.
        }
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthFailure(
        'Kayıt olunurken beklenmeyen bir hata oluştu. Demo moduyla devam edebilirsiniz.',
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthFailure(
        'Şifre sıfırlama e-postası gönderilemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  static String mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'operation-not-allowed':
        return 'E-posta ile giriş henüz Firebase panelinde aktif değil, Demo moduyla devam edebilirsiniz.';
      case 'invalid-email':
        return 'Geçerli bir e-posta adresi girin.';
      case 'user-disabled':
        return 'Bu hesap devre dışı bırakılmış.';
      case 'user-not-found':
        return 'Bu e-posta adresine kayıtlı bir hesap bulunamadı.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta adresi veya şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kayıtlı. Giriş yapmayı deneyin.';
      case 'weak-password':
        return 'Şifreniz çok zayıf. En az 6 karakter kullanın.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar deneyin.';
      case 'network-request-failed':
        return 'İnternet bağlantınızı kontrol edip tekrar deneyin.';
      case 'channel-error':
        return 'Lütfen tüm zorunlu alanları eksiksiz doldurun.';
      default:
        return 'İşlem tamamlanamadı (${e.code}). Demo moduyla devam edebilirsiniz.';
    }
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
