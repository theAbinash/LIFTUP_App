import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';
import 'package:liftup/feature/profile/presentation/pages/exercise_progress_page.dart';

class PersonalRecordsPage extends StatefulWidget {
  const PersonalRecordsPage({super.key});

  @override
  State<PersonalRecordsPage> createState() => _PersonalRecordsPageState();
}

class _PersonalRecordsPageState extends State<PersonalRecordsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(title: const Text('Personal Records')),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProfileError) {
            return Center(child: Text(state.message));
          }
          final overview = (state as ProfileLoaded).personalRecords;
          final unit = overview.weightUnit;
          final filtered = _query.trim().isEmpty
              ? overview.records
              : overview.records
                    .where(
                      (r) => r.exerciseName.toLowerCase().contains(
                        _query.trim().toLowerCase(),
                      ),
                    )
                    .toList(growable: false);

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search exercise PRs...',
                  prefixIcon: Icon(
                    Icons.search,
                    color: context.app.textSecondary,
                  ),
                  filled: true,
                  fillColor: context.app.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: BorderSide(color: context.app.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    borderSide: BorderSide(color: context.app.border),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              if (filtered.isEmpty)
                Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Text(
                    overview.records.isEmpty
                        ? 'Complete working sets in workouts to build your personal records.'
                        : 'No matching exercises found.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (rec) => Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ExerciseProgressPage(
                              exercise: rec,
                              weightUnit: unit,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(18.r),
                      child: Container(
                        padding: EdgeInsets.all(15.w),
                        decoration: BoxDecoration(
                          color: context.app.card,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: context.app.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(11.r),
                              ),
                              child: Center(
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedChampion,
                                  size: 18.sp,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rec.exerciseName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 3.h),
                                  Text(
                                    rec.isRepsOnly
                                        ? 'Best: ${rec.maxReps} reps · Latest: ${rec.latestReps} reps'
                                        : 'Heaviest: ${WeightConverter.formatWeight(rec.heaviestWeightKg, unit: unit)} · Est. 1RM: ${WeightConverter.formatWeight(rec.est1RmKg, unit: unit, decimals: 0)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: context.app.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowRight01,
                              size: 16.sp,
                              color: context.app.textSecondary,
                            ),
                          ],
                        ),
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
