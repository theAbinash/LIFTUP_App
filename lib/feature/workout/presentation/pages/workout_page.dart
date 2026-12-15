import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/feature/workout/presentation/bloc/workout_session/workout_session_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/workout_session/workout_session_event.dart';
import 'package:liftup/feature/workout/presentation/pages/create_routine_page.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/domain/entities/bottom_sheet_menu.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/injection_container.dart' as di;
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/routine_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_history_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_session_page.dart';
import 'package:liftup/feature/workout/presentation/widgets/bottom_sheet_helper.dart';

class WorkoutWidget extends StatefulWidget {
  final WorkoutSessionEntity? pausedSession;
  const WorkoutWidget({super.key, this.pausedSession});

  @override
  State<WorkoutWidget> createState() => _WorkoutWidget();

}

class _WorkoutWidget extends State<WorkoutWidget> {

  int userId = 0;
  WorkoutSessionEntity? _pausedSession;
  List<RoutineFolderEntity> _folders = [];
  final Set<int> _collapsedFolders = {};

  @override
  void initState() {
    super.initState();
    _loadUserId();
    _loadFolders();
    _pausedSession = widget.pausedSession;
    if (_pausedSession == null) {
      _loadUnfinishedSession();
    }
    context.read<RoutineBloc>().add(LoadRoutine());
  }

  Future<void> _loadUnfinishedSession() async {
    final unfinished = await di.sl<RoutineRepository>()
        .getUnfinishedWorkoutSession();
    if (!mounted || unfinished == null) return;
    setState(() {
      _pausedSession = unfinished;
    });
  }

  List<RoutineExerciseEntity> _cloneRoutineExercises(
    List<RoutineExerciseEntity> source,
  ) {
    return source
        .map(
          (ex) => RoutineExerciseEntity(
            workoutId: ex.workoutId,
            exerciseId: ex.exerciseId,
            exerciseName: ex.exerciseName,
            exerciseImageUrl: ex.exerciseImageUrl,
            routineID: ex.routineID,
            routineName: ex.routineName,
            exerciseNote: ex.exerciseNote,
            exerciseRestTime: ex.exerciseRestTime,
            restTimerEnabled: ex.restTimerEnabled,
            exerciseSeqNo: ex.exerciseSeqNo,
            supersetGroup: ex.supersetGroup,
            exerciseType: ex.exerciseType,
            exerciseBodyParts: List<String>.from(ex.exerciseBodyParts),
            exerciseEquipments: List<String>.from(ex.exerciseEquipments),
            setValueList: ex.setValueList
                .map(
                  (s) => RoutineSetEntity(
                    setId: s.setId,
                    setRoutineDetailId: s.setRoutineDetailId,
                    setCount: s.setCount,
                    setWeight: s.setWeight,
                    setRepsCount: s.setRepsCount,
                    setDistance: s.setDistance,
                    setDuration: s.setDuration,
                    prevSetWeight: s.prevSetWeight,
                    prevRepsCount: s.prevRepsCount,
                    prevSetDistance: s.prevSetDistance,
                    prevSetDuration: s.prevSetDuration,
                    setType: s.setType,
                  ),
                )
                .toList(),
          ),
        )
        .toList();
  }

  Future<void> _loadFolders() async {
    final folders = await di.sl<RoutineRepository>().getFolders();
    if (!mounted) return;
    setState(() => _folders = folders);
  }

  Future<void> _createOrRenameFolder({RoutineFolderEntity? existing}) async {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(existing == null ? 'New Folder' : 'Rename Folder'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g., PPL Split'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (confirmed == true && name.isNotEmpty) {
      final repo = di.sl<RoutineRepository>();
      if (existing == null) {
        await repo.createFolder(name);
      } else {
        await repo.renameFolder(existing.folderId, name);
      }
      await _loadFolders();
    }
  }

