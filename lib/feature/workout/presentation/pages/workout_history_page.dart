import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_card.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_history_detail_page.dart';
import 'package:liftup/injection_container.dart' as di;

class WorkoutHistoryPage extends StatefulWidget {
  const WorkoutHistoryPage({super.key});

  @override
  State<WorkoutHistoryPage> createState() => _WorkoutHistoryPageState();
}

class _WorkoutHistoryPageState extends State<WorkoutHistoryPage> {
  bool _loading = true;
  bool _showCalendar = true;
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;
  List<({WorkoutSessionEntity session, int exerciseCount})> _items = const [];

  RoutineRepository get _repo => di.sl<RoutineRepository>();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    final list = await _repo.getWorkoutHistory();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDuration(int? ms) {
    final d = Duration(milliseconds: ms ?? 0);
    if (d.inHours > 0) {
      return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    }
    if (d.inMinutes > 0) {
      return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
    }
    return '${d.inSeconds}s';
  }

  List<({WorkoutSessionEntity session, int exerciseCount})> get _filteredItems {
    if (_selectedDay != null) {
      return _items
          .where((e) => _isSameDay(e.session.startTime, _selectedDay!))
          .toList();
    }
    if (_showCalendar) {
      return _items
          .where(
            (e) =>
                e.session.startTime.year == _focusedMonth.year &&
                e.session.startTime.month == _focusedMonth.month,
          )
          .toList();
    }
    return _items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredItems;

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _showCalendar ? 'List View' : 'Calendar View',
            onPressed: () {
              setState(() {
                _showCalendar = !_showCalendar;
                if (!_showCalendar) _selectedDay = null;
              });
            },
            icon: HugeIcon(
              icon: _showCalendar
                  ? HugeIcons.strokeRoundedMenu01
                  : HugeIcons.strokeRoundedCalendar03,
              size: 20.sp,
              color: context.colors.onSurface,
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
                children: [
                  if (_showCalendar) ...[
                    _buildCalendarCard(context, theme),
                    SizedBox(height: 14.h),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedDay != null
                            ? DateFormat('EEE, MMM d, yyyy').format(_selectedDay!)
                            : _showCalendar
                            ? DateFormat('MMMM yyyy').format(_focusedMonth)
                            : 'All Workouts',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_selectedDay != null)
                        TextButton(
                          onPressed: () => setState(() => _selectedDay = null),
                          child: const Text('Show Month'),
                        ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  if (filtered.isEmpty)
                    AppCard(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 28.h),
                        child: Column(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedDumbbell01,
                              size: 32.sp,
                              color: context.app.textSecondary,
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              'No completed workouts found.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: context.app.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...filtered.map((item) => _buildHistoryCard(context, item)),
                ],
              ),
            ),
    );
  }

  Widget _buildCalendarCard(BuildContext context, ThemeData theme) {
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    final firstWeekday = DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      1,
    ).weekday; // 1 = Mon .. 7 = Sun
    final leadingBlanks = firstWeekday - 1;

    final workoutDays = _items
        .where(
          (e) =>
              e.session.startTime.year == _focusedMonth.year &&
              e.session.startTime.month == _focusedMonth.month,
        )
        .map((e) => e.session.startTime.day)
        .toSet();

    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return AppCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month - 1,
                    );
                    _selectedDay = null;
                  });
                },
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowLeft01,
                  size: 18.sp,
                  color: context.colors.onSurface,
                ),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_focusedMonth),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month + 1,
                    );
                    _selectedDay = null;
                  });
                },
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  size: 18.sp,
                  color: context.colors.onSurface,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: weekdays
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: context.app.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 6.h),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (_, idx) {
              if (idx < leadingBlanks) return const SizedBox.shrink();
              final day = idx - leadingBlanks + 1;
              final date = DateTime(
                _focusedMonth.year,
                _focusedMonth.month,
                day,
              );
              final hasWorkout = workoutDays.contains(day);
              final isSelected =
                  _selectedDay != null && _isSameDay(_selectedDay!, date);

              return InkWell(
                borderRadius: BorderRadius.circular(20.r),
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDay = null;
                    } else {
                      _selectedDay = date;
                    }
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? context.colors.primary
                        : hasWorkout
                        ? AppColors.success.withValues(alpha: 0.16)
                        : Colors.transparent,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: hasWorkout || isSelected
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : hasWorkout
                              ? AppColors.success
                              : context.colors.onSurface,
                        ),
                      ),
                      if (hasWorkout && !isSelected)
                        Container(
                          width: 4.w,
                          height: 4.w,
                          margin: EdgeInsets.only(top: 1.h),
                          decoration: const BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    ({WorkoutSessionEntity session, int exerciseCount}) item,
  ) {
    final s = item.session;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: () async {
          if (s.workoutSessionId == null) return;
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => WorkoutHistoryDetailPage(
                workoutSessionId: s.workoutSessionId!,
              ),
            ),
          );
          if (changed == true) {
            await _loadHistory();
          }
        },
        child: AppCard(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.routineName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    DateFormat('MMM d, h:mm a').format(s.startTime),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniMetric(
                    icon: HugeIcons.strokeRoundedTimer01,
                    text: _formatDuration(s.durationMs),
                  ),
                  _MiniMetric(
                    icon: HugeIcons.strokeRoundedDumbbell01,
                    text: '${item.exerciseCount} ex',
                  ),
                  _MiniMetric(
                    icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                    text: '${s.totalSets ?? 0} sets',
                  ),
                  _MiniMetric(
                    icon: HugeIcons.strokeRoundedWeightScale01,
                    text: '${(s.totalVolume ?? 0).toStringAsFixed(0)} kg',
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

class _MiniMetric extends StatelessWidget {
  final dynamic icon;
  final String text;

  const _MiniMetric({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HugeIcon(icon: icon, size: 14.sp, color: context.colors.primary),
        SizedBox(width: 4.w),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
