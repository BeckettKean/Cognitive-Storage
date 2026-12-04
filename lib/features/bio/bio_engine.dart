import 'dart:math' as math;

import '../../core/database/app_database.dart';

/// Standard conversion: 1 kcal (大卡) = 4.184 kJ (千焦)
const double kcalToKjFactor = 4.184;

/// Three hunger tiers requested by the user: 不饿 / 饿 / 急需吃饭
enum HungerTier {
  notHungry('不饿', 'SATIATED', '能量储备充足，维持专注节奏'),
  hungry('饿', 'HUNGRY', '能量水位偏低，建议规划下一餐'),
  urgent('急需吃饭', 'CRITICAL', '能量储备告急，请尽快补充千焦');

  const HungerTier(this.label, this.code, this.advice);
  final String label;
  final String code;
  final String advice;
}

/// Sleep budget calculation result (1h sleep = 2h awake)
class SleepBudgetStatus {
  const SleepBudgetStatus({
    required this.latestSleep,
    required this.sleepDuration,
    required this.awakeBudget,
    required this.elapsedAwake,
    required this.remainingAwake,
    required this.recommendedBedtime,
    required this.usageRatio,
  });

  final SleepLog latestSleep;
  final Duration sleepDuration;
  final Duration awakeBudget;
  final Duration elapsedAwake;

  /// Positive = remaining awake budget; Negative = overdrawn awake time
  final Duration remainingAwake;
  final DateTime recommendedBedtime;

  /// 0.0..1.0+ fraction of awake budget already spent
  final double usageRatio;

  bool get isOverdrawn => remainingAwake.isNegative;
}

/// Diet + Exercise coupled energy reservoir state
class EnergyReservoirStatus {
  const EnergyReservoirStatus({
    required this.currentEnergyKj,
    required this.hungerTier,
    required this.basalBurnKjPerHour,
    required this.intakeLast24hKj,
    required this.exerciseBurnLast24hKcal,
    required this.exerciseBurnLast24hKj,
    required this.hoursUntilHungry,
    required this.hoursUntilUrgent,
    required this.lastMealAt,
    required this.timelineSteps,
  });

  final double currentEnergyKj;
  final HungerTier hungerTier;
  final double basalBurnKjPerHour;
  final double intakeLast24hKj;
  final double exerciseBurnLast24hKcal;
  final double exerciseBurnLast24hKj;
  final double? hoursUntilHungry;
  final double? hoursUntilUrgent;
  final DateTime? lastMealAt;

  /// Step-by-step chronological ledger for transparent deductive inspection
  final List<EnergyTraceStep> timelineSteps;

  static const double notHungryThresholdKj = 1200.0;
  static const double urgentThresholdKj = 400.0;
}

class EnergyTraceStep {
  const EnergyTraceStep({
    required this.timestamp,
    required this.label,
    required this.deltaKj,
    required this.balanceAfterKj,
    required this.isExercise,
  });

  final DateTime timestamp;
  final String label;
  final double deltaKj;
  final double balanceAfterKj;
  final bool isExercise;
}

class BioEngine {
  /// Rule: 1 hour sleep = 2 hours awake budget
  static SleepBudgetStatus? computeSleepBudget({
    required List<SleepLog> sleepLogs,
    DateTime? now,
  }) {
    if (sleepLogs.isEmpty) return null;
    final current = now ?? DateTime.now();

    // Pick the sleep session with the latest wake-up time (sleepEnd <= now preferred)
    final sorted = [...sleepLogs]
      ..sort((a, b) => b.sleepEnd.compareTo(a.sleepEnd));
    final latest = sorted.first;

    final rawSleep = latest.sleepEnd.difference(latest.sleepStart);
    final sleepDuration = rawSleep.isNegative ? Duration.zero : rawSleep;
    final awakeBudget = Duration(
      seconds: (sleepDuration.inSeconds * 2),
    );
    final rawElapsed = current.difference(latest.sleepEnd);
    final elapsedAwake = rawElapsed.isNegative ? Duration.zero : rawElapsed;
    final remainingAwake = awakeBudget - elapsedAwake;
    final recommendedBedtime = latest.sleepEnd.add(awakeBudget);
    final ratio = awakeBudget.inSeconds > 0
        ? elapsedAwake.inSeconds / awakeBudget.inSeconds
        : 1.0;

    return SleepBudgetStatus(
      latestSleep: latest,
      sleepDuration: sleepDuration,
      awakeBudget: awakeBudget,
      elapsedAwake: elapsedAwake,
      remainingAwake: remainingAwake,
      recommendedBedtime: recommendedBedtime,
      usageRatio: ratio,
    );
  }

