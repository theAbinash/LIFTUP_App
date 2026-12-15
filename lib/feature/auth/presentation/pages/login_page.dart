import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/validators.dart';
import 'package:liftup/core/widgets/app_loading_view.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_event.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_state.dart';
import 'package:liftup/feature/auth/presentation/pages/signup_page.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/onboarding/presentation/pages/onboarding_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<StatefulWidget> createState() => _LoginPage();
}

class _LoginPage extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _obscurePassword = true;
  bool _submitted = false;

  bool get isFormValid =>
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  InputDecoration _pillDecoration({
    required BuildContext context,
    required String hintText,
    required List<List<dynamic>> prefixIcon,
    Widget? suffixIcon,
  }) {
    final radius = BorderRadius.circular(AppRadius.lg.r);
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: context.app.textSecondary, fontSize: 14.sp),
      prefixIcon: Padding(
        padding: EdgeInsets.all(12.w),
        child: HugeIcon(
          icon: prefixIcon,
          color: context.colors.primary,
          size: 20.sp,
        ),
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: context.app.card,
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: context.app.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: context.app.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: context.colors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: context.colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: context.colors.error, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppScaffold(
      resizeToAvoidBottomInset: true,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) async {
          if (state is AuthSuccess) {
            if (state.user.id != null) {
              await SessionManager.saveUserId(state.user.id!);
            }
            final onboarded = await SessionManager.hasCompletedOnboarding();
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    onboarded ? const HomeLayoutPage() : const OnboardingPage(),
              ),
              (route) => false,
            );
          } else if (state is AuthPasswordResetSent) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Password reset email sent to ${state.email}'),
              ),
            );
          } else if (state is AuthFailure) {
            context.read<ErrorCubit>().showError(state.error);
          }
        },
        builder: (context, state) {
          if (state is AuthLoading) {
            return const AppLoadingView(
              title: 'Signing you in...',
              subtitle: 'Preparing your LFTUP dashboard.',
            );
          }

          return Stack(
            children: [
              SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: 22.w,
                    vertical: 16.h,
                  ),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _submitted
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top-left app logo
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm.r),
                          child: Image.asset(
                            isDark
                                ? 'assets/images/logo_black_bg.png'
                                : 'assets/images/logo_white_bg.png',
                            height: 44.h,
                            fit: BoxFit.contain,
                          ),
                        ),

                        SizedBox(height: 52.h),

                        Text(
                          'Welcome Back!',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Log in to continue your training.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13.sp,
                            color: context.app.textSecondary,
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // Email
                        TextFormField(
                          controller: _emailController,
                          style: theme.textTheme.bodyLarge,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          validator: Validators.validateEmail,
                          decoration: _pillDecoration(
                            context: context,
                            hintText: 'Your Email',
                            prefixIcon: HugeIcons.strokeRoundedMail01,
                          ),
                        ),

                        SizedBox(height: 14.h),

                        // Password
                        TextFormField(
                          controller: _passwordController,
                          style: theme.textTheme.bodyLarge,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                          validator: Validators.validatePassword,
                          decoration: _pillDecoration(
                            context: context,
                            hintText: 'Your Password',
                            prefixIcon: HugeIcons.strokeRoundedLock,
                            suffixIcon: IconButton(
                              icon: HugeIcon(
                                icon: _obscurePassword
                                    ? HugeIcons.strokeRoundedViewOff
                                    : HugeIcons.strokeRoundedView,
                                color: context.app.textSecondary,
                                size: 20.sp,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ),
                        ),

                        SizedBox(height: 14.h),

                        // Remember Me + Forgot Password
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 24.w,
                                  height: 24.w,
                                  child: Checkbox(
                                    value: _rememberMe,
                                    activeColor: context.colors.primary,
                                    checkColor: context.colors.onPrimary,
                                    side: BorderSide(color: context.app.border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4.r),
                                    ),
                                    onChanged: (val) {
                                      setState(
                                        () => _rememberMe = val ?? false,
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'Remember Me.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12.sp,
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () {
                                final emailText = _emailController.text.trim();
                                if (emailText.isEmpty) {
                                  context.read<ErrorCubit>().showError(
                                    'Enter your email address first.',
                                  );
                                  return;
                                }
                                context.read<AuthBloc>().add(
                                  AuthPasswordResetRequested(emailText),
                                );
                              },
                              child: Text(
                                'Forgot Password?',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12.sp,
                                  color: context.colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 28.h),

                        // Login pill button
                        SizedBox(
                          width: double.infinity,
                          height: 46.h,
                          child: ElevatedButton(
                            onPressed: isFormValid
                                ? () {
                                    if (!_submitted) {
                                      setState(() => _submitted = true);
                                    }
                                    if (_formKey.currentState!.validate()) {
                                      context.read<AuthBloc>().add(
                                        AuthLoginRequested(
                                          _emailController.text.trim(),
                                          _passwordController.text,
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.primary,
                              disabledBackgroundColor: context.app.border,
                              foregroundColor: context.colors.onPrimary,
                              disabledForegroundColor:
                                  context.app.textSecondary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28.r),
                              ),
                            ),
                            child: Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 26.h),

                        // "or" divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: context.app.border,
                                thickness: 1,
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12.w),
                              child: Text(
                                'or',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: context.app.textSecondary,
                                  fontSize: 13.sp,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: context.app.border,
                                thickness: 1,
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 22.h),

                        // Circular social sign-in buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _SocialCircleButton(
                              onTap: () {
                                context.read<AuthBloc>().add(
                                  AuthGoogleSignInRequested(),
                                );
                              },
                              child: SvgPicture.asset(
                                'assets/svg/google_logo.svg',
                                width: 22.w,
                                height: 22.w,
                              ),
                            ),
                            SizedBox(width: 20.w),
                            _SocialCircleButton(
                              onTap: () {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Phone sign-in is coming soon!',
                                      ),
                                    ),
                                  );
                              },
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedSmartPhone01,
                                size: 22.sp,
                                color: context.colors.onSurface,
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 30.h),

                        // Bottom "Don't have an Account yet? Sign Up"
                        Center(
                          child: RichText(
                            text: TextSpan(
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 13.sp,
                                color: context.app.textSecondary,
                              ),
                              children: [
                                const TextSpan(
                                  text: "Don't have an Account yet? ",
                                ),
                                TextSpan(
                                  text: 'Sign Up',
                                  style: TextStyle(
                                    color: context.colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const SignupPage(),
                                        ),
                                      );
                                    },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SocialCircleButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _SocialCircleButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26.r),
      child: Container(
        width: 48.w,
        height: 48.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.app.card,
          shape: BoxShape.circle,
          border: Border.all(color: context.app.border),
        ),
        child: child,
      ),
    );
  }
}