  Future<void> _pickFolderForRoutine(RoutineEntity routine) async {
    final picked = await showModalBottomSheet<int?>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Move Routine to Folder',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.folder_off_outlined),
              title: const Text('No Folder'),
              onTap: () => Navigator.pop(sheetCtx, -1),
            ),
            ..._folders.map(
              (f) => ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(f.name),
                onTap: () => Navigator.pop(sheetCtx, f.folderId),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      await di.sl<RoutineRepository>().assignRoutineToFolder(
        routine.routineId,
        picked == -1 ? null : picked,
      );
      if (mounted) {
        context.read<RoutineBloc>().add(LoadRoutine());
      }
    }
  }

  Future<void> _reorderRoutinesDialog(List<RoutineEntity> routines) async {
    final items = List<RoutineEntity>.of(routines);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reorder Routines'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300.h,
            child: ReorderableListView.builder(
              itemCount: items.length,
              onReorder: (oldIndex, newIndex) {
                setDialogState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = items.removeAt(oldIndex);
                  items.insert(newIndex, item);
                });
              },
              itemBuilder: (_, idx) => ListTile(
                key: ValueKey(items[idx].routineId),
                title: Text(items[idx].routineName),
                trailing: const Icon(Icons.drag_handle),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      await di.sl<RoutineRepository>().reorderRoutines(
        items.map((r) => r.routineId).toList(),
      );
      if (mounted) {
        context.read<RoutineBloc>().add(LoadRoutine());
      }
    }
  }

  Future<void> _loadUserId() async {
    final id = await SessionManager.getUserId();
    if(!mounted) return;

    setState(() {
      userId = id ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text("Workout"),
        centerTitle: true,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Workout History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkoutHistoryPage()),
              );
            },
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedCalendar03,
              size: 20.sp,
              color: context.colors.onSurface,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          BlocBuilder<RoutineBloc, RoutineState>(
        builder: (context, state){
          if(state is RoutineLoading){
            return const Center(child: CircularProgressIndicator(),);
          } else if(state is RoutineLoaded) {

            return RefreshIndicator(
              onRefresh: () async {
                context.read<RoutineBloc>().add(RefreshRoutine());
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //Quick start
                    SizedBox(height: 25,),
                    Text(
                      "Quick Start",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    GestureDetector(
                      onTap: () async {
                        final session = WorkoutSessionEntity(
                          workoutSessionId: null,
                          routineName: 'Empty Workout',
                          startTime: DateTime.now(),
                          exerciseList: [],
                          routineId: 0,
                          userId: userId == 0 ? 1 : userId,
                        );
                        final returned = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BlocProvider(
                              create: (_) =>
                                  WorkoutSessionBloc()
                                    ..add(const WorkoutStarted()),
                              child: WorkoutSessionPage(session: session),
                            ),
                          ),
                        );
                        if (returned != null && mounted) {
                          final paused = returned as WorkoutSessionEntity;
                          if (!paused.isCompleted) {
                            setState(() => _pausedSession = paused);
                          }
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 24, 23, 23),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.add, color: Colors.white),
                            SizedBox(width: 10.w),
                            Text(
                              "Start Empty Workout",
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 10.h,),

                    //Routine selection
                    Text(
                      "Routines",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10.h),

                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context, 
                                MaterialPageRoute(
                                  builder: (_) => const CreateRoutinePage(),
                                  ),
                                );
                            }, 
                            label: const Text(
                              "New Routine",
                              style: TextStyle(
                                fontWeight: FontWeight.normal
                              ),
                              ),
                            icon: const Icon(Icons.note_add_outlined),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 10.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              backgroundColor: const Color.fromARGB(255, 24, 23, 23),
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                            )
                          ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {

                            }, 
                            label: const Text(
                              "Explore",
                              style: TextStyle(
                                fontWeight: FontWeight.normal
                              ),
                            ),
                            icon: const Icon(Icons.search),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 10.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              backgroundColor: const Color.fromARGB(255, 24, 23, 23),
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                            )
                        )
                      ],
                    ),

                    SizedBox(height: 20.h),

                    // My Routines section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "My Routines (${state.routineList.length})",
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (state.routineList.length > 1)
                              TextButton.icon(
                                onPressed: () =>
                                    _reorderRoutinesDialog(state.routineList),
                                icon: const Icon(Icons.swap_vert, size: 18),
                                label: const Text('Reorder'),
                              ),
                            TextButton.icon(
                              onPressed: () => _createOrRenameFolder(),
                              icon: const Icon(
                                Icons.create_new_folder_outlined,
                                size: 18,
                              ),
                              label: const Text('Folder'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),

                    ..._folders.map((folder) {
                      final folderRoutines = state.routineList
                          .where((r) => r.folderId == folder.folderId)
                          .toList();
                      final isCollapsed = _collapsedFolders.contains(
                        folder.folderId,
                      );
                      return Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: context.app.card,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: context.app.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        if (isCollapsed) {
                                          _collapsedFolders.remove(
                                            folder.folderId,
                                          );
                                        } else {
                                          _collapsedFolders.add(folder.folderId);
                                        }
                                      });
                                    },
                                    child: Row(
                                      children: [
                                        Icon(
                                          isCollapsed
                                              ? Icons.folder_outlined
                                              : Icons.folder_open_outlined,
                                          color: context.colors.primary,
                                          size: 20,
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          child: Text(
                                            '${folder.name} (${folderRoutines.length})',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (val) async {
                                    if (val == 'rename') {
                                      await _createOrRenameFolder(
                                        existing: folder,
                                      );
                                    } else if (val == 'delete') {
                                      await di.sl<RoutineRepository>()
                                          .deleteFolder(folder.folderId);
                                      await _loadFolders();
                                      if (!mounted) return;
                                      this.context.read<RoutineBloc>().add(
                                        LoadRoutine(),
                                      );
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'rename',
                                      child: Text('Rename Folder'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete Folder'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (!isCollapsed && folderRoutines.isEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: 6.h),
                                child: Text(
                                  'No routines in this folder yet.',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: context.app.textSecondary,
                                  ),
                                ),
                              ),
                            if (!isCollapsed && folderRoutines.isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              ...folderRoutines.map(
                                (r) => _buildRoutineCard(context, r),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),

                    if(state.routineList.isEmpty) 
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (_) => const CreateRoutinePage(),
                            ),
                          );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 24, 23, 23),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Center(
                          child: Text(
                              "+ Add new routine",
                              style: TextStyle(
                                fontSize: 15.sp,
                                color: Colors.blue,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                        )   
                      ),
                    ) else
                      Builder(
                        builder: (context) {
                          final folderIds = _folders
                              .map((f) => f.folderId)
                              .toSet();
                          final uncategorized = state.routineList
                              .where(
                                (r) =>
                                    r.folderId == null ||
                                    !folderIds.contains(r.folderId),
                              )
                              .toList();
                          return Column(
                            children: uncategorized
                                .map((r) => _buildRoutineCard(context, r))
                                .toList(),
                          );
                        },
                      ),

                      SizedBox(height: 100.h),
                  ],
                ),
              )
          );
          } else if (state is RoutineError){
            return Center(child: Text(state.message),);
          }

          return SizedBox();
        }
      ),
 
      if (_pausedSession !=  null)
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 20.w),
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A1A),
            border: Border(
              top: BorderSide(color: Colors.black54, width: 0.5),
            ),
          ),

          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Workout in Progress",
                  style: TextStyle(
                    color: Colors.grey[300],
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        final resumed = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                WorkoutSessionPage(session: _pausedSession!),
                          ),
                        );

                        if (resumed != null && mounted) {
                          final returned = resumed as WorkoutSessionEntity;
                          if (!returned.isCompleted) {
                            setState(() => _pausedSession = returned);
                          } else {
                            setState(() => _pausedSession = null);
                          }
                        }
                      },
                      icon: const Icon(Icons.play_arrow, color: Colors.blue),
                      label: Text(
                        "Resume",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    SizedBox(width: 20.w),

                    TextButton.icon(
                      onPressed: () async {
                        final wsId = _pausedSession?.workoutSessionId;
                        setState(() => _pausedSession = null);
                        if (wsId != null) {
                          await di.sl<RoutineRepository>()
                              .discardActiveWorkoutSession(wsId);
                        }
                      },
                      icon: const Icon(Icons.close, color: Colors.red),
                      label: const Text(
                        "Discard",
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                )
              ],
            )
          ),
        )
        )
      ],
      )
      
    );
  }

  Widget _buildRoutineCard(BuildContext context, RoutineEntity routine) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RoutinePage(routineId: routine.routineId),
          ),
        );
        if (!mounted) return;
        if (result is WorkoutSessionEntity && !result.isCompleted) {
          setState(() => _pausedSession = result);
        } else {
          await _loadUnfinishedSession();
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 24, 23, 23),
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      routine.routineName,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -2),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.more_horiz,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () {
                        showCustomBottomSheet(context, routine.routineName, [
                          BottomSheetMenu(
                            icon: Icons.drive_file_move_outlined,
                            label: "Move to Folder",
                            onTap: () => _pickFolderForRoutine(routine),
                          ),
                          BottomSheetMenu(
                            icon: Icons.edit_outlined,
                            label: "Edit Routine",
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CreateRoutinePage(
                                    existingRoutine: routine,
                                  ),
                                ),
                              );
                              if (!mounted) return;
                              this.context.read<RoutineBloc>().add(
                                LoadRoutine(),
                              );
                            },
                          ),
                          BottomSheetMenu(
                            icon: Icons.delete,
                            label: "Delete Routine",
                            color: Colors.red,
                            onTap: () async {
                              await di.sl<RoutineRepository>()
                                  .softDeleteRoutine(routine.routineId);
                              if (!mounted) return;
                              this.context.read<RoutineBloc>().add(
                                LoadRoutine(),
                              );
                            },
                          ),
                        ]);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                routine.workoutList
                        ?.map((e) => e.exerciseName)
                        .take(3)
                        .join(", ") ??
                    "No exercises",
                style: TextStyle(fontSize: 13.sp, color: Colors.white),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 10.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () async {
                    final session = WorkoutSessionEntity(
                      workoutSessionId: null,
                      routineName: routine.routineName,
                      startTime: DateTime.now(),
                      exerciseList: _cloneRoutineExercises(
                        routine.workoutList ?? [],
                      ),
                      routineId: routine.routineId,
                      userId: userId == 0 ? 1 : userId,
                    );

                    final returnedSession = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider(
                          create: (_) =>
                              WorkoutSessionBloc()..add(const WorkoutStarted()),
                          child: WorkoutSessionPage(session: session),
                        ),
                      ),
                    );

                    if (returnedSession != null && mounted) {
                      final paused = returnedSession as WorkoutSessionEntity;
                      if (!paused.isCompleted) {
                        setState(() => _pausedSession = paused);
                      }
                    }
                  },
                  child: const Text(
                    "Start Routine",
                    style: TextStyle(fontWeight: FontWeight.normal),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
