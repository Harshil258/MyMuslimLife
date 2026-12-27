/// Data models and OEM battery/autostart guidance for reliable local Adhan
/// and prayer alerts (P0-05 foundation; UI polish extends in P1-04).
class OemBatteryGuidance {
  const OemBatteryGuidance({
    required this.oemLabel,
    required this.settingsPath,
    required this.guidance,
  });

  final String oemLabel;
  final String settingsPath;
  final String guidance;
}

class ScheduledAlarmEntry {
  const ScheduledAlarmEntry({
    required this.epochMs,
    required this.channelMode,
    required this.exactRequested,
  });

  final int epochMs;
  final int channelMode;
  final bool exactRequested;
}

class ScheduledAlarmRegistry {
  const ScheduledAlarmRegistry({
    required this.entries,
    required this.nativeCount,
  });

  final List<ScheduledAlarmEntry> entries;
  final int nativeCount;

  bool get hasUpcoming => entries.isNotEmpty;
  int get plannedCount => entries.length;
}

class AdhanHealthSnapshot {
  const AdhanHealthSnapshot({
    required this.notificationsAllowed,
    required this.exactAlarmAllowed,
    required this.ignoringBatteryOptimizations,
    required this.oemGuide,
    required this.registry,
  });

  final bool notificationsAllowed;
  final bool exactAlarmAllowed;
  final bool ignoringBatteryOptimizations;
  final OemBatteryGuidance oemGuide;
  final ScheduledAlarmRegistry registry;

  bool get allCoreHealthy =>
      notificationsAllowed && exactAlarmAllowed && ignoringBatteryOptimizations;
}

class AdhanCheckItem {
  const AdhanCheckItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.healthy,
    this.fixLabel,
  });

  final String id;
  final String title;
  final String detail;
  final bool healthy;
  final String? fixLabel;
}

/// Builds the 6-point Adhan Reliability Centre checklist where every
/// unhealthy check carries an explicit, actionable fix label.
List<AdhanCheckItem> buildHealthChecks({
  required bool notificationsAllowed,
  required bool exactAlarmAllowed,
  required bool ignoringBattery,
  required bool hasCity,
  required bool hasPrayerTable,
  required bool hasUpcomingAlert,
  required OemBatteryGuidance oemGuide,
}) => [
  AdhanCheckItem(
    id: 'notifications',
    title: 'Notification permission',
    detail: notificationsAllowed
        ? 'Allowed for your selected alert mode'
        : 'Blocked in Android notification settings',
    healthy: notificationsAllowed,
    fixLabel: notificationsAllowed ? null : 'Open notification settings',
  ),
  AdhanCheckItem(
    id: 'exact_alarm',
    title: 'Exact alarm access',
    detail: exactAlarmAllowed
        ? 'Exact scheduling permitted on this device'
        : 'Exact alarm permission disabled — Android may delay alerts',
    healthy: exactAlarmAllowed,
    fixLabel: exactAlarmAllowed ? null : 'Allow exact alarms',
  ),
  AdhanCheckItem(
    id: 'battery',
    title: 'Background & battery (${oemGuide.oemLabel})',
    detail: ignoringBattery
        ? 'Battery optimization unrestricted (${oemGuide.settingsPath})'
        : 'Restricted — ${oemGuide.guidance}',
    healthy: ignoringBattery,
    fixLabel: ignoringBattery ? null : 'Fix battery setting',
  ),
  AdhanCheckItem(
    id: 'city',
    title: 'City & timezone',
    detail: hasCity
        ? 'City configured offline'
        : 'No city chosen yet — cannot calculate or schedule prayer alerts',
    healthy: hasCity,
    fixLabel: hasCity ? null : 'Select city',
  ),
  AdhanCheckItem(
    id: 'prayer_source',
    title: 'Prayer timetable source',
    detail: hasPrayerTable
        ? 'Active timetable available offline'
        : 'No timetable calculated or imported',
    healthy: hasPrayerTable,
    fixLabel: hasPrayerTable ? null : 'Set up prayer times',
  ),
  AdhanCheckItem(
    id: 'next_reminder',
    title: 'Next scheduled reminder',
    detail: hasUpcomingAlert
        ? 'At least one upcoming alert queued'
        : 'No upcoming reminders currently queued',
    healthy: hasUpcomingAlert,
    fixLabel: hasUpcomingAlert ? null : 'Enable prayer alerts',
  ),
];

/// Returns actionable background/autostart battery instructions tailored to
/// common Android OEM skins that restrict background alarms by default.
OemBatteryGuidance oemBatteryGuidanceFor(String? manufacturer) {
  final m = (manufacturer ?? '').trim().toLowerCase();
  if (m.contains('realme') || m.contains('oppo')) {
    return const OemBatteryGuidance(
      oemLabel: 'Realme / ColorOS',
      settingsPath:
          'Settings > Apps > App management > My Muslim Life > Battery usage',
      guidance:
          'Allow background activity and Allow auto-launch so Fajr and prayer alerts fire when the screen is off.',
    );
  }
  if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
    return const OemBatteryGuidance(
      oemLabel: 'Xiaomi / HyperOS / MIUI',
      settingsPath:
          'App info > Battery saver > No restrictions + enable Autostart',
      guidance:
          'Set Battery saver to No restrictions and turn on Autostart to prevent the OS from deferring scheduled alarms.',
    );
  }
  if (m.contains('vivo') || m.contains('iqoo')) {
    return const OemBatteryGuidance(
      oemLabel: 'Vivo / iQOO',
      settingsPath:
          'Settings > Battery > Background power consumption management',
      guidance:
          'Select High background power usage and enable Autostart for reliable adhan delivery.',
    );
  }
  if (m.contains('samsung')) {
    return const OemBatteryGuidance(
      oemLabel: 'Samsung One UI',
      settingsPath:
          'App info > Battery > Unrestricted (and remove from Sleeping apps)',
      guidance:
          'Choose Unrestricted battery usage so One UI does not put prayer reminders to sleep.',
    );
  }
  if (m.contains('oneplus')) {
    return const OemBatteryGuidance(
      oemLabel: 'OnePlus OxygenOS',
      settingsPath:
          'App info > Battery usage > Allow background activity & Allow auto-launch',
      guidance:
          'Enable Allow background activity to keep exact prayer alarms reliable overnight.',
    );
  }
  return const OemBatteryGuidance(
    oemLabel: 'Android',
    settingsPath: 'App info > App battery usage > Unrestricted',
    guidance:
        'Choose Unrestricted battery usage so Android does not delay scheduled reminders in Doze mode.',
  );
}
