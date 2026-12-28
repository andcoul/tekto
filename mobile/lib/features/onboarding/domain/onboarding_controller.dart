import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekto/shared/models/equipment.dart';
import 'package:tekto/shared/models/muscle_groups.dart';

import '../../../core/di/providers.dart';
import '../../../shared/services/api/supabase_client.dart';
import 'onboarding_gate.dart';

part 'onboarding_controller.g.dart';

/// Limitation tags (data-model users.limitations vocabulary).
const kLimitationTags = ['knee', 'lower_back', 'shoulder', 'wrist', 'elbow', 'hip', 'ankle', 'neck'];

/// Strength answers saved before any lift could be added (FR-056) used these names.
const _legacyLifts = {'squat': 'barbell-squat', 'bench_press': 'bench-press', 'deadlift': 'deadlift'};

/// At most six training days: one day a week stays free (FR-002a, FR-055).
const maxTrainingDays = 6;

/// Days used until the user picks some: spread over the week, 1 = Monday.
List<int> defaultTrainingDays(int perWeek) => switch (perWeek) {
      <= 1 => const [1],
      2 => const [1, 4],
      3 => const [1, 3, 5],
      4 => const [1, 2, 4, 5],
      5 => const [1, 2, 3, 5, 6],
      _ => const [1, 2, 3, 4, 5, 6],
    };

/// Result of `generate-plan` that the next screens need (contracts/backend-api.md §1).
class GeneratedPlanInfo {
  const GeneratedPlanInfo({
    required this.planId,
    required this.source,
    required this.fallbackNotice,
    required this.notices,
    this.rationaleEn = '',
    this.rationaleFr = '',
  });
  final String planId;
  final String source;
  final bool fallbackNotice;
  final List<String> notices;

  /// Why the plan fits the user (FR-044); empty when the server sent none.
  final String rationaleEn;
  final String rationaleFr;

  String rationaleFor(String languageCode) => languageCode == 'fr' ? rationaleFr : rationaleEn;
}

/// Backend calls made by onboarding; injectable for tests.
abstract class OnboardingApi {
  /// Upserts the `users` row for the signed-in user.
  Future<void> saveProfile(Map<String, dynamic> profile);

  /// `forceRegenerate` replaces the active plan (used after a trial starts — FR-004).
  Future<GeneratedPlanInfo> generatePlan({bool forceRegenerate = false});
  Future<String> deviceTimezone();
}

class SupabaseOnboardingApi implements OnboardingApi {
  /// Takes the client, not a `Ref`: the provider is auto-disposed while [saveProfile] is awaited,
  /// and a disposed `Ref` throws when [generatePlan] uses it.
  SupabaseOnboardingApi(this._dio);
  final TektoDioClient _dio;

  @override
  Future<void> saveProfile(Map<String, dynamic> profile) async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Not signed in');
    await client.from('users').upsert({'id': userId, ...profile});
  }

  @override
  Future<GeneratedPlanInfo> generatePlan({bool forceRegenerate = false}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/functions/v1/generate-plan',
      data: <String, dynamic>{if (forceRegenerate) 'force_regenerate': true},
    );
    final plan = response.data!['plan'] as Map<String, dynamic>;
    return GeneratedPlanInfo(
      planId: plan['id'] as String,
      source: plan['source'] as String,
      fallbackNotice: plan['fallback_notice'] as bool? ?? false,
      notices: (plan['notices'] as List? ?? const []).cast<String>(),
      rationaleEn: plan['rationale_en'] as String? ?? '',
      rationaleFr: plan['rationale_fr'] as String? ?? '',
    );
  }

  @override
  Future<String> deviceTimezone() => FlutterTimezone.getLocalTimezone();
}

@riverpod
OnboardingApi onboardingApi(Ref ref) => SupabaseOnboardingApi(ref.watch(dioClientProvider));

class OnboardingState {
  const OnboardingState({
    this.disclaimerAccepted = false,
    this.consentAt,
    this.language,
    this.goal,
    this.level,
    this.trainingDays = const [1, 3, 5],
    this.sessionLengthMin = 45,
    this.equipment = const [],
    this.focusMuscles = const [],
    this.limitations = const [],
    this.limitationsNote = '',
    this.strength = const {},
    this.isLoading = false,
    this.error,
    this.result,
    this.upgradeResult,
  });

  final bool disclaimerAccepted;
  final DateTime? consentAt;

  /// 'en' | 'fr'; null until chosen (the quiz pre-selects the device locale).
  final String? language;
  final String? goal;
  final String? level;

