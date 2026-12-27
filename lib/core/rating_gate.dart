import 'domain.dart';

/// Post-success-only rating prompt timing policy (P1-16 §8).
///
/// Strictly avoids prompting before real user success, during errors/excused
/// pauses, or within a 90-day cooldown.
bool shouldShowRatingPrompt(
  Data state,
  DateTime nowUtc, {
  required bool justSucceeded,
  required bool hadErrorInSession,
}) {
  if (!justSucceeded || hadErrorInSession) return false;
  if (state['ratingOptOut'] == true) return false;
  if (state['age'] == 'child') return false;
  if (state['pause'] != null) return false;

  final lastPrompt = state['ratingPromptedMs'] as int?;
  if (lastPrompt != null) {
    final elapsedDays =
        (nowUtc.millisecondsSinceEpoch - lastPrompt) ~/
        const Duration(days: 1).inMilliseconds;
    if (elapsedDays < 90) return false;
  }

  final log =
      (state['prayerLog'] as Map?)?.cast<String, dynamic>() ??
      const <String, dynamic>{};
  final activeDays = prayerDaysPresent(log, nowUtc);
  final hasMasjid =
      (state['masjid'] as Map?)?['name'] is String &&
      ((state['masjid'] as Map)['name'] as String).trim().isNotEmpty;

  return activeDays >= 3 || hasMasjid;
}

void markRatingPromptShown(
  Data state,
  DateTime nowUtc, {
  bool declined = false,
}) {
  state['ratingPromptedMs'] = nowUtc.millisecondsSinceEpoch;
  if (declined) state['ratingOptOut'] = true;
}
