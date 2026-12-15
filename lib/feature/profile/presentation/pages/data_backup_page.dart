import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/services/backup_service.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/injection_container.dart' as di;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class DataBackupPage extends StatefulWidget {
  const DataBackupPage({super.key});

  @override
  State<DataBackupPage> createState() => _DataBackupPageState();
}

class _DataBackupPageState extends State<DataBackupPage> {
  bool _busy = false;
  bool _includePhotoMetadata = false;

  BackupService get _backup => di.sl<BackupService>();

  Future<void> _shareTextFile(String content, String fileName) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(content);
    await Share.shareXFiles([XFile(file.path)], subject: fileName);
  }

  Future<void> _exportJson() async {
    setState(() => _busy = true);
    try {
      HapticFeedback.selectionClick();
      final jsonStr = await _backup.exportJsonBackup(
        includeProgressPhotos: _includePhotoMetadata,
      );
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      await _shareTextFile(jsonStr, 'liftup_backup_$stamp.json');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv(CsvDataset dataset, String filePrefix) async {
    setState(() => _busy = true);
    try {
      HapticFeedback.selectionClick();
      final userId = (await SessionManager.getUserId()) ?? 1;
      final csv = await _backup.exportCsv(dataset, userId: userId);
      final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
      await _shareTextFile(csv, '${filePrefix}_$stamp.csv');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null || picked.files.single.path == null || !mounted) return;

    final mode = await showDialog<RestoreMode>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Restore Backup'),
        content: const Text(
          'Choose how to restore this backup:\n\n'
          '• Merge: Adds new records and skips duplicates without overwriting existing data.\n'
          '• Replace: Clears current app data and restores from the backup file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, RestoreMode.merge),
            child: const Text('Merge'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, RestoreMode.replace),
            child: Text('Replace', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (mode == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final content = await File(picked.files.single.path!).readAsString();
      final result = await _backup.importJsonBackup(content, mode: mode);
      if (!mounted) return;
      if (result.success) {
        context.read<ProfileCubit>().loadProfile();
        context.read<HomeCubit>().loadDashboard();
        context.read<RoutineBloc>().add(LoadRoutine());
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(title: const Text('Data & Backup')),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              Text(
                'Full Backup (JSON)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: context.app.border),
                ),
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      title: const Text('Include photo metadata'),
                      subtitle: Text(
                        'Private progress photos are excluded by default',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                      value: _includePhotoMetadata,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) =>
                          setState(() => _includePhotoMetadata = v),
                    ),
                    Divider(height: 1, color: context.app.border),
                    ListTile(
                      leading: HugeIcon(
                        icon: HugeIcons.strokeRoundedDownload04,
                        size: 20.sp,
                        color: AppColors.primary,
                      ),
                      title: const Text('Export JSON Backup'),
                      subtitle: const Text(
                        'All routines, workouts, sets, body tracking & settings',
                      ),
                      trailing: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        size: 16.sp,
                        color: context.app.textSecondary,
                      ),
                      onTap: _busy ? null : _exportJson,
                    ),
                    Divider(height: 1, color: context.app.border),
                    ListTile(
                      leading: HugeIcon(
                        icon: HugeIcons.strokeRoundedUpload04,
                        size: 20.sp,
                        color: AppColors.secondary,
                      ),
                      title: const Text('Import & Restore Backup'),
                      subtitle: const Text('Merge or replace from a JSON file'),
                      trailing: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        size: 16.sp,
                        color: context.app.textSecondary,
                      ),
                      onTap: _busy ? null : _importJson,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 22.h),

              Text(
                'Export CSV Spreadsheets',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: context.app.border),
                ),
                child: Column(
                  children: [
                    _CsvTile(
                      title: 'Workout Sessions',
                      onTap: () => _exportCsv(
                        CsvDataset.workoutSessions,
                        'liftup_sessions',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _CsvTile(
                      title: 'Workout Sets',
                      onTap: () =>
                          _exportCsv(CsvDataset.workoutSets, 'liftup_sets'),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _CsvTile(
                      title: 'Exercise History',
                      onTap: () => _exportCsv(
                        CsvDataset.exerciseHistory,
                        'liftup_exercise_history',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _CsvTile(
                      title: 'Body Weight History',
                      onTap: () => _exportCsv(
                        CsvDataset.bodyWeight,
                        'liftup_body_weight',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _CsvTile(
                      title: 'Body Measurements',
                      onTap: () => _exportCsv(
                        CsvDataset.bodyMeasurements,
                        'liftup_measurements',
                      ),
                    ),
                    Divider(height: 1, color: context.app.border),
                    _CsvTile(
                      title: 'Personal Records',
                      onTap: () => _exportCsv(
                        CsvDataset.personalRecords,
                        'liftup_personal_records',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_busy)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _CsvTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _CsvTile({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: HugeIcon(
        icon: HugeIcons.strokeRoundedFile01,
        size: 18.sp,
        color: context.app.textSecondary,
      ),
      onTap: onTap,
    );
  }
}
