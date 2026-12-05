import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  AuthLoginRequested(this.email, this.password);

  @override
  List<Object?> get props => [email, password];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthDeleteAccountRequested extends AuthEvent {
  final int? localUserId;

  AuthDeleteAccountRequested({this.localUserId});

  @override
  List<Object?> get props => [localUserId];
}

class AuthCheckStatus extends AuthEvent {}

class AuthUserRegister extends AuthEvent {
  final String email;
  final String password;
  final String username;

  AuthUserRegister(this.email, this.password, this.username);

  @override
  List<Object?> get props => [email, password, username];
}

class AuthGoogleSignInRequested extends AuthEvent {}

class AuthPhoneCodeRequested extends AuthEvent {
  final String phoneNumber;
  final int? forceResendingToken;

  AuthPhoneCodeRequested(this.phoneNumber, {this.forceResendingToken});

  @override
  List<Object?> get props => [phoneNumber, forceResendingToken];
}

class AuthPhoneOtpVerified extends AuthEvent {
  final String verificationId;
  final String smsCode;

  AuthPhoneOtpVerified(this.verificationId, this.smsCode);

  @override
  List<Object?> get props => [verificationId, smsCode];
}

class AuthPasswordResetRequested extends AuthEvent {
  final String email;

  AuthPasswordResetRequested(this.email);

  @override
  List<Object?> get props => [email];
}
