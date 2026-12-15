import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';
import 'package:liftup/feature/onboarding/domain/entities/onboarding_profile_entity.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

class AiConfigurationException implements Exception {
  final String message;
  const AiConfigurationException(this.message);
  @override
  String toString() => message;
}

class AiWorkoutService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const List<String> _candidateModels = [
    'gemini-2.5-flash',
    'gemini-2.0-flash',
    'gemini-2.5-flash-lite',
    'gemini-1.5-flash',
  ];

  final http.Client client;

  AiWorkoutService({required this.client});

  bool get hasApiKey => _apiKey.trim().isNotEmpty;

  Future<GeneratedWorkoutPlanEntity> generateWorkoutPlan({
    required OnboardingProfileEntity profile,
    required List<ExerciseEntity> catalog,
  }) async {
    if (catalog.isEmpty) {
      throw Exception(
        'Exercise catalog is empty. Please load exercises first.',
      );
    }
    if (!hasApiKey) {
      throw const AiConfigurationException(
        'GEMINI_API_KEY is not configured. Run with --dart-define-from-file=.env (or --dart-define=GEMINI_API_KEY=your_key), or use an offline split.',
      );
    }

    final filteredCatalog = _filterCatalogForProfile(catalog, profile);
    final compactCatalog = filteredCatalog
        .take(75)
        .map(
          (e) => {
            'id': e.exerciseId,
            'name': e.exerciseName,
            'muscles': e.exerciseBodyParts,
            'equipment': e.exerciseEquipments,
          },
        )
        .toList();

    final catalogById = <int, ExerciseEntity>{
      for (final e in catalog) e.exerciseId: e,
    };

    final prompt =
        '''
You are an expert strength & conditioning coach. Build a personalized ${profile.daysPerWeek}-day weekly workout split for this user:
${jsonEncode(profile.toJson())}

STRICT RULES:
1. You MUST ONLY use exercise_id values from the provided Exercise Catalog below. Never invent IDs or exercises.
2. Create exactly ${profile.daysPerWeek} workout days tailored to the user's goal, experience level, ${profile.sessionMinutes}-minute session length, equipment access, and injuries/limitations.
3. Include 4 to 7 exercises per day appropriate for ${profile.sessionMinutes} minutes.
4. Keep notes concise (<= 10 words per exercise).

Exercise Catalog:
${jsonEncode(compactCatalog)}
''';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.4,
        'response_mime_type': 'application/json',
        'response_schema': {
          'type': 'OBJECT',
          'required': ['program_name', 'summary', 'days'],
          'properties': {
            'program_name': {'type': 'STRING'},
            'summary': {'type': 'STRING'},
            'days': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'required': ['day_title', 'focus', 'exercises'],
                'properties': {
                  'day_title': {'type': 'STRING'},
                  'focus': {'type': 'STRING'},
                  'exercises': {
                    'type': 'ARRAY',
                    'items': {
                      'type': 'OBJECT',
                      'required': [
                        'exercise_id',
                        'sets',
                        'reps',
                        'rest_seconds',
                      ],
                      'properties': {
                        'exercise_id': {'type': 'INTEGER'},
                        'sets': {'type': 'INTEGER'},
                        'reps': {'type': 'INTEGER'},
                        'rest_seconds': {'type': 'INTEGER'},
                        'notes': {'type': 'STRING'},
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    });

    http.Response? response;
    for (final model in _candidateModels) {
      try {
        response = await _postGenerateContent(model, body);
        if (response.statusCode != 404) break;
      } catch (_) {
        // Try next candidate model if one times out or fails transiently
      }
    }

    // If all hardcoded candidate models returned 404 or timed out, discover text models
    if (response == null ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      final discoveredModels = await _discoverTextModels();
      for (final model in discoveredModels) {
        if (_candidateModels.contains(model)) continue;
        try {
          response = await _postGenerateContent(model, body);
          if (response.statusCode >= 200 && response.statusCode < 300) break;
        } catch (_) {
          // Try next discovered model
        }
      }
    }

    if (response == null ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      final code = response?.statusCode ?? 0;
      String detail = '';
      if (response != null && response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body) as Map<String, dynamic>;
          detail = (err['error']?['message'] as String?) ?? '';
        } catch (_) {}
      }
      throw Exception(
        detail.isNotEmpty
            ? 'AI request failed ($code): $detail'
            : 'AI request failed ($code).',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw Exception('AI returned no plan candidates.');
    }

    final content =
        candidates.first['content'] as Map<String, dynamic>? ?? const {};
    final parts = content['parts'] as List<dynamic>? ?? const [];
    if (parts.isEmpty) {
      throw Exception('AI response contained no content parts.');
    }

    final rawJsonText = (parts.first['text'] as String? ?? '').trim();
    final planJson = jsonDecode(rawJsonText) as Map<String, dynamic>;

    return mapPlanFromJson(planJson, catalogById);
  }

  Future<http.Response> _postGenerateContent(String model, String body) {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    return client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: body,
        )
        .timeout(const Duration(seconds: 75));
  }

  Future<List<String>> _discoverTextModels() async {
    final flashModels = <String>[];
    final otherModels = <String>[];
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models',
      );
      final res = await client
          .get(uri, headers: {'x-goog-api-key': _apiKey})
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return const [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final models = data['models'] as List<dynamic>? ?? const [];
      for (final m in models) {
        if (m is! Map<String, dynamic>) continue;
        final methods =
            (m['supportedGenerationMethods'] as List<dynamic>? ?? const [])
                .cast<String>();
        if (!methods.contains('generateContent')) continue;
        final fullName = (m['name'] as String? ?? '');
        final shortName = fullName.replaceFirst('models/', '');
        final lower = shortName.toLowerCase();

        // Skip non-text / specialized models (TTS, audio, image, embedding, etc.)
        if (!lower.contains('gemini') ||
            lower.contains('tts') ||
            lower.contains('audio') ||
            lower.contains('image') ||
            lower.contains('embedding') ||
            lower.contains('robotics') ||
            lower.contains('computer-use') ||
            lower.contains('live')) {
          continue;
        }

        if (lower.contains('flash')) {
          flashModels.add(shortName);
        } else {
          otherModels.add(shortName);
        }
      }
    } catch (_) {}
    return [...flashModels, ...otherModels];
  }

  /// Strictly maps AI JSON output onto real [ExerciseEntity] items from SQLite.
  GeneratedWorkoutPlanEntity mapPlanFromJson(
    Map<String, dynamic> json,
    Map<int, ExerciseEntity> catalogById,
  ) {
    final programName = (json['program_name'] as String? ?? 'AI Workout Split')
        .trim();
    final summary =
        (json['summary'] as String? ??
                'Personalized split built from your goals and equipment.')
            .trim();
    final rawDays = json['days'] as List<dynamic>? ?? const [];

    final days = <GeneratedWorkoutDayEntity>[];
    for (final d in rawDays) {
      if (d is! Map<String, dynamic>) continue;
      final dayTitle = (d['day_title'] as String? ?? 'Workout Day').trim();
      final focus = (d['focus'] as String? ?? 'Full Body').trim();
      final rawExercises = d['exercises'] as List<dynamic>? ?? const [];

      final mappedExercises = <GeneratedExerciseItemEntity>[];
      for (final ex in rawExercises) {
        if (ex is! Map<String, dynamic>) continue;
        final exId = (ex['exercise_id'] as num?)?.toInt();
        if (exId == null) continue;
        final entity = catalogById[exId];
        if (entity == null) continue; // Strictly ignore non-catalog IDs

        mappedExercises.add(
          GeneratedExerciseItemEntity(
            exercise: entity,
            sets: ((ex['sets'] as num?)?.toInt() ?? 3).clamp(1, 8),
            reps: ((ex['reps'] as num?)?.toInt() ?? 10).clamp(1, 50),
            restSeconds: ((ex['rest_seconds'] as num?)?.toInt() ?? 90).clamp(
              15,
              300,
            ),
            notes: (ex['notes'] as String?)?.trim(),
          ),
        );
      }

      if (mappedExercises.isNotEmpty) {
        days.add(
          GeneratedWorkoutDayEntity(
            dayTitle: dayTitle,
            focus: focus,
            exercises: mappedExercises,
          ),
        );
      }
    }

    if (days.isEmpty) {
      throw Exception(
        'AI response did not contain valid exercises from your catalog.',
      );
    }

    return GeneratedWorkoutPlanEntity(
      programName: programName.isEmpty ? 'AI Workout Split' : programName,
      summary: summary,
      days: days,
    );
  }

  /// Deterministic offline fallback using real catalog exercises when no API key is set.
  GeneratedWorkoutPlanEntity buildOfflineFallbackPlan({
    required OnboardingProfileEntity profile,
    required List<ExerciseEntity> catalog,
  }) {
    final pool = _filterCatalogForProfile(catalog, profile);
    final source = pool.isNotEmpty ? pool : catalog;
    final dayCount = profile.daysPerWeek.clamp(2, 6);
    final exPerDay = profile.sessionMinutes <= 30
        ? 4
        : profile.sessionMinutes <= 45
        ? 5
        : 6;
    final sets = profile.experienceLevel == 'Beginner' ? 3 : 4;
    final reps = profile.goal == 'Increase Strength' ? 6 : 10;
    final rest = profile.goal == 'Increase Strength' ? 120 : 90;

    final splitTemplates =
        <List<({String title, String focus, List<String> muscles})>>[
          [
            (
              title: 'Day 1 • Upper Body',
              focus: 'Chest, Back & Arms',
              muscles: ['chest', 'back', 'shoulders', 'biceps', 'triceps'],
            ),
            (
              title: 'Day 2 • Lower Body',
              focus: 'Quads, Hamstrings & Core',
              muscles: ['legs', 'quads', 'glutes', 'hamstrings', 'core'],
            ),
          ],
          [
            (
              title: 'Day 1 • Push',
              focus: 'Chest, Shoulders & Triceps',
              muscles: ['chest', 'shoulders', 'triceps'],
            ),
            (
              title: 'Day 2 • Pull',
              focus: 'Back & Biceps',
              muscles: ['back', 'lats', 'biceps'],
            ),
            (
              title: 'Day 3 • Legs',
              focus: 'Lower Body & Core',
              muscles: ['legs', 'quads', 'glutes', 'core'],
            ),
          ],
        ];

    final templates = dayCount <= 2 ? splitTemplates[0] : splitTemplates[1];
    final days = <GeneratedWorkoutDayEntity>[];

    for (int i = 0; i < dayCount; i++) {
      final tpl = templates[i % templates.length];
      final matching = source.where((e) {
        final parts = e.exerciseBodyParts.map((m) => m.toLowerCase()).toList();
        return tpl.muscles.any(
          (target) => parts.any((p) => p.contains(target)),
        );
      }).toList();

      final candidates = matching.length >= exPerDay ? matching : source;
      final picked = <GeneratedExerciseItemEntity>[];
      for (int j = 0; j < exPerDay && j < candidates.length; j++) {
        final ex = candidates[(j + i * 2) % candidates.length];
        picked.add(
          GeneratedExerciseItemEntity(
            exercise: ex,
            sets: sets,
            reps: reps,
            restSeconds: rest,
          ),
        );
      }

      days.add(
        GeneratedWorkoutDayEntity(
          dayTitle: 'Day ${i + 1} • ${tpl.title.split('•').last.trim()}',
          focus: tpl.focus,
          exercises: picked,
        ),
      );
    }

    return GeneratedWorkoutPlanEntity(
      programName: '${profile.goal ?? 'Custom'} $dayCount-Day Split',
      summary:
          '$dayCount days/week • ${profile.sessionMinutes} min sessions (${profile.experienceLevel ?? 'Intermediate'})',
      days: days,
    );
  }

  List<ExerciseEntity> _filterCatalogForProfile(
    List<ExerciseEntity> catalog,
    OnboardingProfileEntity profile,
  ) {
    final equip = profile.equipmentAccess.map((e) => e.toLowerCase()).toList();
    final hasFullGym =
        equip.isEmpty || equip.any((e) => e.contains('full gym'));

    return catalog.where((ex) {
      if (hasFullGym) return true;
      final exEq = ex.exerciseEquipments.map((e) => e.toLowerCase()).toList();
      if (exEq.isEmpty) return true;
      return exEq.any(
        (eq) => equip.any(
          (allowed) => allowed.contains(eq) || eq.contains(allowed),
        ),
      );
    }).toList();
  }
}
