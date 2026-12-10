import 'package:firebase_auth/firebase_auth.dart';
import 'package:liftup/core/services/firebase_auth_service.dart';
import 'package:liftup/core/services/firestore_service.dart';
import 'package:liftup/feature/auth/data/datasources/auth_local_data_source.dart';
import 'package:liftup/feature/auth/domain/entities/user_entity.dart';
import 'package:liftup/feature/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource localDataSource;
  final FirebaseAuthService firebaseAuthService;

  AuthRepositoryImpl({
    required this.localDataSource,
    required this.firebaseAuthService,
  });

  static int localIdFromUid(String uid) {
    final masked = uid.hashCode & 0x7fffffff;
    return masked == 0 ? 1 : masked;
  }

  UserEntity _mapFirebaseUser(User user, {String? fallbackName}) {
    final name = (user.displayName != null && user.displayName!.isNotEmpty)
        ? user.displayName!
        : (fallbackName ?? user.email ?? user.phoneNumber ?? 'LFTUP User');
    return UserEntity(
      id: localIdFromUid(user.uid),
      firebaseUid: user.uid,
      personUserName: name,
      personEmail: user.email ?? '',
      personUserPassword: '',
      phoneNumber: user.phoneNumber,
    );
  }

  @override
  Future<UserEntity> login(
    String personEmail,
    String personUserPassword,
  ) async {
    final credential = await firebaseAuthService.signInWithEmail(
      email: personEmail,
      password: personUserPassword,
    );
    final user = credential.user;
    if (user == null) {
      throw Exception('Login failed: no user returned.');
    }
    return _mapFirebaseUser(user);
  }

  @override
  Future<int> register(UserEntity user) async {
    final credential = await firebaseAuthService.signUpWithEmail(
      email: user.personEmail,
      password: user.personUserPassword,
      username: user.personUserName,
    );
    final fbUser = credential.user;
    if (fbUser == null) {
      throw Exception('Registration failed: no user returned.');
    }
    return localIdFromUid(fbUser.uid);
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    final credential = await firebaseAuthService.signInWithGoogle();
    final user = credential.user;
    if (user == null) {
      throw Exception('Google Sign-In failed: no user returned.');
    }
    return _mapFirebaseUser(user);
  }

  @override
  Future<void> requestPhoneCode({
    required String phoneNumber,
    required void Function(UserEntity user) onAutoVerified,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String message) onError,
    int? forceResendingToken,
  }) async {
    await firebaseAuthService.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      forceResendingToken: forceResendingToken,
      onAutoVerified: (credential) {
        final user = credential.user;
        if (user != null) {
          onAutoVerified(_mapFirebaseUser(user));
        } else {
          onError('Phone verification failed: no user returned.');
        }
      },
      onCodeSent: onCodeSent,
      onVerificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Phone verification failed.');
      },
    );
  }

  @override
  Future<UserEntity> verifyPhoneCode(
    String verificationId,
    String smsCode,
  ) async {
    final credential = await firebaseAuthService.verifySmsCode(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final user = credential.user;
    if (user == null) {
      throw Exception('OTP verification failed: no user returned.');
    }
    return _mapFirebaseUser(user);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await firebaseAuthService.sendPasswordResetEmail(email);
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final user = firebaseAuthService.currentUser;
    if (user != null) {
      return _mapFirebaseUser(user);
    }
    return await localDataSource.getCachedUser();
  }

  @override
  Future<void> logout() async {
    await firebaseAuthService.signOut();
    await localDataSource.logout();
  }

  @override
  Future<int> deleteUser(int id) async {
    final user = firebaseAuthService.currentUser;
    if (user != null) {
      try {
        await FirestoreService().deleteUser(user.uid);
        await user.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == 'requires-recent-login') {
          throw Exception(
            'Please log out and sign in again before deleting your account.',
          );
        }
        throw Exception(e.message ?? 'Failed to delete account.');
      }
      await firebaseAuthService.signOut();
    }
    await localDataSource.logout();
    return await localDataSource.deleteUser(id);
  }
}
