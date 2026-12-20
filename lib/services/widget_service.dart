import 'dart:io';

import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:planetxt/constants/app_constants.dart';
import 'package:planetxt/l10n/l10n.dart';
import 'package:planetxt/themes/app_themes.dart';
import 'package:planetxt/utils/logger.dart';
import 'package:planetxt/services/shared_prefs_service.dart';
import 'package:planetxt_core/planetxt_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class WidgetService {
  static const String _widgetName = 'PlaneTxtWidget';
  static const String _dailyContentKey = 'widget_daily_content';
  static const String _notesContentKey = 'widget_notes_content';
  static const String _dateKey = 'widget_date';

  static const String _alarmPermissionChannel = 'planetxt/alarm_permission';

  static AppTheme _resolveAppTheme(SharedPreferences prefs) {
    final rawIndex =
        prefs.getInt(AppConstants.appThemeKey) ?? AppTheme.gruvbox.index;
    if (rawIndex < 0 || rawIndex >= AppTheme.values.length) {
      return AppTheme.gruvbox;
    }
    return AppTheme.values[rawIndex];
  }

  static ThemeData _resolveWidgetThemeData(
    SharedPreferences prefs, {
    bool? isDarkThemeOverride,
  }) {
    final appTheme = _resolveAppTheme(prefs);
    final isDark = isDarkThemeOverride ??
        prefs.getBool(AppConstants.widgetThemeKey) ??
        false;

    final themeData = AppThemes.getTheme(appTheme);
    return isDark ? themeData.darkTheme : themeData.lightTheme;
  }

  static Future<void> _saveWidgetColors(
    SharedPreferences prefs, {
    bool? isDarkThemeOverride,
  }) async {
    final theme = _resolveWidgetThemeData(
      prefs,
      isDarkThemeOverride: isDarkThemeOverride,
    );

    final backgroundColor =
        theme.colorScheme.surfaceContainerHighest.toARGB32();
    final titleColor = theme.colorScheme.primary.toARGB32();
    final textColor = theme.colorScheme.onSurface.toARGB32();

    await prefs.setInt(AppConstants.widgetBackgroundColorKey, backgroundColor);
    await prefs.setInt(AppConstants.widgetTitleColorKey, titleColor);
    await prefs.setInt(AppConstants.widgetTextColorKey, textColor);

    await HomeWidget.saveWidgetData<int>(
      AppConstants.widgetBackgroundColorKey,
      backgroundColor,
    );
    await HomeWidget.saveWidgetData<int>(
      AppConstants.widgetTitleColorKey,
      titleColor,
    );
    await HomeWidget.saveWidgetData<int>(
      AppConstants.widgetTextColorKey,
      textColor,
    );
  }

  static Future<void> updateWidgetColors() async {
    try {
      final prefs = SharedPrefsService.instance;
      await _saveWidgetColors(prefs);

      await HomeWidget.saveWidgetData(
        'widget_colors_updated',
        DateTime.now().millisecondsSinceEpoch.toString(),
      );

      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i('📱 WidgetService: Updated widget colors');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget colors', error: e);
    }
  }

  /// Initialize the widget service
  static Future<void> initialize() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        await HomeWidget.setAppGroupId('group.fr.rvier.planetxt');
      }
      Log.i('📱 WidgetService: Initialized successfully');
    } catch (e) {
      Log.e('❌ WidgetService: Error initializing', error: e);
    }
  }

  /// Check if exact alarms are allowed (Android 12+). Returns true on other platforms.
  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    try {
      final methodChannel = const MethodChannel(_alarmPermissionChannel);
      final result =
          await methodChannel.invokeMethod<bool>('canScheduleExactAlarms');
      return result ?? true;
    } catch (e) {
      Log.w('⚠️ WidgetService: canScheduleExactAlarms failed, assuming allowed',
          error: e);
      return true;
    }
  }

  /// Open exact alarm permission settings (Android 12+)
  static Future<void> openAlarmPermissionSettings() async {
    if (!Platform.isAndroid) return;
    try {
      final methodChannel = const MethodChannel(_alarmPermissionChannel);
      await methodChannel.invokeMethod('openAlarmPermissionSettings');
    } catch (e) {
      Log.e('❌ WidgetService: Failed to open alarm permission settings',
          error: e);
    }
  }

  /// Update widget with today's daily file content
  static Future<void> updateWithDailyFile(DailyFile? dailyFile,
      {bool? isDarkTheme, double? transparency}) async {
    if (dailyFile == null) return;

    try {
      // Use raw markdown content for widget
      final content = dailyFile.content;

      // Format content for widget with daily view style
      final widgetContent =
          _formatDailyContentWithMarkdown(dailyFile.date, content);

      // Save to SharedPreferences for widget access
      final prefs = SharedPrefsService.instance;
      await prefs.setString(_dailyContentKey, widgetContent);
      await prefs.setString(_dateKey, dailyFile.date);

      // Save theme preference if provided
      if (isDarkTheme != null) {
        await prefs.setBool(AppConstants.widgetThemeKey, isDarkTheme);
        await HomeWidget.saveWidgetData<bool>(
          AppConstants.widgetThemeKey,
          isDarkTheme,
        );
        Log.d('📱 WidgetService: Saved widget theme preference: $isDarkTheme');
      }

      // Save transparency preference if provided
      if (transparency != null) {
        await prefs.setDouble(AppConstants.widgetTransparencyKey, transparency);
        await HomeWidget.saveWidgetData<double>(
          AppConstants.widgetTransparencyKey,
          transparency,
        );
        Log.d(
            '📱 WidgetService: Saved widget transparency preference: $transparency');
      }

      await _saveWidgetColors(
        prefs,
        isDarkThemeOverride: isDarkTheme,
      );

      // Update widget
      await HomeWidget.saveWidgetData<String>(_dailyContentKey, widgetContent);
      await HomeWidget.saveWidgetData<String>(_dateKey, dailyFile.date);
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i(
          '📱 WidgetService: Updated widget with daily content for ${dailyFile.date}');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget with daily file', error: e);
    }
  }

  /// Update widget with recent notes
  static Future<void> updateWithNotes(List<NoteFile> notes,
      {bool? isDarkTheme, double? transparency}) async {
    try {
      // Get the 3 most recent notes
      final recentNotes = notes.take(3).toList();

      // Format notes for widget with raw markdown
      final widgetContent = _formatNotesWithMarkdown(recentNotes);

      // Save to SharedPreferences for widget access
      final prefs = SharedPrefsService.instance;
      await prefs.setString(_notesContentKey, widgetContent);

      // Save theme preference if provided
      if (isDarkTheme != null) {
        await prefs.setBool(AppConstants.widgetThemeKey, isDarkTheme);
        await HomeWidget.saveWidgetData<bool>(
          AppConstants.widgetThemeKey,
          isDarkTheme,
        );
      }

      // Save transparency preference if provided
      if (transparency != null) {
        await prefs.setDouble(AppConstants.widgetTransparencyKey, transparency);
        await HomeWidget.saveWidgetData<double>(
          AppConstants.widgetTransparencyKey,
          transparency,
        );
      }

      await _saveWidgetColors(
        prefs,
        isDarkThemeOverride: isDarkTheme,
      );

      // Update widget
      await HomeWidget.saveWidgetData<String>(_notesContentKey, widgetContent);
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i(
          '📱 WidgetService: Updated widget with ${recentNotes.length} recent notes');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget with notes', error: e);
    }
  }

  /// The day's todos as the widget lists them: a box drawn as a mark, and the
  /// text of the line. A line the day was told not to show is not one of them,
  /// so a todo put aside behind a `>` never reaches the home screen. Neither is
  /// one that waits on something: five lines beside the app's icon answer "what
  /// now", and a todo that cannot be done today is no answer to that.
  ///
  /// The one being worked on is first, the ordinary ones follow, and what the
  /// day is done with is last: the order the day's own tasks section puts them
  /// in, since it is the same question the widget is asked.
  ///
  /// The signs a todo carries are read and not printed. The widget has no colour
  /// and no weight to spend, and a bare `?` on a home screen is a character whose
  /// meaning is a legend away; what the signs say is said here by the line's
  /// place in the list, which is the only channel this surface has.
  @visibleForTesting
  static List<String> widgetTodos(String content) {
    final lines = content.split('\n');
    final inHand = <String>[];
    final owed = <String>[];
    final done = <String>[];

    for (final line in lines) {
      final trimmed = line.trim();
      final todoMatch = RegExp(r'^-\s*\[\s*([xX\s])\s*\]\s*([?!_]*)\s+(.+)$')
          .firstMatch(trimmed);
      if (todoMatch == null) continue;
      final marks = TodoMark.parse(todoMatch.group(2)!);
      if (marks.contains(TodoMark.parked)) continue;
      final text = todoMatch.group(3)!.trim();
      if (text.isEmpty) continue;
      // Visual indicator for completion status
      final status = todoMatch.group(1)!.toLowerCase() == 'x' ? '✓' : '○';
      final shown = '$status $text';
      if (status == '✓') {
        done.add(shown);
      } else if (TodoMark.posture(marks) == TodoMark.working) {
        inHand.add(shown);
      } else {
        owed.add(shown);
      }
    }

    return [...inHand, ...owed, ...done].take(5).toList(); // Limit to 5 todos
  }

  /// The day's events as the widget lists them: the ones with no time first,
  /// then by hour. A timed row shows its hour; an event with no time has none,
  /// so its text is the whole row. The widget shows three at most.
  @visibleForTesting
  static List<String> widgetEvents(String date, String content) {
    final ordered =
        CalendarEvent.inDayOrder(MarkdownParser.parseEvents(date, content));
    final rows = <String>[];
    for (final event in ordered) {
      final row = event.isAllDay
          ? event.displayTitle
          : '${event.formattedTime} ${event.displayTitle}';
      if (row.trim().isEmpty) continue;
      rows.add(row);
      if (rows.length == 3) break;
    }
    return rows;
  }

  /// Format daily content with markdown for widget display
  static String _formatDailyContentWithMarkdown(String date, String content) {
    if (content.trim().isEmpty) {
      return deviceL10n.homeWidgetNoContentToday;
    }

    // Create structured widget content similar to daily view
    return _createStructuredWidgetContent(date, content);
  }

  /// Create a more detailed widget content with structured layout
  static String _createStructuredWidgetContent(String date, String content) {
    final events = widgetEvents(date, content);
    final tasks = widgetTodos(content);

    final buffer = StringBuffer();

    // Events section with icon and styling (similar to daily view)
    if (events.isNotEmpty) {
      buffer.writeln('📅 ${deviceL10n.homeWidgetEvents}');
      for (final event in events) {
        buffer.writeln('  $event');
      }
      buffer.writeln();
    }

    // Tasks section with icon and styling (similar to daily view)
    if (tasks.isNotEmpty) {
      buffer.writeln('✓ ${deviceL10n.homeWidgetTasks}');
      for (final task in tasks) {
        buffer.writeln('  $task');
      }
    }

    if (buffer.isEmpty) {
      return deviceL10n.homeWidgetNoEventsOrTasks;
    }

    return buffer.toString();
  }

  /// Format notes with markdown for widget display
  static String _formatNotesWithMarkdown(List<NoteFile> notes) {
    if (notes.isEmpty) {
      return deviceL10n.homeWidgetNoRecentNotes;
    }

    final buffer = StringBuffer();

    for (int i = 0; i < notes.length && i < 3; i++) {
      final note = notes[i];
      final displayName = note.displayName;

      if (i > 0) buffer.writeln();
      buffer.writeln('**$displayName**');

      // Get first few lines of content, preserving markdown
      final lines = note.content.split('\n');
      const maxLines = 4;
      for (int j = 0; j < lines.length && j < maxLines; j++) {
        final line = lines[j].trim();
        if (line.isNotEmpty) {
          buffer.writeln(line);
        }
      }

      if (lines.length > maxLines) {
        buffer.writeln('...');
      }
    }

    return buffer.toString();
  }

  /// Update widget theme only
  static Future<void> updateWidgetTheme(bool isDarkTheme) async {
    try {
      // Save theme preference
      final prefs = SharedPrefsService.instance;
      await prefs.setBool(AppConstants.widgetThemeKey, isDarkTheme);
      await HomeWidget.saveWidgetData<bool>(
        AppConstants.widgetThemeKey,
        isDarkTheme,
      );

      await _saveWidgetColors(
        prefs,
        isDarkThemeOverride: isDarkTheme,
      );

      // Force widget update by updating the widget data
      await HomeWidget.saveWidgetData('widget_theme_updated',
          DateTime.now().millisecondsSinceEpoch.toString());

      // Update widget to refresh with new theme
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i(
          '📱 WidgetService: Updated widget theme to ${isDarkTheme ? 'dark' : 'light'}');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget theme', error: e);
    }
  }

  /// Update widget transparency only
  static Future<void> updateWidgetTransparency(double transparency) async {
    try {
      // Save transparency preference
      final prefs = SharedPrefsService.instance;
      await prefs.setDouble(AppConstants.widgetTransparencyKey, transparency);
      await HomeWidget.saveWidgetData<double>(
        AppConstants.widgetTransparencyKey,
        transparency,
      );

      // Force widget update by updating the widget data
      await HomeWidget.saveWidgetData('widget_transparency_updated',
          DateTime.now().millisecondsSinceEpoch.toString());

      // Update widget to refresh with new transparency
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i(
          '📱 WidgetService: Updated widget transparency to ${(transparency * 100).round()}%');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget transparency', error: e);
    }
  }

  /// The widget reads [size] for its title, its content 6/7 of it.
  static Future<void> updateWidgetTextSize(double size) async {
    try {
      await HomeWidget.saveWidgetData<double>(
          AppConstants.widgetTextSizeKey, size);
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget text size', error: e);
    }
  }

  /// Update widget to show empty state for a given date (no daily file exists)
  static Future<void> updateWidgetEmptyDay(String date) async {
    try {
      final widgetContent = deviceL10n.homeWidgetNoEventsOrTasks;

      final prefs = SharedPrefsService.instance;
      await prefs.setString(_dailyContentKey, widgetContent);
      await prefs.setString(_dateKey, date);

      await _saveWidgetColors(prefs);

      await HomeWidget.saveWidgetData<String>(_dailyContentKey, widgetContent);
      await HomeWidget.saveWidgetData<String>(_dateKey, date);
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i('📱 WidgetService: Updated widget with empty day for $date');
    } catch (e) {
      Log.e('❌ WidgetService: Error updating widget for empty day', error: e);
    }
  }

  /// Clear widget data
  static Future<void> clearWidget() async {
    try {
      final prefs = SharedPrefsService.instance;
      await prefs.remove(_dailyContentKey);
      await prefs.remove(_notesContentKey);
      await prefs.remove(_dateKey);

      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );

      Log.i('📱 WidgetService: Cleared widget data');
    } catch (e) {
      Log.e('❌ WidgetService: Error clearing widget', error: e);
    }
  }

  /// Test widget functionality
  static Future<bool> testWidget() async {
    try {
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: 'PlaneTxtWidgetProvider',
      );
      Log.i('📱 WidgetService: Widget test successful');
      return true;
    } catch (e) {
      Log.e('❌ WidgetService: Widget test failed', error: e);
      return false;
    }
  }

  /// Dispose widget resources
  static Future<void> dispose() async {
    try {
      // Clear widget data
      await clearWidget();
      Log.i('📱 WidgetService: Disposed widget resources');
    } catch (e) {
      Log.e('❌ WidgetService: Error disposing widget', error: e);
    }
  }
}