  /// Chronological energy reservoir simulation coupling Meals (+kJ),
  /// continuous basal burn (-basalBurnKjPerHour * dt), and Workouts (-kcal * 4.184 kJ).
  ///
  /// Example:
  /// 12:00 meal +2000 kJ -> 13:00 (after 1h @ 350 kJ/h = 1650 kJ) + snack 500 kJ
  /// = 2150 kJ -> 13:30 workout 200 kcal (-836.8 kJ) -> continuous decay to `now`.
  static EnergyReservoirStatus computeEnergyReservoir({
    required List<MealLog> meals,
    required List<ExerciseLog> exercises,
    double basalBurnKjPerHour = 350.0,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final windowStart = current.subtract(const Duration(hours: 48));
    final last24hCutoff = current.subtract(const Duration(hours: 24));

    final events = <_EnergyEvent>[];
    double intake24h = 0;
    double exerciseKcal24h = 0;
    DateTime? lastMealAt;

    for (final m in meals) {
      if (m.eatenAt.isAfter(current)) continue;
      if (lastMealAt == null || m.eatenAt.isAfter(lastMealAt)) {
        lastMealAt = m.eatenAt;
      }
      if (!m.eatenAt.isBefore(last24hCutoff)) {
        intake24h += m.energyKj;
      }
      if (!m.eatenAt.isBefore(windowStart)) {
        events.add(
          _EnergyEvent(
            timestamp: m.eatenAt,
            label: m.title,
            deltaKj: m.energyKj,
            isExercise: false,
          ),
        );
      }
    }

    for (final ex in exercises) {
      if (ex.performedAt.isAfter(current)) continue;
      if (!ex.performedAt.isBefore(last24hCutoff)) {
        exerciseKcal24h += ex.caloriesKcal;
      }
      if (!ex.performedAt.isBefore(windowStart)) {
        final burnKj = ex.caloriesKcal * kcalToKjFactor;
        events.add(
          _EnergyEvent(
            timestamp: ex.performedAt,
            label: '${ex.name} (${ex.caloriesKcal.toStringAsFixed(0)} kcal)',
            deltaKj: -burnKj,
            isExercise: true,
          ),
        );
      }
    }

    events.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    double balance = 0.0;
    DateTime? prevTime;
    final trace = <EnergyTraceStep>[];

    for (final ev in events) {
      if (prevTime != null) {
        final dtHours =
            math.max(0.0, ev.timestamp.difference(prevTime).inSeconds / 3600.0);
        balance = math.max(0.0, balance - dtHours * basalBurnKjPerHour);
      }
      balance = math.max(0.0, balance + ev.deltaKj);
      trace.add(
        EnergyTraceStep(
          timestamp: ev.timestamp,
          label: ev.label,
          deltaKj: ev.deltaKj,
          balanceAfterKj: balance,
          isExercise: ev.isExercise,
        ),
      );
      prevTime = ev.timestamp;
    }

    // Decay from the last event to current time
    if (prevTime != null) {
      final dtToNow =
          math.max(0.0, current.difference(prevTime).inSeconds / 3600.0);
      balance = math.max(0.0, balance - dtToNow * basalBurnKjPerHour);
    }

    final tier = balance >= EnergyReservoirStatus.notHungryThresholdKj
        ? HungerTier.notHungry
        : (balance >= EnergyReservoirStatus.urgentThresholdKj
            ? HungerTier.hungry
            : HungerTier.urgent);

    final hoursUntilHungry =
        balance > EnergyReservoirStatus.notHungryThresholdKj &&
                basalBurnKjPerHour > 0
            ? (balance - EnergyReservoirStatus.notHungryThresholdKj) /
                basalBurnKjPerHour
            : null;
    final hoursUntilUrgent =
        balance > EnergyReservoirStatus.urgentThresholdKj &&
                basalBurnKjPerHour > 0
            ? (balance - EnergyReservoirStatus.urgentThresholdKj) /
                basalBurnKjPerHour
            : null;

    return EnergyReservoirStatus(
      currentEnergyKj: balance,
      hungerTier: tier,
      basalBurnKjPerHour: basalBurnKjPerHour,
      intakeLast24hKj: intake24h,
      exerciseBurnLast24hKcal: exerciseKcal24h,
      exerciseBurnLast24hKj: exerciseKcal24h * kcalToKjFactor,
      hoursUntilHungry: hoursUntilHungry,
      hoursUntilUrgent: hoursUntilUrgent,
      lastMealAt: lastMealAt,
      timelineSteps: trace.reversed.take(8).toList(),
    );
  }

  static String formatDurationHM(Duration d) {
    final neg = d.isNegative;
    final abs = d.abs();
    final hours = abs.inHours;
    final minutes = abs.inMinutes.remainder(60);
    final text = '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    return neg ? '-$text' : text;
  }
}

class _EnergyEvent {
  const _EnergyEvent({
    required this.timestamp,
    required this.label,
    required this.deltaKj,
    required this.isExercise,
  });

  final DateTime timestamp;
  final String label;
  final double deltaKj;
  final bool isExercise;
}
