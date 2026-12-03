import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/core/widgets/custom_textformfield.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_event.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_state.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';

class PhoneAuthPage extends StatefulWidget {
  const PhoneAuthPage({super.key});

  @override
  State<PhoneAuthPage> createState() => _PhoneAuthPageState();
}

class _PhoneAuthPageState extends State<PhoneAuthPage> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  String? _verificationId;
  int? _resendToken;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(title: const Text('Phone Sign-In')),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) async {
          if (state is AuthPhoneCodeSent) {
            setState(() {
              _verificationId = state.verificationId;
              _resendToken = state.resendToken;
            });
          } else if (state is AuthSuccess) {
            if (state.user.id != null) {
              await SessionManager.saveUserId(state.user.id!);
            }
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
              (route) => false,
            );
          } else if (state is AuthFailure) {
            context.read<ErrorCubit>().showError(state.error);
          }
        },
        builder: (context, state) {
          if (state is AuthLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phone Number (with country code)',
                  style: theme.textTheme.labelLarge,
                ),
                SizedBox(height: 5.h),
                CustomTextformfield(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  hintText: '+91 9876543210',
                  onChanged: (_) => setState(() {}),
                ),
                if (_verificationId != null) ...[
                  SizedBox(height: 20.h),
                  Text('Verification Code (OTP)', style: theme.textTheme.labelLarge),
                  SizedBox(height: 5.h),
                  CustomTextformfield(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    hintText: '6-digit code',
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  height: 40.h,
                  child: ElevatedButton(
                    onPressed: _verificationId == null
                        ? (_phoneController.text.trim().isNotEmpty
                            ? () {
                                context.read<AuthBloc>().add(
                                      AuthPhoneCodeRequested(
                                        _phoneController.text.trim(),
                                      ),
                                    );
                              }
                            : null)
                        : (_otpController.text.trim().isNotEmpty
                            ? () {
                                context.read<AuthBloc>().add(
                                      AuthPhoneOtpVerified(
                                        _verificationId!,
                                        _otpController.text.trim(),
                                      ),
                                    );
                              }
                            : null),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      disabledBackgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      _verificationId == null ? 'Send OTP' : 'Verify & Continue',
                      style: TextStyle(fontSize: 16.sp, color: Colors.white),
                    ),
                  ),
                ),
                if (_verificationId != null) ...[
                  SizedBox(height: 12.h),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        context.read<AuthBloc>().add(
                              AuthPhoneCodeRequested(
                                _phoneController.text.trim(),
                                forceResendingToken: _resendToken,
                              ),
                            );
                      },
                      child: const Text('Resend OTP'),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
