import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:muscle_selector/muscle_selector.dart';

class MuscleRecoverySection extends StatefulWidget {
  final List<MuscleRecoveryItem> items;

  const MuscleRecoverySection({super.key, required this.items});

  @override
  State<MuscleRecoverySection> createState() => _MuscleRecoverySectionState();
}

class _MuscleRecoverySectionState extends State<MuscleRecoverySection> {
  bool _showFront = true;
  String? _selectedMuscleKey;

  String _formatLastTrained(MuscleRecoveryItem item) {
    final last = item.lastTrainedAt;
    if (last == null) {
      return '${item.displayName} · Fresh';
    }
    final diff = DateTime.now().difference(last);
    if (diff.inHours < 1) {
      return '${item.displayName} · Trained just now';
    }
    if (diff.inHours < 24) {
      return '${item.displayName} · Trained ${diff.inHours}h ago';
    }
    if (diff.inHours < 48) {
      return '${item.displayName} · Trained ${diff.inHours}h ago';
    }
    final days = diff.inDays;
    if (days <= 7) {
      return '${item.displayName} · Fresh (${days}d ago)';
    }
    return '${item.displayName} · Fresh (${DateFormat('MMM d').format(last)})';
  }

  Color _colorForState(BuildContext context, MuscleRecencyState state) {
    switch (state) {
      case MuscleRecencyState.within24h:
        return AppColors.error;
      case MuscleRecencyState.within48h:
        return AppColors.secondary;
      case MuscleRecencyState.fresh:
        return context.app.border;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final groups24h = widget.items
        .where((e) => e.state == MuscleRecencyState.within24h)
        .map((e) => e.muscleKey)
        .toList(growable: false);
    final groups48h = widget.items
        .where((e) => e.state == MuscleRecencyState.within48h)
        .map((e) => e.muscleKey)
        .toList(growable: false);

    final visibleMuscles = widget.items
        .where((e) => e.isFront == _showFront)
        .toList(growable: false);

    MuscleRecoveryItem? selectedItem;
    if (_selectedMuscleKey != null) {
      for (final m in visibleMuscles) {
        if (m.muscleKey == _selectedMuscleKey) {
          selectedItem = m;
          break;
        }
      }
    }
    selectedItem ??= visibleMuscles.firstWhere(
      (m) => m.state != MuscleRecencyState.fresh,
      orElse: () => visibleMuscles.first,
    );

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Muscle Activity',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Based on recently trained sets',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _ViewTogglePill(
                showFront: _showFront,
                onChanged: (front) {
                  if (_showFront == front) return;
                  HapticFeedback.selectionClick();
                  setState(() {
                    _showFront = front;
                    _selectedMuscleKey = null;
                  });
                },
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Clipped Front / Back Body Map
              SizedBox(
                width: 118.w,
                height: 196.h,
                child: ClipRect(
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: _showFront
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 2.0,
                      child: AbsorbPointer(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            MusclePickerMap(
                              key: ValueKey('48h-${groups48h.join(",")}'),
                              map: Maps.BODY,
                              onChanged: (_) {},
                              isEditing: true,
                              selectedColor: AppColors.secondary.withValues(
                                alpha: 0.48,
                              ),
                              strokeColor: context.app.textSecondary.withValues(
                                alpha: 0.42,
                              ),
                              initialSelectedGroups: groups48h,
                            ),
                            if (groups24h.isNotEmpty)
                              MusclePickerMap(
                                key: ValueKey('24h-${groups24h.join(",")}'),
                                map: Maps.BODY,
                                onChanged: (_) {},
                                isEditing: true,
                                selectedColor: AppColors.error.withValues(
                                  alpha: 0.72,
                                ),
                                strokeColor: Colors.transparent,
                                initialSelectedGroups: groups24h,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: [
                        for (final item in visibleMuscles)
                          _MusclePill(
                            label: item.displayName,
                            dotColor: _colorForState(context, item.state),
                            isFresh: item.state == MuscleRecencyState.fresh,
                            isSelected:
                                selectedItem.muscleKey == item.muscleKey,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedMuscleKey = item.muscleKey;
                              });
                            },
                          ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Container(
                        key: ValueKey(
                          '${selectedItem.muscleKey}-${selectedItem.lastTrainedAt}',
                        ),
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: context.app.border),
                        ),
                        child: Text(
                          _formatLastTrained(selectedItem),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _LegendDot(
                color: AppColors.error.withValues(alpha: 0.8),
                label: 'Trained <24h',
              ),
              _LegendDot(
                color: AppColors.secondary.withValues(alpha: 0.7),
                label: 'Trained <48h',
              ),
              _LegendDot(
                color: context.app.border,
                label: 'Fresh',
                outlined: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ViewTogglePill extends StatelessWidget {
  final bool showFront;
  final ValueChanged<bool> onChanged;

  const _ViewTogglePill({required this.showFront, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: context.app.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentBtn(
            label: 'Front',
            selected: showFront,
            onTap: () => onChanged(true),
          ),
          _SegmentBtn(
            label: 'Back',
            selected: !showFront,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9.r),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected ? Colors.white : context.app.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MusclePill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool isFresh;
  final bool isSelected;
  final VoidCallback onTap;

  const _MusclePill({
    required this.label,
    required this.dotColor,
    required this.isFresh,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.12)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : context.app.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.w,
              height: 7.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFresh ? Colors.transparent : dotColor,
                border: isFresh
                    ? Border.all(color: context.app.textSecondary, width: 1.2)
                    : null,
              ),
            ),
            SizedBox(width: 5.w),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool outlined;

  const _LegendDot({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9.w,
          height: 9.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: outlined ? Colors.transparent : color,
            border: outlined
                ? Border.all(color: context.app.textSecondary, width: 1.3)
                : null,
          ),
        ),
        SizedBox(width: 5.w),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
      ],
    );
  }
}
