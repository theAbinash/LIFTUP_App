import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/errors/error_cubit.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_loading_view.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_event.dart';
import 'package:liftup/feature/auth/presentation/bloc/auth_state.dart';
import 'package:liftup/feature/auth/presentation/pages/login_page.dart';
import 'package:liftup/feature/profile/presentation/pages/editProfile_page.dart';
import 'package:liftup/feature/profile/presentation/pages/setting_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<StatefulWidget> createState() => _ProfilePage();
}

class _ProfilePage extends State<ProfilePage> {
  int _selectedTabIndex = 1; // Default to 'Statistic' like reference

  final List<String> _tabs = const ['Training', 'Statistic', 'Challenges'];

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

  String _formatJoinedDate(DateTime? createdAt) {
    if (createdAt == null) return 'Joined recently';
    return 'Joined ${DateFormat('d MMM y').format(createdAt)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final displayName = (firebaseUser?.displayName?.trim().isNotEmpty ?? false)
        ? firebaseUser!.displayName!
        : 'LFTUP Athlete';
    final emailOrHandle = (firebaseUser?.email?.trim().isNotEmpty ?? false)
        ? firebaseUser!.email!
        : (firebaseUser?.phoneNumber ?? 'Active Member');
    final photoUrl = firebaseUser?.photoURL;
    final joinedText = _formatJoinedDate(firebaseUser?.metadata.creationTime);

    final bannerHeight = 190.h;
    final avatarRadius = 48.r;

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
          return AppScaffold(
            body: const AppLoadingView(
              title: 'Updating your account...',
              subtitle: null,
            ),
          );
        }

        return AppScaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                // Top cover banner + overlapping avatar
                SizedBox(
                  height: bannerHeight + avatarRadius,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      // Rounded bottom banner
                      ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(28.r),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: bannerHeight,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/images/loginpage_background_image.png',
                                fit: BoxFit.cover,
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      (isDark
                                              ? AppColors.darkBackground
                                              : AppColors.primary)
                                          .withValues(
                                            alpha: isDark ? 0.55 : 0.35,
                                          ),
                                      AppColors.darkBackground.withValues(
                                        alpha: 0.78,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Floating top action buttons
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 10.h,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _BannerCircleButton(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    PageRouteBuilder(
                                      pageBuilder: (_, __, ___) =>
                                          EditProfilePage(),
                                      transitionDuration: Duration.zero,
                                      reverseTransitionDuration: Duration.zero,
                                    ),
                                  );
                                },
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedEdit02,
                                  size: 20.sp,
                                  color: Colors.white,
                                ),
                              ),
                              Row(
                                children: [
                                  _BannerCircleButton(
                                    onTap: () {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text('Coming soon!'),
                                          ),
                                        );
                                    },
                                    child: HugeIcon(
                                      icon: HugeIcons.strokeRoundedFlash,
                                      size: 20.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  _BannerCircleButton(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        PageRouteBuilder(
                                          pageBuilder: (_, __, ___) =>
                                              SettingPage(),
                                          transitionDuration: Duration.zero,
                                          reverseTransitionDuration:
                                              Duration.zero,
                                        ),
                                      );
                                    },
                                    child: HugeIcon(
                                      icon: HugeIcons.strokeRoundedSettings01,
                                      size: 20.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Centered overlapping avatar
                      Positioned(
                        top: bannerHeight - avatarRadius,
                        child: Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.scaffoldBackgroundColor,
                            border: Border.all(
                              color: context.app.border,
                              width: 1.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: avatarRadius - 4.w,
                            backgroundColor: context.app.card,
                            backgroundImage: photoUrl != null
                                ? NetworkImage(photoUrl)
                                : null,
                            child: photoUrl == null
                                ? HugeIcon(
                                    icon: HugeIcons.strokeRoundedUser,
                                    size: 38.sp,
                                    color: context.colors.primary,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 12.h),

                // User Name
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                SizedBox(height: 8.h),

                // Email / Handle + Joined Date
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 14.w,
                    runSpacing: 6.h,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedMail01,
                            size: 16.sp,
                            color: context.colors.primary,
                          ),
                          SizedBox(width: 5.w),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: 165.w),
                            child: Text(
                              emailOrHandle,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 12.sp,
                                color: context.app.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedClock01,
                            size: 16.sp,
                            color: AppColors.secondary,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            joinedText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12.sp,
                              color: context.app.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 12.h),

                // Bio / Tagline
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 28.w),
                  child: Text(
                    'Balance work, life, & training while building healthy habits that fit into my routine.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13.sp,
                      color: context.app.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),

                SizedBox(height: 22.h),

                // Segmented Tab Bar (Training | Statistic | Challenges)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: context.app.card,
                      borderRadius: BorderRadius.circular(28.r),
                      border: Border.all(color: context.app.border),
                    ),
                    child: Row(
                      children: List.generate(_tabs.length, (index) {
                        final isSelected = _selectedTabIndex == index;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _selectedTabIndex = index);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: EdgeInsets.symmetric(vertical: 10.h),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? context.colors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24.r),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _tabs[index],
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? context.colors.onPrimary
                                      : context.app.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                SizedBox(height: 20.h),

                // Selected Tab Content
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: _ProfileTabCard(selectedIndex: _selectedTabIndex),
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

class _BannerCircleButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _BannerCircleButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22.r),
      child: Container(
        width: 38.w,
        height: 38.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: child,
      ),
    );
  }
}

class _BannerMenuButton extends StatelessWidget {
  final VoidCallback onLogout;
  final VoidCallback onDelete;

  const _BannerMenuButton({required this.onLogout, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38.w,
      height: 38.w,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        icon: HugeIcon(
          icon: HugeIcons.strokeRoundedMoreVertical,
          size: 20.sp,
          color: Colors.white,
        ),
        onSelected: (value) {
          if (value == 'logout') {
            onLogout();
          } else if (value == 'delete') {
            onDelete();
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'logout',
            child: Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedLogout01,
                  size: 20.sp,
                  color: context.colors.onSurface,
                ),
                SizedBox(width: 10.w),
                const Text('Logout'),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedDelete02,
                  size: 20.sp,
                  color: context.colors.error,
                ),
                SizedBox(width: 10.w),
                Text(
                  'Delete Account',
                  style: TextStyle(color: context.colors.error),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTabCard extends StatelessWidget {
  final int selectedIndex;

  const _ProfileTabCard({required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (icon, title, subtitle) = switch (selectedIndex) {
      0 => (
        HugeIcons.strokeRoundedDumbbell01,
        'Training Overview',
        'Your active routines and weekly split will appear here.',
      ),
      1 => (
        HugeIcons.strokeRoundedAnalytics01,
        'Workout Statistics',
        'Track your volume, consistency, and personal records.',
      ),
      _ => (
        HugeIcons.strokeRoundedAward01,
        'Challenges & Milestones',
        'Stay consistent to unlock streaks and fitness milestones.',
      ),
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: HugeIcon(
              icon: icon,
              size: 24.sp,
              color: context.colors.primary,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
              fontSize: 13.sp,
            ),
          ),
        ],
      ),
    );
  }
}
