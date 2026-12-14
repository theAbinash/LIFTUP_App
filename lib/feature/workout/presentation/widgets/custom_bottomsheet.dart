import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/workout/domain/entities/bottom_sheet_menu.dart';

class CustomBottomsheet extends StatelessWidget {
  final String title;
  final List<BottomSheetMenu> items;
  final double initialHeight;
  final double minHeight;
  final double maxHeight;

  const CustomBottomsheet({
    super.key,
    required this.title,
    required this.items,
    this.initialHeight = 0.8,
    this.minHeight = 0.4,
    this.maxHeight = 0.95,
  });

  bool _isDestructive(BottomSheetMenu item) =>
      item.color == Colors.red || item.color == AppColors.error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final regularItems = items.where((i) => !_isDestructive(i)).toList();
    final destructiveItems = items.where(_isDestructive).toList();

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: context.app.card.withValues(alpha: isDark ? 0.92 : 0.96),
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
                  Container(
                    width: 36.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.app.border,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                  if (title.trim().isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                  SizedBox(height: 14.h),
                  if (regularItems.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: context.app.border.withValues(
                          alpha: isDark ? 0.25 : 0.28,
                        ),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < regularItems.length; i++) ...[
                            _SheetActionRow(
                              item: regularItems[i],
                              isDestructive: false,
                            ),
                            if (i != regularItems.length - 1)
                              Divider(
                                height: 0.6,
                                thickness: 0.6,
                                indent: 52.w,
                                color: context.app.border.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  if (destructiveItems.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < destructiveItems.length; i++) ...[
                            _SheetActionRow(
                              item: destructiveItems[i],
                              isDestructive: true,
                            ),
                            if (i != destructiveItems.length - 1)
                              Divider(
                                height: 0.6,
                                thickness: 0.6,
                                indent: 52.w,
                                color: AppColors.error.withValues(alpha: 0.2),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetActionRow extends StatefulWidget {
  final BottomSheetMenu item;
  final bool isDestructive;

  const _SheetActionRow({
    required this.item,
    required this.isDestructive,
  });

  @override
  State<_SheetActionRow> createState() => _SheetActionRowState();
}

class _SheetActionRowState extends State<_SheetActionRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final fg = widget.isDestructive
        ? AppColors.error
        : context.colors.onSurface;
    final iconColor = widget.isDestructive
        ? AppColors.error
        : context.colors.primary;
    final iconBg = widget.isDestructive
        ? AppColors.error.withValues(alpha: 0.14)
        : context.colors.primary.withValues(alpha: 0.12);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (widget.isDestructive) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.selectionClick();
        }
        Navigator.pop(context);
        widget.item.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
          child: Row(
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9.r),
                ),
                alignment: Alignment.center,
                child: Icon(widget.item.icon, color: iconColor, size: 17.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  widget.item.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.15,
                  ),
                ),
              ),
              if (!widget.isDestructive)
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