  /// Weekdays, 1 = Monday, sorted, 1 to 6 of them (FR-055).
  final List<int> trainingDays;
  int get daysPerWeek => trainingDays.length;
  final int sessionLengthMin;
  final List<String> equipment;

  /// Up to 3 focus muscles (FR-052), from kMuscleGroups.
  final List<String> focusMuscles;
  final List<String> limitations;
  final String limitationsNote;

  /// Exercise slug → (weight_kg, reps), for any loaded exercise the user knows (FR-056).
  final Map<String, ({double weightKg, int reps})> strength;
  final bool isLoading;
  final String? error;
  final GeneratedPlanInfo? result;

  /// The plan generated after a trial started during onboarding (FR-004); null until then.
  final GeneratedPlanInfo? upgradeResult;

  bool get consentGiven => consentAt != null;

  /// Steps: 0 goal, 1 level, 2 days and length, 3 equipment, 4 focus muscles, 5 limitations,
  /// 6 known lifts. The language is chosen on the welcome screen.
  static const stepCount = 7;

  bool canProceed(int step) => switch (step) {
        0 => goal != null,
        1 => level != null,
        _ => step >= 0 && step < stepCount,
      };

  OnboardingState copyWith({
    bool? disclaimerAccepted,
    DateTime? consentAt,
    String? language,
    String? goal,
    String? level,
    List<int>? trainingDays,
    int? sessionLengthMin,
    List<String>? equipment,
    List<String>? focusMuscles,
    List<String>? limitations,
    String? limitationsNote,
    Map<String, ({double weightKg, int reps})>? strength,
    bool? isLoading,
    String? error,
    GeneratedPlanInfo? result,
    GeneratedPlanInfo? upgradeResult,
  }) =>
      OnboardingState(
        disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
        consentAt: consentAt ?? this.consentAt,
        language: language ?? this.language,
        goal: goal ?? this.goal,
        level: level ?? this.level,
        trainingDays: trainingDays ?? this.trainingDays,
        sessionLengthMin: sessionLengthMin ?? this.sessionLengthMin,
        equipment: equipment ?? this.equipment,
        focusMuscles: focusMuscles ?? this.focusMuscles,
        limitations: limitations ?? this.limitations,
        limitationsNote: limitationsNote ?? this.limitationsNote,
        strength: strength ?? this.strength,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        result: result ?? this.result,
        upgradeResult: upgradeResult ?? this.upgradeResult,
      );
}

