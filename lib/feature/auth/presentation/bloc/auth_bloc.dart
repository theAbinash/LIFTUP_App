import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liftup/core/services/firebase_auth_service.dart';
import 'package:liftup/core/utils/logger.dart';
import 'package:liftup/feature/auth/domain/entities/user_entity.dart';
import 'package:liftup/feature/auth/domain/repositories/auth_repository.dart';

import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc(this.authRepository) : super(AuthInitial()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthDeleteAccountRequested>(_onDeleteAccountRequested);
    on<AuthCheckStatus>(_onCheckStatus);
    on<AuthUserRegister>(_onUserRegister);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthPhoneCodeRequested>(_onPhoneCodeRequested);
    on<AuthPhoneOtpVerified>(_onPhoneOtpVerified);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
  }

  Future<void> _onUserRegister(
    AuthUserRegister event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final user = UserEntity(
        personUserName: event.username,
        personEmail: event.email,
        personUserPassword: event.password,
      );

      final userId = await authRepository.register(user);

      final registeredUser = UserEntity(
        id: userId,
        personUserName: event.username,
        personEmail: event.email,
        personUserPassword: '',
      );
      emit(AuthSuccess(registeredUser));
    } catch (e) {
      emit(AuthFailure('Registration failed: ${e.toString()}'));
      AppLogger.error('Error: ${e.toString()}');
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.login(event.email, event.password);
      emit(AuthSuccess(user));
    } catch (e) {
      emit(AuthFailure('Login failed: ${e.toString()}'));
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.signInWithGoogle();
      emit(AuthSuccess(user));
    } on GoogleSignInCanceledException {
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthFailure('Google Sign-In failed: ${e.toString()}'));
      AppLogger.error('Google Sign-In error: ${e.toString()}');
    }
  }

  Future<void> _onPhoneCodeRequested(
    AuthPhoneCodeRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final completer = Completer<AuthState>();

    try {
      await authRepository.requestPhoneCode(
        phoneNumber: event.phoneNumber,
        forceResendingToken: event.forceResendingToken,
        onAutoVerified: (user) {
          if (!completer.isCompleted) {
            completer.complete(AuthSuccess(user));
          }
        },
        onCodeSent: (verificationId, resendToken) {
          if (!completer.isCompleted) {
            completer.complete(
              AuthPhoneCodeSent(verificationId, resendToken: resendToken),
            );
          }
        },
        onError: (message) {
          if (!completer.isCompleted) {
            completer.complete(AuthFailure(message));
          }
        },
      );

      final resultState = await completer.future;
      emit(resultState);
    } catch (e) {
      emit(AuthFailure('Phone verification failed: ${e.toString()}'));
    }
  }

  Future<void> _onPhoneOtpVerified(
    AuthPhoneOtpVerified event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authRepository.verifyPhoneCode(
        event.verificationId,
        event.smsCode,
      );
      emit(AuthSuccess(user));
    } catch (e) {
      emit(AuthFailure('OTP verification failed: ${e.toString()}'));
    }
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await authRepository.sendPasswordResetEmail(event.email);
      emit(AuthPasswordResetSent(event.email));
    } catch (e) {
      emit(AuthFailure('Password reset failed: ${e.toString()}'));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await authRepository.logout();
    emit(AuthUnauthenticated());
  }

  Future<void> _onDeleteAccountRequested(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await authRepository.deleteUser(event.localUserId ?? 0);
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthFailure('Account deletion failed: ${e.toString()}'));
      AppLogger.error('Delete account error: ${e.toString()}');
    }
  }

  Future<void> _onCheckStatus(
    AuthCheckStatus event,
    Emitter<AuthState> emit,
  ) async {
    final user = await authRepository.getCurrentUser();
    if (user != null) {
      emit(AuthSuccess(user));
    } else {
      emit(AuthUnauthenticated());
    }
  }
}
