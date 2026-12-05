import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_cubit.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_loading_view.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_event.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_state.dart';
import 'package:liftup/feature/auth/presentation/pages/login_page.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<StatefulWidget> createState() => _SettingPage();
}

class _SettingPage extends State<SettingPage> {
  bool _notificationsEnabled = true;
  String _selectedLanguage = 'English';

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Log out',
              style: TextStyle(color: context.colors.primary),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(AuthLogoutRequested());
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'This will permanently delete your account and profile data. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(color: context.colors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final userId = await SessionManager.getUserId();
      if (!mounted) return;
      context.read<AuthBloc>().add(
        AuthDeleteAccountRequested(localUserId: userId),
      );
    }
  }

  Future<void> _pickLanguage() async {
    const languages = ['English', 'Spanish', 'Hindi'];
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Select Language'),
        children: languages
            .map(
              (lang) => SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, lang),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(lang),
                    if (lang == _selectedLanguage)
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedTick02,
                        size: 18.sp,
                        color: context.colors.primary,
                      ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );

    if (picked != null && mounted) {
      setState(() => _selectedLanguage = picked);
    }
  }

  void _showInfoSheet(String title, String body) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10.h),
            Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.app.textSecondary,
                height: 1.5,
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentMode = context.watch<ThemeCubit>().state;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
          );
        } else if (state is AuthFailure) {
          context.read<ErrorCubit>().showError(state.error);
        }
      },
      builder: (context, state) {
        if (state is AuthLoading) {
          return const AppScaffold(
            body: AppLoadingView(
              title: 'Updating your account...',
              subtitle: null,
            ),
          );
        }

        return AppScaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Appearance
                _SectionTitle(title: 'Appearance'),
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(AppRadius.lg.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _AppearanceOption(
                          label: 'System',
                          mode: ThemeMode.system,
                          isSelected: currentMode == ThemeMode.system,
                          onTap: () => context.read<ThemeCubit>().setThemeMode(
                            ThemeMode.system,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _AppearanceOption(
                          label: 'Light',
                          mode: ThemeMode.light,
                          isSelected: currentMode == ThemeMode.light,
                          onTap: () => context.read<ThemeCubit>().setThemeMode(
                            ThemeMode.light,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _AppearanceOption(
                          label: 'Dark',
                          mode: ThemeMode.dark,
                          isSelected: currentMode == ThemeMode.dark,
                          onTap: () => context.read<ThemeCubit>().setThemeMode(
                            ThemeMode.dark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 22.h),

                // 2. App Settings
                _SectionTitle(title: 'App Settings'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedNotification02,
                      title: 'Notifications',
                      trailing: Switch.adaptive(
                        value: _notificationsEnabled,
                        activeTrackColor: context.colors.primary,
                        onChanged: (val) {
                          setState(() => _notificationsEnabled = val);
                        },
                      ),
                      onTap: () {
                        setState(
                          () => _notificationsEnabled = !_notificationsEnabled,
                        );
                      },
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedGlobe02,
                      title: 'Language',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedLanguage,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.app.textSecondary,
                              fontSize: 13.sp,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            size: 18.sp,
                            color: context.app.textSecondary,
                          ),
                        ],
                      ),
                      onTap: _pickLanguage,
                    ),
                  ],
                ),

                SizedBox(height: 22.h),

                // 3. Support & Legal
                _SectionTitle(title: 'Support & Legal'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedFile01,
                      title: 'Terms & Conditions',
                      onTap: () => _showInfoSheet(
                        'Terms & Conditions',
                        'By using LFTUP, you agree to use the app responsibly for personal fitness tracking and workout logging.',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedShield01,
                      title: 'Privacy Policy',
                      onTap: () => _showInfoSheet(
                        'Privacy Policy',
                        'LFTUP stores your workout logs locally and syncs your account profile securely with Firebase Authentication and Cloud Firestore.',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedHelpCircle,
                      title: 'Help & Support',
                      onTap: () => _showInfoSheet(
                        'Help & Support',
                        'Need help with your workouts or account? Contact us at abinashdeveloper0@gmail.com.',
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 22.h),

                // 4. Account (Logout & Delete Account)
                _SectionTitle(title: 'Account'),
                SizedBox(height: 10.h),
                _SettingsGroup(
                  children: [
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedLogout01,
                      title: 'Logout',
                      onTap: _confirmLogout,
                    ),
                    Divider(height: 1, color: context.app.border),
                    _SettingsTile(
                      icon: HugeIcons.strokeRoundedDelete02,
                      title: 'Delete Account',
                      isDestructive: true,
                      onTap: _confirmDeleteAccount,
                    ),
                  ],
                ),

                SizedBox(height: 24.h),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final Widget? trailing;
  final bool isDestructive;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? context.colors.error
        : context.colors.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        child: Row(
          children: [
            HugeIcon(
              icon: icon,
              size: 20.sp,
              color: isDestructive
                  ? context.colors.error
                  : context.colors.primary,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            trailing ??
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  size: 18.sp,
                  color: isDestructive
                      ? context.colors.error
                      : context.app.textSecondary,
                ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  final String label;
  final ThemeMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const _AppearanceOption({
    required this.label,
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 84.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md.r),
              border: Border.all(
                color: isSelected ? context.colors.primary : context.app.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((AppRadius.md - 1).r),
              child: Stack(
                children: [
                  if (mode == ThemeMode.system)
                    const Row(
                      children: [
                        Expanded(
                          child: _PhonePreviewHalf(isDark: false, isLeft: true),
                        ),
                        Expanded(
                          child: _PhonePreviewHalf(isDark: true, isLeft: false),
                        ),
                      ],
                    )
                  else
                    _PhonePreviewFull(isDark: mode == ThemeMode.dark),
                  if (isSelected)
                    Positioned(
                      left: 6.w,
                      bottom: 6.h,
                      child: Container(
                        width: 18.w,
                        height: 18.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedTick02,
                          size: 11.sp,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 13.sp,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected
                  ? context.colors.onSurface
                  : context.app.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhonePreviewFull extends StatelessWidget {
  final bool isDark;

  const _PhonePreviewFull({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurface : AppColors.lightBackground;
    final phoneBg = isDark ? AppColors.darkCard : AppColors.lightSurface;
    final bar = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final notch = isDark ? Colors.black : Colors.black87;

    return Container(
      color: bg,
      padding: EdgeInsets.only(top: 10.h, left: 10.w, right: 10.w),
      child: Container(
        decoration: BoxDecoration(
          color: phoneBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(10.r)),
          border: Border.all(color: bar, width: 1),
        ),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        child: Column(
          children: [
            Container(
              width: 18.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: notch,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              height: 8.h,
              decoration: BoxDecoration(
                color: bar,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 6.h),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(6.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhonePreviewHalf extends StatelessWidget {
  final bool isDark;
  final bool isLeft;

  const _PhonePreviewHalf({required this.isDark, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurface : AppColors.lightBackground;
    final phoneBg = isDark ? AppColors.darkCard : AppColors.lightSurface;
    final bar = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final notch = isDark ? Colors.black : Colors.black87;

    return Container(
      color: bg,
      padding: EdgeInsets.only(
        top: 10.h,
        left: isLeft ? 10.w : 0,
        right: isLeft ? 0 : 10.w,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: phoneBg,
          borderRadius: BorderRadius.only(
            topLeft: isLeft ? Radius.circular(10.r) : Radius.zero,
            topRight: isLeft ? Radius.zero : Radius.circular(10.r),
          ),
          border: Border(
            top: BorderSide(color: bar, width: 1),
            left: isLeft ? BorderSide(color: bar, width: 1) : BorderSide.none,
            right: isLeft ? BorderSide.none : BorderSide(color: bar, width: 1),
          ),
        ),
        padding: EdgeInsets.only(
          top: 6.h,
          left: isLeft ? 8.w : 0,
          right: isLeft ? 0 : 8.w,
        ),
        child: Column(
          crossAxisAlignment: isLeft
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              width: 9.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: notch,
                borderRadius: BorderRadius.only(
                  topLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  bottomLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  topRight: isLeft ? Radius.zero : Radius.circular(4.r),
                  bottomRight: isLeft ? Radius.zero : Radius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              height: 8.h,
              margin: EdgeInsets.only(
                left: isLeft ? 0 : 0,
                right: isLeft ? 0 : 0,
              ),
              decoration: BoxDecoration(
                color: bar,
                borderRadius: BorderRadius.only(
                  topLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  bottomLeft: isLeft ? Radius.circular(4.r) : Radius.zero,
                  topRight: isLeft ? Radius.zero : Radius.circular(4.r),
                  bottomRight: isLeft ? Radius.zero : Radius.circular(4.r),
                ),
              ),
            ),
            SizedBox(height: 6.h),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: isLeft ? Radius.circular(6.r) : Radius.zero,
                    topRight: isLeft ? Radius.zero : Radius.circular(6.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
