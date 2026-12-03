import 'package:liftup/feature/auth/domain/entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> login(String personEmail, String personUserPassword);
  Future<int> register(UserEntity user);
  Future<UserEntity> signInWithGoogle();
  Future<void> requestPhoneCode({
    required String phoneNumber,
    required void Function(UserEntity user) onAutoVerified,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String message) onError,
    int? forceResendingToken,
  });
  Future<UserEntity> verifyPhoneCode(String verificationId, String smsCode);
  Future<void> sendPasswordResetEmail(String email);
  Future<UserEntity?> getCurrentUser();
  Future<void> logout();
  Future<int> deleteUser(int id);
}