import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('bn'),
    Locale('en'),
    Locale('hi'),
    Locale('ur'),
  ];

  /// No description provided for @bedtimePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan sleep before Fajr'**
  String get bedtimePlan;

  /// No description provided for @bedtime.
  ///
  /// In en, this message translates to:
  /// **'Bedtime'**
  String get bedtime;

  /// No description provided for @sleepDuration.
  ///
  /// In en, this message translates to:
  /// **'Hours of sleep'**
  String get sleepDuration;

  /// No description provided for @windDown.
  ///
  /// In en, this message translates to:
  /// **'Start winding down'**
  String get windDown;

  /// No description provided for @planOnly.
  ///
  /// In en, this message translates to:
  /// **'Planning only. No alarm will be set.'**
  String get planOnly;

  /// No description provided for @pastBedtime.
  ///
  /// In en, this message translates to:
  /// **'This bedtime has passed. Choose a shorter interval or check the next day.'**
  String get pastBedtime;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming times'**
  String get noUpcoming;

  /// No description provided for @checkTable.
  ///
  /// In en, this message translates to:
  /// **'Check timetable'**
  String get checkTable;

  /// No description provided for @blockedChannel.
  ///
  /// In en, this message translates to:
  /// **'Reminders blocked'**
  String get blockedChannel;

  /// No description provided for @plannedAlerts.
  ///
  /// In en, this message translates to:
  /// **'Planned reminders'**
  String get plannedAlerts;

  /// No description provided for @testHint.
  ///
  /// In en, this message translates to:
  /// **'Check your notification panel. A test cannot guarantee later delivery.'**
  String get testHint;

  /// No description provided for @prayerGuide.
  ///
  /// In en, this message translates to:
  /// **'Prayer guide'**
  String get prayerGuide;

  /// No description provided for @dawnMeaning.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get dawnMeaning;

  /// No description provided for @middayMeaning.
  ///
  /// In en, this message translates to:
  /// **'Midday, after the sun passes its highest point'**
  String get middayMeaning;

  /// No description provided for @afternoonMeaning.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoonMeaning;

  /// No description provided for @sunsetMeaning.
  ///
  /// In en, this message translates to:
  /// **'Just after sunset'**
  String get sunsetMeaning;

  /// No description provided for @nightMeaning.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get nightMeaning;

  /// No description provided for @suhoorMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meal before dawn during a fast'**
  String get suhoorMeaning;

  /// No description provided for @iftarMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meal to break the fast at sunset'**
  String get iftarMeaning;

  /// No description provided for @qiblaMeaning.
  ///
  /// In en, this message translates to:
  /// **'The direction of the Kaaba in Mecca for prayer'**
  String get qiblaMeaning;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @plan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get plan;

  /// No description provided for @circle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get circle;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get next;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Make time for what matters.'**
  String get welcome;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get guest;

  /// No description provided for @local.
  ///
  /// In en, this message translates to:
  /// **'Only on this device'**
  String get local;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Who will use this planner?'**
  String get age;

  /// No description provided for @adult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get adult;

  /// No description provided for @teen.
  ///
  /// In en, this message translates to:
  /// **'Teen'**
  String get teen;

  /// No description provided for @child.
  ///
  /// In en, this message translates to:
  /// **'Child with guardian'**
  String get child;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Your priorities'**
  String get priority;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get city;

  /// No description provided for @style.
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get style;

  /// No description provided for @simple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get simple;

  /// No description provided for @standard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standard;

  /// No description provided for @expressive.
  ///
  /// In en, this message translates to:
  /// **'Expressive'**
  String get expressive;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get dark;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get alerts;

  /// No description provided for @quiet.
  ///
  /// In en, this message translates to:
  /// **'Private pause'**
  String get quiet;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @delay.
  ///
  /// In en, this message translates to:
  /// **'Generic alerts for the next 7 days. Delivery may be delayed or blocked after force stop. Reopen to refresh.'**
  String get delay;

  /// No description provided for @denied.
  ///
  /// In en, this message translates to:
  /// **'Alerts unavailable. Check your plan here.'**
  String get denied;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add activity'**
  String get add;

  /// No description provided for @task.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get task;

  /// No description provided for @event.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @oneMinute.
  ///
  /// In en, this message translates to:
  /// **'1 Minute'**
  String get oneMinute;

  /// No description provided for @oneHour.
  ///
  /// In en, this message translates to:
  /// **'1 Hour'**
  String get oneHour;

  /// No description provided for @mins.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get mins;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hours;

  /// No description provided for @flex.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get flex;

  /// No description provided for @fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get fixed;

  /// No description provided for @relative.
  ///
  /// In en, this message translates to:
  /// **'Relative to prayer or meal'**
  String get relative;

  /// No description provided for @offset.
  ///
  /// In en, this message translates to:
  /// **'Minutes before (−) or after (+)'**
  String get offset;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled'**
  String get none;

  /// No description provided for @once.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get once;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @until.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get until;

  /// No description provided for @every.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get every;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get remove;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Check your entries'**
  String get invalid;

  /// No description provided for @conflict.
  ///
  /// In en, this message translates to:
  /// **'Time overlap'**
  String get conflict;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get keep;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Move to tomorrow'**
  String get later;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Unfinished tasks'**
  String get review;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'All done for now'**
  String get empty;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Your next steps'**
  String get steps;

  /// No description provided for @adjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust your day'**
  String get adjust;

  /// No description provided for @lists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get lists;

  /// No description provided for @focus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focus;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @prayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayer;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get upcoming;

  /// No description provided for @missing.
  ///
  /// In en, this message translates to:
  /// **'No reviewed timetable for this date and city'**
  String get missing;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'Import reviewed timetable'**
  String get load;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Invalid or unapproved timetable'**
  String get reject;

  /// No description provided for @mosque.
  ///
  /// In en, this message translates to:
  /// **'Congregation'**
  String get mosque;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @fajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get fajr;

  /// No description provided for @dhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get dhuhr;

  /// No description provided for @asr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asr;

  /// No description provided for @maghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get maghrib;

  /// No description provided for @isha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get isha;

  /// No description provided for @suhoor.
  ///
  /// In en, this message translates to:
  /// **'Suhoor'**
  String get suhoor;

  /// No description provided for @iftar.
  ///
  /// In en, this message translates to:
  /// **'Iftar'**
  String get iftar;

  /// No description provided for @qibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qibla;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual bearing • Align the top with true north. No live compass.'**
  String get manual;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Hijri calendar'**
  String get calendar;

  /// No description provided for @estimate.
  ///
  /// In en, this message translates to:
  /// **'Civil estimate • Local dates may differ'**
  String get estimate;

  /// No description provided for @ramadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get ramadan;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Local child profile'**
  String get profile;

  /// No description provided for @nickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get nickname;

  /// No description provided for @guardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian PIN (6+ digits)'**
  String get guardian;

  /// No description provided for @chores.
  ///
  /// In en, this message translates to:
  /// **'Chores'**
  String get chores;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Action failed. Please retry.'**
  String get error;

  /// No description provided for @erase.
  ///
  /// In en, this message translates to:
  /// **'Erase all local data?'**
  String get erase;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get summary;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export a readable JSON file'**
  String get exportData;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this file can read the selected items. Save it somewhere private.'**
  String get warning;

  /// No description provided for @pinClock.
  ///
  /// In en, this message translates to:
  /// **'Pin a private clock widget'**
  String get pinClock;

  /// No description provided for @future.
  ///
  /// In en, this message translates to:
  /// **'This and future occurrences'**
  String get future;

  /// No description provided for @single.
  ///
  /// In en, this message translates to:
  /// **'Only this occurrence'**
  String get single;

  /// No description provided for @ics.
  ///
  /// In en, this message translates to:
  /// **'Import calendar event'**
  String get ics;

  /// No description provided for @existing.
  ///
  /// In en, this message translates to:
  /// **'Already imported'**
  String get existing;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only copy'**
  String get readOnly;

  /// No description provided for @busy.
  ///
  /// In en, this message translates to:
  /// **'Busy day'**
  String get busy;

  /// No description provided for @rest.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get rest;

  /// No description provided for @shift.
  ///
  /// In en, this message translates to:
  /// **'Night shift'**
  String get shift;

  /// No description provided for @travel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get travel;

  /// No description provided for @hideToday.
  ///
  /// In en, this message translates to:
  /// **'Hide selected flexible tasks from Today until midnight. They stay in Plan.'**
  String get hideToday;

  /// No description provided for @shiftHint.
  ///
  /// In en, this message translates to:
  /// **'Use this window to suggest times for flexible tasks. Existing appointments stay fixed.'**
  String get shiftHint;

  /// No description provided for @window.
  ///
  /// In en, this message translates to:
  /// **'Preferred hours'**
  String get window;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get finish;

  /// No description provided for @suggest.
  ///
  /// In en, this message translates to:
  /// **'Find a time'**
  String get suggest;

  /// No description provided for @noSlot.
  ///
  /// In en, this message translates to:
  /// **'No free time in this window'**
  String get noSlot;

  /// No description provided for @occurrences.
  ///
  /// In en, this message translates to:
  /// **'Number of occurrences'**
  String get occurrences;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @work.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get work;

  /// No description provided for @personal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personal;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @study.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get study;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discard;

  /// No description provided for @agenda.
  ///
  /// In en, this message translates to:
  /// **'Agenda'**
  String get agenda;

  /// No description provided for @dateChange.
  ///
  /// In en, this message translates to:
  /// **'Recurring times follow the city. Fixed appointments keep the same instant. A timetable is needed for the new city.'**
  String get dateChange;

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'Time adjusted for daylight saving'**
  String get changed;

  /// No description provided for @laterOffset.
  ///
  /// In en, this message translates to:
  /// **'Use the second occurrence of this clock time'**
  String get laterOffset;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live compass'**
  String get live;

  /// No description provided for @confidence.
  ///
  /// In en, this message translates to:
  /// **'Low confidence. Move away from metal, hold flat and move in a figure eight.'**
  String get confidence;

  /// No description provided for @trueNorth.
  ///
  /// In en, this message translates to:
  /// **'Estimated true north using the selected city. Hold the phone flat.'**
  String get trueNorth;

  /// No description provided for @nearby.
  ///
  /// In en, this message translates to:
  /// **'Find a nearby city once'**
  String get nearby;

  /// No description provided for @nearbyInfo.
  ///
  /// In en, this message translates to:
  /// **'Use approximate location once to suggest a city. Coordinates stay on this device and are not saved.'**
  String get nearbyInfo;

  /// No description provided for @noCity.
  ///
  /// In en, this message translates to:
  /// **'No nearby city found. Choose a city manually.'**
  String get noCity;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'Lock with device credentials'**
  String get appLock;

  /// No description provided for @lockHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone who knows this device’s screen lock can unlock the app. Keep a screen lock set to retain access.'**
  String get lockHint;

  /// No description provided for @silent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get silent;

  /// No description provided for @vibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get vibrate;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @quietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get quietHours;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'System notification settings'**
  String get notificationSettings;

  /// No description provided for @checkAlert.
  ///
  /// In en, this message translates to:
  /// **'Send test reminder'**
  String get checkAlert;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'You have a reminder'**
  String get reminderBody;

  /// No description provided for @diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Reminder diagnostics'**
  String get diagnostics;

  /// No description provided for @scheduled.
  ///
  /// In en, this message translates to:
  /// **'Upcoming alerts'**
  String get scheduled;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @inexact.
  ///
  /// In en, this message translates to:
  /// **'Inexact delivery'**
  String get inexact;

  /// No description provided for @selectedDate.
  ///
  /// In en, this message translates to:
  /// **'Selected date'**
  String get selectedDate;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get contrast;

  /// No description provided for @motion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get motion;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Local data unavailable. Try again.'**
  String get retry;

  /// No description provided for @newPin.
  ///
  /// In en, this message translates to:
  /// **'Change guardian PIN'**
  String get newPin;

  /// No description provided for @savedTime.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get savedTime;

  /// No description provided for @onlineTimes.
  ///
  /// In en, this message translates to:
  /// **'Check online times'**
  String get onlineTimes;

  /// No description provided for @shareCity.
  ///
  /// In en, this message translates to:
  /// **'AlAdhan will receive the city centre coordinates, date, Asr choice and your IP address. No GPS reading or planner data is sent.'**
  String get shareCity;

  /// No description provided for @unreviewed.
  ///
  /// In en, this message translates to:
  /// **'Unreviewed estimates. Verify with your local mosque. These times do not set reminders.'**
  String get unreviewed;

  /// No description provided for @standardAsr.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standardAsr;

  /// No description provided for @hanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get hanafi;

  /// No description provided for @lookupError.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the online response. Check your connection and try again.'**
  String get lookupError;

  /// No description provided for @pinTools.
  ///
  /// In en, this message translates to:
  /// **'Pin tools to Today'**
  String get pinTools;

  /// No description provided for @speechRate.
  ///
  /// In en, this message translates to:
  /// **'Speech speed'**
  String get speechRate;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching city'**
  String get noResults;

  /// No description provided for @copyReport.
  ///
  /// In en, this message translates to:
  /// **'Copy anonymous diagnostics'**
  String get copyReport;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @deviceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Use device language'**
  String get deviceLanguage;

  /// No description provided for @scanYear.
  ///
  /// In en, this message translates to:
  /// **'Conflicts checked for the first 366 days and the three previewed occurrences. Unresolved times are excluded.'**
  String get scanYear;

  /// No description provided for @clockOnly.
  ///
  /// In en, this message translates to:
  /// **'Clock only'**
  String get clockOnly;

  /// No description provided for @clockDate.
  ///
  /// In en, this message translates to:
  /// **'Clock and date'**
  String get clockDate;

  /// No description provided for @privateClock.
  ///
  /// In en, this message translates to:
  /// **'Uses device time. No city, activities or prayer details appear on the home screen.'**
  String get privateClock;

  /// No description provided for @moreConflicts.
  ///
  /// In en, this message translates to:
  /// **'More conflicts'**
  String get moreConflicts;

  /// No description provided for @mealSetup.
  ///
  /// In en, this message translates to:
  /// **'Meal planning settings'**
  String get mealSetup;

  /// No description provided for @lead.
  ///
  /// In en, this message translates to:
  /// **'Minutes before meal'**
  String get lead;

  /// No description provided for @shareMeals.
  ///
  /// In en, this message translates to:
  /// **'Share meal times'**
  String get shareMeals;

  /// No description provided for @newMeals.
  ///
  /// In en, this message translates to:
  /// **'Applies to new meal activities only. Dates without a reviewed source stay unresolved.'**
  String get newMeals;

  /// No description provided for @completeTask.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get completeTask;

  /// No description provided for @resetTable.
  ///
  /// In en, this message translates to:
  /// **'Remove timetable'**
  String get resetTable;

  /// No description provided for @affected.
  ///
  /// In en, this message translates to:
  /// **'Changed upcoming occurrences'**
  String get affected;

  /// No description provided for @precise.
  ///
  /// In en, this message translates to:
  /// **'Time-sensitive alerts'**
  String get precise;

  /// No description provided for @exactInfo.
  ///
  /// In en, this message translates to:
  /// **'Use Android alarm access for reminders, prayer alerts and focus timers. Ordinary tasks stay inexact. If access is denied, alerts may arrive late.'**
  String get exactInfo;

  /// No description provided for @alarmAccess.
  ///
  /// In en, this message translates to:
  /// **'Android alarm access'**
  String get alarmAccess;

  /// No description provided for @familyPin.
  ///
  /// In en, this message translates to:
  /// **'Family shortcut'**
  String get familyPin;

  /// No description provided for @localDates.
  ///
  /// In en, this message translates to:
  /// **'Local calendar revision'**
  String get localDates;

  /// No description provided for @authorityName.
  ///
  /// In en, this message translates to:
  /// **'Source or local authority'**
  String get authorityName;

  /// No description provided for @revisionDate.
  ///
  /// In en, this message translates to:
  /// **'Publication date'**
  String get revisionDate;

  /// No description provided for @privateDates.
  ///
  /// In en, this message translates to:
  /// **'Personal adjustment for this civil month and city. Dates remain estimates. Prayer and meal times do not change.'**
  String get privateDates;

  /// No description provided for @showHijri.
  ///
  /// In en, this message translates to:
  /// **'Show estimated Hijri dates'**
  String get showHijri;

  /// No description provided for @privateFields.
  ///
  /// In en, this message translates to:
  /// **'Include task notes, dates and schedule details'**
  String get privateFields;

  /// No description provided for @titlesOnly.
  ///
  /// In en, this message translates to:
  /// **'Task titles only'**
  String get titlesOnly;

  /// No description provided for @clearAlerts.
  ///
  /// In en, this message translates to:
  /// **'Clear delivered notifications'**
  String get clearAlerts;

  /// No description provided for @clearInfo.
  ///
  /// In en, this message translates to:
  /// **'Future reminders will stay scheduled.'**
  String get clearInfo;

  /// No description provided for @helpPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Help and privacy'**
  String get helpPrivacy;

  /// No description provided for @privacyInfo.
  ///
  /// In en, this message translates to:
  /// **'Your plan and family profiles are encrypted on this device. Reset removes local data. Files you exported stay where you saved them. Child profiles cannot use online lookup or export.'**
  String get privacyInfo;

  /// No description provided for @trip.
  ///
  /// In en, this message translates to:
  /// **'Temporary trip'**
  String get trip;

  /// No description provided for @backHome.
  ///
  /// In en, this message translates to:
  /// **'Return home'**
  String get backHome;

  /// No description provided for @tripHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination and duration from now. Reminders use home time again after the trip. A day may have two reminders or none when time zones change.'**
  String get tripHint;

  /// No description provided for @tasbih.
  ///
  /// In en, this message translates to:
  /// **'Remembrance counter'**
  String get tasbih;

  /// No description provided for @tasbihCount.
  ///
  /// In en, this message translates to:
  /// **'Tap to count'**
  String get tasbihCount;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @noTarget.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get noTarget;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration feedback'**
  String get haptics;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset counter to zero?'**
  String get resetConfirm;

  /// No description provided for @mySpace.
  ///
  /// In en, this message translates to:
  /// **'My space'**
  String get mySpace;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Private check-in'**
  String get checkIn;

  /// No description provided for @steady.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get steady;

  /// No description provided for @calm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get calm;

  /// No description provided for @tired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get tired;

  /// No description provided for @grateful.
  ///
  /// In en, this message translates to:
  /// **'Grateful'**
  String get grateful;

  /// No description provided for @journal.
  ///
  /// In en, this message translates to:
  /// **'Private journal'**
  String get journal;

  /// No description provided for @journalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get journalEmpty;

  /// No description provided for @journalHint.
  ///
  /// In en, this message translates to:
  /// **'Write privately on this device. Entries are encrypted and excluded from exports.'**
  String get journalHint;

  /// No description provided for @quietTimer.
  ///
  /// In en, this message translates to:
  /// **'Quiet timer'**
  String get quietTimer;

  /// No description provided for @breatheIn.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get breatheIn;

  /// No description provided for @breatheOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get breatheOut;

  /// No description provided for @entryText.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get entryText;

  /// No description provided for @searchJournal.
  ///
  /// In en, this message translates to:
  /// **'Search entries'**
  String get searchJournal;

  /// No description provided for @starterWalk.
  ///
  /// In en, this message translates to:
  /// **'Morning walk'**
  String get starterWalk;

  /// No description provided for @starterRead.
  ///
  /// In en, this message translates to:
  /// **'Read 15 minutes'**
  String get starterRead;

  /// No description provided for @starterFamily.
  ///
  /// In en, this message translates to:
  /// **'Call family'**
  String get starterFamily;

  /// No description provided for @createCircle.
  ///
  /// In en, this message translates to:
  /// **'Create circle'**
  String get createCircle;

  /// No description provided for @circlePurpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get circlePurpose;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Invitation'**
  String get invite;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Safety controls'**
  String get report;

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @plus.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get plus;

  /// No description provided for @offlineSync.
  ///
  /// In en, this message translates to:
  /// **'Offline queue • Sync server not connected'**
  String get offlineSync;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @customTarget.
  ///
  /// In en, this message translates to:
  /// **'Custom target'**
  String get customTarget;

  /// No description provided for @phrase.
  ///
  /// In en, this message translates to:
  /// **'Phrase'**
  String get phrase;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @zakat.
  ///
  /// In en, this message translates to:
  /// **'Zakat calculator'**
  String get zakat;

  /// No description provided for @zakatNote.
  ///
  /// In en, this message translates to:
  /// **'Local estimate only. Enter your own Nisab threshold and verify rules with a qualified scholar. No payments are collected.'**
  String get zakatNote;

  /// No description provided for @zakatCash.
  ///
  /// In en, this message translates to:
  /// **'Cash & bank balance'**
  String get zakatCash;

  /// No description provided for @zakatGold.
  ///
  /// In en, this message translates to:
  /// **'Gold value'**
  String get zakatGold;

  /// No description provided for @zakatSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver value'**
  String get zakatSilver;

  /// No description provided for @zakatInvestments.
  ///
  /// In en, this message translates to:
  /// **'Investments & business'**
  String get zakatInvestments;

  /// No description provided for @zakatDebts.
  ///
  /// In en, this message translates to:
  /// **'Immediate liabilities'**
  String get zakatDebts;

  /// No description provided for @zakatNisab.
  ///
  /// In en, this message translates to:
  /// **'Nisab threshold'**
  String get zakatNisab;

  /// No description provided for @zakatNet.
  ///
  /// In en, this message translates to:
  /// **'Net eligible total'**
  String get zakatNet;

  /// No description provided for @zakatDue.
  ///
  /// In en, this message translates to:
  /// **'Estimated Zakat (2.5%)'**
  String get zakatDue;

  /// No description provided for @zakatBelowNisab.
  ///
  /// In en, this message translates to:
  /// **'Below Nisab threshold'**
  String get zakatBelowNisab;

  /// No description provided for @discreetMode.
  ///
  /// In en, this message translates to:
  /// **'Discreet mode'**
  String get discreetMode;

  /// No description provided for @adhanCheck.
  ///
  /// In en, this message translates to:
  /// **'Adhan health check'**
  String get adhanCheck;

  /// No description provided for @nowWindow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get nowWindow;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'bn', 'en', 'hi', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
