import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

class ExercisePopupMenu extends StatelessWidget {
  final String? exerciseTitle;
  final bool isInSuperset;
  final VoidCallback? onReorder;
  final VoidCallback? onReplace;
  final VoidCallback? onAddToSuperset;
  final VoidCallback? onRemove;

  const ExercisePopupMenu({
    super.key,
    this.exerciseTitle,
    this.isInSuperset = false,
    this.onReorder,
    this.onReplace,
    this.onAddToSuperset,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        HapticFeedback.selectionClick();
        _open(context);
      },
      icon: HugeIcon(
        icon: HugeIcons.strokeRoundedMoreVertical,
        size: 20.sp,
        color: context.app.textSecondary,
      ),
      splashRadius: 20,
    );
  }

  void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;

        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: sheetCtx.app.card.withValues(alpha: isDark ? 0.92 : 0.96),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.6),
                    width: 0.8,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle
                      Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                      if (exerciseTitle != null &&
                          exerciseTitle!.trim().isNotEmpty) ...[
                        SizedBox(height: 14.h),
                        Text(
                          exerciseTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                      SizedBox(height: 14.h),

                      // Grouped Primary Actions
                      Container(
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border.withValues(
                            alpha: isDark ? 0.25 : 0.28,
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ActionTile(
                              icon: HugeIcons.strokeRoundedArrowUpDown,
                              title: 'Reorder Exercises',
                              subtitle: 'Change exercise sequence',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                onReorder?.call();
                              },
                            ),
                            Divider(
                              height: 0.6,
                              thickness: 0.6,
                              indent: 52.w,
                              color: sheetCtx.app.border.withValues(alpha: 0.6),
                            ),
                            _ActionTile(
                              icon: HugeIcons.strokeRoundedExchange01,
                              title: 'Replace Exercise',
                              subtitle: 'Swap with another movement',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                onReplace?.call();
                              },
                            ),
                            Divider(
                              height: 0.6,
                              thickness: 0.6,
                              indent: 52.w,
                              color: sheetCtx.app.border.withValues(alpha: 0.6),
                            ),
                            _ActionTile(
                              icon: HugeIcons.strokeRoundedLayers01,
                              title: isInSuperset
                                  ? 'Remove from Superset'
                                  : 'Add to Superset',
                              subtitle: isInSuperset
                                  ? 'Unlink paired exercise'
                                  : 'Pair back-to-back with another exercise',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                onAddToSuperset?.call();
                              },
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 10.h),

                      // Separated Destructive Action
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _ActionTile(
                          icon: HugeIcons.strokeRoundedDelete02,
                          title: 'Remove Exercise',
                          color: AppColors.error,
                          showChevron: false,
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(sheetCtx);
                            onRemove?.call();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatefulWidget {
  final dynamic icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final bool showChevron;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.color,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = widget.color ?? context.colors.onSurface;
    final iconBg = widget.color != null
        ? widget.color!.withValues(alpha: 0.14)
        : context.colors.primary.withValues(alpha: 0.12);
    final iconColor = widget.color ?? context.colors.primary;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                alignment: Alignment.center,
                child: HugeIcon(icon: widget.icon, size: 17.sp, color: iconColor),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: fg,
                        letterSpacing: -0.15,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      SizedBox(height: 1.h),
                      Text(
                        widget.subtitle!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.showChevron)
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  size: 16.sp,
                  color: context.app.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