@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  @override
  OnboardingState build() => const OnboardingState();

  void acceptDisclaimer() => state = state.copyWith(disclaimerAccepted: true);
  void giveConsent([DateTime? at]) => state = state.copyWith(consentAt: at ?? DateTime.now().toUtc());
  void setLanguage(String code) => state = state.copyWith(language: code);
  void setGoal(String goal) => state = state.copyWith(goal: goal);
  void setLevel(String level) => state = state.copyWith(level: level);

  /// Adds or removes a weekday (1 = Monday). Refuses to remove the last one or to add a seventh.
  bool toggleDay(int day) {
    final days = state.trainingDays;
    final next = days.contains(day) ? ([...days]..remove(day)) : ([...days, day]..sort());
    if (next.isEmpty || next.length > maxTrainingDays) return false;
    state = state.copyWith(trainingDays: next);
    return true;
  }

  void setSessionLength(int minutes) => state = state.copyWith(sessionLengthMin: minutes.clamp(15, 120));
  void setLimitationsNote(String text) => state = state.copyWith(limitationsNote: text);

  void toggleEquipment(String item) => state = state.copyWith(equipment: _toggle(state.equipment, item));

  /// "Gym": selects every equipment choice; when all are already selected, clears them (FR-001).
  void toggleGym() {
    final all = kEquipmentChoices.every(state.equipment.contains);
    state = state.copyWith(equipment: all ? const [] : List.of(kEquipmentChoices));
  }

  /// Focus muscles (FR-052): at most 3; tapping a fourth does nothing.
  void toggleFocus(String group) {
    assert(kMuscleGroups.contains(group));
    final on = state.focusMuscles.contains(group);
    if (!on && state.focusMuscles.length >= maxFocusMuscles) return;
    state = state.copyWith(focusMuscles: _toggle(state.focusMuscles, group));
  }

  void toggleLimitation(String tag) {
    assert(kLimitationTags.contains(tag));
    state = state.copyWith(limitations: _toggle(state.limitations, tag));
  }

  /// Sets what the user lifted for an exercise; `null` removes it.
  void setStrength(String lift, ({double weightKg, int reps})? value) {
    final next = Map.of(state.strength);
    if (value == null || value.weightKg <= 0 || value.reps <= 0) {
      next.remove(lift);
    } else {
      next[lift] = value;
    }
    state = state.copyWith(strength: next);
  }

  /// Loads the saved answers for editing from Settings (FR-046, T131).
  void prefill({
    required String goal,
    required String level,
    required int daysPerWeek,
    required int sessionLengthMin,
    required List<String> equipment,
    required List<String> limitations,
    List<String> focusMuscles = const [],
    List<int> trainingDays = const [],
    String? limitationsNote,
    Map<String, ({double weightKg, int reps})> strength = const {},
  }) {
    final days = trainingDays.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    state = state.copyWith(
      goal: goal,
      level: level,
      trainingDays: days.isEmpty || days.length > maxTrainingDays ? defaultTrainingDays(daysPerWeek) : days,
      sessionLengthMin: sessionLengthMin.clamp(15, 120),
      equipment: equipment,
      limitations: limitations.where(kLimitationTags.contains).toList(),
      focusMuscles: focusMuscles.where(kMuscleGroups.contains).take(maxFocusMuscles).toList(),
      limitationsNote: limitationsNote ?? '',
      strength: {for (final e in strength.entries) _legacyLifts[e.key] ?? e.key: e.value},
    );
  }

  /// The answers a user can edit later (FR-046): no language (its own setting), no consent or
  /// time zone (editing limitations needs no new consent — only a new consent version does).
  Map<String, dynamic> editableProfileRow() {
    final row = profileRow(timezone: '')
      ..remove('language')
      ..remove('timezone')
      ..remove('consent_at')
      ..remove('consent_version');
    return row;
  }

  /// The `users` row for this profile (snake_case columns; weights already in kg).
  Map<String, dynamic> profileRow({required String timezone}) => {
        'goal': state.goal,
        'level': state.level,
        'days_per_week': state.daysPerWeek,
        'training_days': state.trainingDays,
        'session_length_min': state.sessionLengthMin,
        'equipment': withBodyweight(state.equipment.where((e) => e != kBodyweight).toList()),
        'focus_muscles': state.focusMuscles,
        'limitations': state.limitations,
        'limitations_note': state.limitationsNote.trim().isEmpty ? null : state.limitationsNote.trim(),
        'language': state.language ?? 'en',
        'timezone': timezone,
        'consent_at': state.consentAt?.toIso8601String(),
        'consent_version': kConsentVersion,
        'strength_estimates': state.strength.isEmpty
            ? null
            : {
                for (final e in state.strength.entries) e.key: {'weight_kg': e.value.weightKg, 'reps': e.value.reps}
              },
      };

  /// Saves the profile, then generates the plan. The server always returns a plan (FR-003b);
  /// errors here are network/auth failures, shown with a retry.
  Future<void> submit() async {
    if (!state.consentGiven) {
      state = state.copyWith(error: 'consent_required');
      return;
    }
    state = state.copyWith(isLoading: true);
    final api = ref.read(onboardingApiProvider);
    try {
      final timezone = await api.deviceTimezone();
      await api.saveProfile(profileRow(timezone: timezone));
      final result = await api.generatePlan();
      state = state.copyWith(isLoading: false, result: result);
    } on Exception catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// After a trial starts during onboarding, replaces the template plan with an AI plan
  /// (FR-004). The server reads Pro status from `subscriptions`, which the RevenueCat webhook
  /// updates a few seconds after purchase, so a plain `template` answer is retried up to
  /// [attempts] times. A `template_fallback` answer is final (the AI was tried and failed).
  Future<void> upgradeToAiPlan({int attempts = 3, Duration retryDelay = const Duration(seconds: 2)}) async {
    state = state.copyWith(isLoading: true);
    final api = ref.read(onboardingApiProvider);
    try {
      var result = await api.generatePlan(forceRegenerate: true);
      for (var i = 1; i < attempts && result.source == 'template'; i++) {
        await Future<void>.delayed(retryDelay);
        result = await api.generatePlan(forceRegenerate: true);
      }
      state = state.copyWith(isLoading: false, upgradeResult: result);
    } on Exception catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  static List<String> _toggle(List<String> list, String item) =>
      list.contains(item) ? (List.of(list)..remove(item)) : [...list, item];
}
