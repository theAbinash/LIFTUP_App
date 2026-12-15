import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/domain/entities/progress_photo_entry.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';

class ProgressPhotosPage extends StatefulWidget {
  const ProgressPhotosPage({super.key});

  @override
  State<ProgressPhotosPage> createState() => _ProgressPhotosPageState();
}

class _ProgressPhotosPageState extends State<ProgressPhotosPage> {
  final ImagePicker _picker = ImagePicker();
  String _selectedCategory = 'All';
  bool _compareMode = false;
  ProgressPhotoEntry? _beforePhoto;
  ProgressPhotoEntry? _afterPhoto;

  Future<void> _pickAndSave({
    required ImageSource source,
    required String category,
    ProgressPhotoEntry? replaceTarget,
  }) async {
    try {
      final picked = await _picker.pickImage(source: source);
      if (picked == null || !mounted) return;
      final cubit = context.read<ProfileCubit>();
      if (replaceTarget != null) {
        await cubit.replaceProgressPhoto(
          ppId: replaceTarget.id,
          oldFilePath: replaceTarget.filePath,
          newSourceFilePath: picked.path,
        );
      } else {
        await cubit.addProgressPhoto(
          category: category,
          sourceFilePath: picked.path,
        );
      }
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Camera or photo library permission is required to add progress photos.',
          ),
        ),
      );
    }
  }

  Future<void> _openAddSheet({ProgressPhotoEntry? replaceTarget}) async {
    HapticFeedback.selectionClick();
    String category = replaceTarget?.category ??
        (_selectedCategory == 'All' ? 'Front' : _selectedCategory);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 20.h),
                decoration: BoxDecoration(
                  color: sheetCtx.app.card.withValues(
                    alpha: isDark ? 0.94 : 0.97,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24.r),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        replaceTarget != null
                            ? 'Replace Progress Photo'
                            : 'Add Private Progress Photo',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'Stored privately on this device only. Never uploaded.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: sheetCtx.app.textSecondary,
                        ),
                      ),
                      if (replaceTarget == null) ...[
                        SizedBox(height: 12.h),
                        Wrap(
                          spacing: 8.w,
                          children: kDefaultPhotoCategories.map((cat) {
                            final selected = category == cat;
                            return ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              onSelected: (_) =>
                                  setModalState(() => category = cat),
                            );
                          }).toList(),
                        ),
                      ],
                      SizedBox(height: 14.h),
                      ListTile(
                        leading: HugeIcon(
                          icon: HugeIcons.strokeRoundedCamera01,
                          size: 20.sp,
                          color: AppColors.primary,
                        ),
                        title: const Text('Take Photo'),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _pickAndSave(
                            source: ImageSource.camera,
                            category: category,
                            replaceTarget: replaceTarget,
                          );
                        },
                      ),
                      ListTile(
                        leading: HugeIcon(
                          icon: HugeIcons.strokeRoundedImage01,
                          size: 20.sp,
                          color: AppColors.primary,
                        ),
                        title: const Text('Choose from Library'),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _pickAndSave(
                            source: ImageSource.gallery,
                            category: category,
                            replaceTarget: replaceTarget,
                          );
                        },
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

  void _selectForComparison(ProgressPhotoEntry photo) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_beforePhoto == null || _beforePhoto!.id == photo.id) {
        _beforePhoto = photo;
      } else if (_afterPhoto == null || _afterPhoto!.id == photo.id) {
        _afterPhoto = photo;
      } else {
        _beforePhoto = _afterPhoto;
        _afterPhoto = photo;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Progress Photos'),
        actions: [
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _compareMode = !_compareMode;
                if (!_compareMode) {
                  _beforePhoto = null;
                  _afterPhoto = null;
                }
              });
            },
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedGridView,
              size: 20.sp,
              color: _compareMode ? AppColors.primary : context.app.textSecondary,
            ),
            tooltip: 'Compare Before & After',
          ),
          IconButton(
            onPressed: () => _openAddSheet(),
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              size: 20.sp,
              color: context.colors.primary,
            ),
            tooltip: 'Add Photo',
          ),
        ],
      ),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProfileError) {
            return Center(child: Text(state.message));
          }
          final allPhotos = (state as ProfileLoaded).progressPhotos;
          final filtered = _selectedCategory == 'All'
              ? allPhotos
              : allPhotos
                    .where((p) => p.category == _selectedCategory)
                    .toList(growable: false);

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 28.h),
            children: [
              // Privacy badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: context.app.border),
                ),
                child: Row(
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedLockKey,
                      size: 16.sp,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Private on-device storage · Excluded from default backups',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),

              // Category Filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', ...kDefaultPhotoCategories].map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedCategory = cat;
                            _beforePhoto = null;
                            _afterPhoto = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : context.app.card,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : context.app.border,
                            ),
                          ),
                          child: Text(
                            cat,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? Colors.white
                                  : context.app.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 14.h),

              // Before / After side-by-side comparison panel
              if (_compareMode) ...[
                _ComparisonPanel(
                  before: _beforePhoto,
                  after: _afterPhoto,
                ),
                SizedBox(height: 14.h),
              ],

              if (filtered.isEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 36.h,
                  ),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Column(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedCamera01,
                        size: 30.sp,
                        color: context.app.textSecondary,
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        'No progress photos yet',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'Capture Front, Side, or Back photos to compare your transformation side by side.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12.w,
                    mainAxisSpacing: 12.h,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final photo = filtered[index];
                    final isBefore = _beforePhoto?.id == photo.id;
                    final isAfter = _afterPhoto?.id == photo.id;
                    return _PhotoGridTile(
                      photo: photo,
                      badgeText: isBefore
                          ? 'BEFORE'
                          : (isAfter ? 'AFTER' : null),
                      onTap: () {
                        if (_compareMode) {
                          _selectForComparison(photo);
                        } else {
                          _openPhotoDetail(photo);
                        }
                      },
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _openPhotoDetail(ProgressPhotoEntry photo) {
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => Dialog(
        backgroundColor: Theme.of(dlgCtx).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${photo.category} · ${DateFormat('MMM d, y').format(photo.takenAt)}',
                    style: Theme.of(dlgCtx).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dlgCtx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(
                height: 300.h,
                child: _SafeLocalPhoto(
                  filePath: photo.filePath,
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(height: 10.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dlgCtx);
                      _openAddSheet(replaceTarget: photo);
                    },
                    child: const Text('Replace'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(dlgCtx);
                      final ok = await AppConfirmDialog.show(
                        context,
                        title: 'Delete Progress Photo?',
                        message: 'This will remove the photo from your device.',
                        confirmText: 'Delete',
                      );
                      if (ok && mounted) {
                        await context
                            .read<ProfileCubit>()
                            .deleteProgressPhoto(
                              ppId: photo.id,
                              filePath: photo.filePath,
                            );
                      }
                    },
                    child: Text(
                      'Delete',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComparisonPanel extends StatelessWidget {
  final ProgressPhotoEntry? before;
  final ProgressPhotoEntry? after;

  const _ComparisonPanel({required this.before, required this.after});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysDiff = (before != null && after != null)
        ? after!.takenAt.difference(before!.takenAt).inDays.abs()
        : null;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Before & After',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (daysDiff != null)
                Text(
                  '$daysDiff days apart',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: _CompareSlot(label: 'Before', photo: before),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _CompareSlot(label: 'After', photo: after),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareSlot extends StatelessWidget {
  final String label;
  final ProgressPhotoEntry? photo;

  const _CompareSlot({required this.label, required this.photo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          height: 170.h,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: context.app.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: photo == null
              ? Center(
                  child: Text(
                    'Tap a photo\nfor $label',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                )
              : _SafeLocalPhoto(
                  filePath: photo!.filePath,
                  fit: BoxFit.contain,
                ),
        ),
        SizedBox(height: 4.h),
        Text(
          photo != null
              ? DateFormat('MMM d, y').format(photo!.takenAt)
              : label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PhotoGridTile extends StatelessWidget {
  final ProgressPhotoEntry photo;
  final String? badgeText;
  final VoidCallback onTap;

  const _PhotoGridTile({
    required this.photo,
    required this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: context.app.card,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: badgeText != null ? AppColors.primary : context.app.border,
            width: badgeText != null ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _SafeLocalPhoto(
                    filePath: photo.filePath,
                    fit: BoxFit.contain,
                  ),
                  if (badgeText != null)
                    Positioned(
                      top: 8.h,
                      left: 8.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          badgeText!,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    photo.category,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    DateFormat('MMM d').format(photo.takenAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafeLocalPhoto extends StatelessWidget {
  final String filePath;
  final BoxFit fit;

  const _SafeLocalPhoto({required this.filePath, required this.fit});

  @override
  Widget build(BuildContext context) {
    final file = File(filePath);
    if (!file.existsSync()) {
      return Center(
        child: Text(
          'Photo file unavailable',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
      );
    }
    return Image.file(
      file,
      fit: fit,
      errorBuilder: (_, __, ___) => Center(
        child: Text(
          'Could not load photo',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
      ),
    );
  }
}
