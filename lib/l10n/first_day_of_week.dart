import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Where a week starts, told to Flutter's own date widgets.
///
/// `showDatePicker` has no parameter for the first day of the week - not in
/// this version, nor in the one after it: it asks [MaterialLocalizations] for
/// `firstDayOfWeekIndex`, which answers out of the locale's calendar data and
/// from nowhere else. So a choice made in settings has to be written in at that
/// door, which is what this delegate is: it is installed ahead of Flutter's own
/// - the first delegate of a type is the only one used - loads the locale's real
/// localizations, and hands them back with the one number changed.
///
/// That makes the answer one thing rather than three. The month grid and the
/// week review ask [WeekStartContext.firstDayOfWeek] of a [BuildContext] and so
/// hear exactly what a date picker opened beside them hears, which is the point
/// of the whole exercise: a calendar whose week starts on Monday beside a popup
/// whose week starts on Sunday is two answers to one question, and it is the
/// person who has to work out which one to believe.
class WeekStartLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const WeekStartLocalizationsDelegate({this.firstDayOfWeek});

  /// The chosen day as a `DateTime.weekday` number, or null to let the locale
  /// answer for itself, which it does, unchanged, in that case.
  final int? firstDayOfWeek;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final chosen = firstDayOfWeek;
    // Not written as `async`, and that is deliberate rather than tidy: the
    // locale's localizations are already in hand - GlobalMaterialLocalizations
    // loads them synchronously - and an `async` function of our own would hand
    // [Localizations] a Future to wait on, which is a deferred first frame and
    // an app with no strings at all until it lands. `then` of a synchronous
    // future stays synchronous.
    return GlobalMaterialLocalizations.delegate.load(locale).then((own) {
      return _WeekStartMaterialLocalizations(
        own,
        // Material counts the week from Sunday as nought where DateTime counts
        // Monday as one: the same seven days, one number apart.
        chosen == null
            ? own.firstDayOfWeekIndex
            : chosen % DateTime.daysPerWeek,
      );
    });
  }

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<MaterialLocalizations> old,
  ) =>
      old is WeekStartLocalizationsDelegate &&
      old.firstDayOfWeek != firstDayOfWeek;
}

/// The locale's own localizations, with the first day of the week answered
/// otherwise.
///
/// Everything else - the day and month names, the formats, the strings a date
/// picker asks for - belongs to the locale and goes through untouched. There is
/// no way to say that once in Dart rather than 157 times: a delegate owes
/// [Localizations] a whole [MaterialLocalizations], forwarding an object's
/// members by name needs mirrors that Flutter does not ship, and a [Function.apply]
/// reaches only a function of its own, not a member of `_own`. So the list
/// below is long and each line in it is nothing, and the compiler is what keeps
/// it complete when Flutter adds another.
class _WeekStartMaterialLocalizations implements MaterialLocalizations {
  _WeekStartMaterialLocalizations(this._own, this.firstDayOfWeekIndex);

  final MaterialLocalizations _own;

  @override
  final int firstDayOfWeekIndex;

  @override
  List<String> get narrowWeekdays => _own.narrowWeekdays;
  @override
  String get openAppDrawerTooltip => _own.openAppDrawerTooltip;
  @override
  String get backButtonTooltip => _own.backButtonTooltip;
  @override
  String get clearButtonTooltip => _own.clearButtonTooltip;
  @override
  String get closeButtonTooltip => _own.closeButtonTooltip;
  @override
  String get deleteButtonTooltip => _own.deleteButtonTooltip;
  @override
  String get moreButtonTooltip => _own.moreButtonTooltip;
  @override
  String get nextMonthTooltip => _own.nextMonthTooltip;
  @override
  String get previousMonthTooltip => _own.previousMonthTooltip;
  @override
  String get firstPageTooltip => _own.firstPageTooltip;
  @override
  String get lastPageTooltip => _own.lastPageTooltip;
  @override
  String get nextPageTooltip => _own.nextPageTooltip;
  @override
  String get previousPageTooltip => _own.previousPageTooltip;
  @override
  String get showMenuTooltip => _own.showMenuTooltip;
  @override
  String aboutListTileTitle(String applicationName) => _own.aboutListTileTitle(applicationName);
  @override
  String get licensesPageTitle => _own.licensesPageTitle;
  @override
  String licensesPackageDetailText(int licenseCount) => _own.licensesPackageDetailText(licenseCount);
  @override
  String pageRowsInfoTitle(int firstRow, int lastRow, int rowCount, bool rowCountIsApproximate) => _own.pageRowsInfoTitle(firstRow, lastRow, rowCount, rowCountIsApproximate);
  @override
  String get rowsPerPageTitle => _own.rowsPerPageTitle;
  @override
  String tabLabel({required int tabIndex, required int tabCount}) => _own.tabLabel(tabIndex: tabIndex, tabCount: tabCount);
  @override
  String selectedRowCountTitle(int selectedRowCount) => _own.selectedRowCountTitle(selectedRowCount);
  @override
  String get cancelButtonLabel => _own.cancelButtonLabel;
  @override
  String get closeButtonLabel => _own.closeButtonLabel;
  @override
  String get continueButtonLabel => _own.continueButtonLabel;
  @override
  String get copyButtonLabel => _own.copyButtonLabel;
  @override
  String get cutButtonLabel => _own.cutButtonLabel;
  @override
  String get scanTextButtonLabel => _own.scanTextButtonLabel;
  @override
  String get okButtonLabel => _own.okButtonLabel;
  @override
  String get pasteButtonLabel => _own.pasteButtonLabel;
  @override
  String get selectAllButtonLabel => _own.selectAllButtonLabel;
  @override
  String get lookUpButtonLabel => _own.lookUpButtonLabel;
  @override
  String get searchWebButtonLabel => _own.searchWebButtonLabel;
  @override
  String get shareButtonLabel => _own.shareButtonLabel;
  @override
  String get viewLicensesButtonLabel => _own.viewLicensesButtonLabel;
  @override
  String get anteMeridiemAbbreviation => _own.anteMeridiemAbbreviation;
  @override
  String get postMeridiemAbbreviation => _own.postMeridiemAbbreviation;
  @override
  String get timePickerHourModeAnnouncement => _own.timePickerHourModeAnnouncement;
  @override
  String get timePickerMinuteModeAnnouncement => _own.timePickerMinuteModeAnnouncement;
  @override
  String get modalBarrierDismissLabel => _own.modalBarrierDismissLabel;
  @override
  String get menuDismissLabel => _own.menuDismissLabel;
  @override
  String get drawerLabel => _own.drawerLabel;
  @override
  String get popupMenuLabel => _own.popupMenuLabel;
  @override
  String get menuBarMenuLabel => _own.menuBarMenuLabel;
  @override
  String get dialogLabel => _own.dialogLabel;
  @override
  String get alertDialogLabel => _own.alertDialogLabel;
  @override
  String get searchFieldLabel => _own.searchFieldLabel;
  @override
  String get currentDateLabel => _own.currentDateLabel;
  @override
  String get selectedDateLabel => _own.selectedDateLabel;
  @override
  String get scrimLabel => _own.scrimLabel;
  @override
  String get bottomSheetLabel => _own.bottomSheetLabel;
  @override
  String scrimOnTapHint(String modalRouteContentName) => _own.scrimOnTapHint(modalRouteContentName);
  @override
  TimeOfDayFormat timeOfDayFormat({bool alwaysUse24HourFormat = false}) => _own.timeOfDayFormat(alwaysUse24HourFormat: alwaysUse24HourFormat);
  @override
  ScriptCategory get scriptCategory => _own.scriptCategory;
  @override
  String formatDecimal(int number) => _own.formatDecimal(number);
  @override
  String formatHour(TimeOfDay timeOfDay, {bool alwaysUse24HourFormat = false}) => _own.formatHour(timeOfDay, alwaysUse24HourFormat: alwaysUse24HourFormat);
  @override
  String formatMinute(TimeOfDay timeOfDay) => _own.formatMinute(timeOfDay);
  @override
  String formatTimeOfDay(TimeOfDay timeOfDay, {bool alwaysUse24HourFormat = false}) => _own.formatTimeOfDay(timeOfDay, alwaysUse24HourFormat: alwaysUse24HourFormat);
  @override
  String formatYear(DateTime date) => _own.formatYear(date);
  @override
  String formatCompactDate(DateTime date) => _own.formatCompactDate(date);
  @override
  String formatShortDate(DateTime date) => _own.formatShortDate(date);
  @override
  String formatMediumDate(DateTime date) => _own.formatMediumDate(date);
  @override
  String formatFullDate(DateTime date) => _own.formatFullDate(date);
  @override
  String formatMonthYear(DateTime date) => _own.formatMonthYear(date);
  @override
  String formatShortMonthDay(DateTime date) => _own.formatShortMonthDay(date);
  @override
  DateTime? parseCompactDate(String? inputString) => _own.parseCompactDate(inputString);
  @override
  String get dateSeparator => _own.dateSeparator;
  @override
  String get dateHelpText => _own.dateHelpText;
  @override
  String get selectYearSemanticsLabel => _own.selectYearSemanticsLabel;
  @override
  String get unspecifiedDate => _own.unspecifiedDate;
  @override
  String get unspecifiedDateRange => _own.unspecifiedDateRange;
  @override
  String get dateInputLabel => _own.dateInputLabel;
  @override
  String get dateRangeStartLabel => _own.dateRangeStartLabel;
  @override
  String get dateRangeEndLabel => _own.dateRangeEndLabel;
  @override
  String dateRangeStartDateSemanticLabel(String formattedDate) => _own.dateRangeStartDateSemanticLabel(formattedDate);
  @override
  String dateRangeEndDateSemanticLabel(String formattedDate) => _own.dateRangeEndDateSemanticLabel(formattedDate);
  @override
  String get invalidDateFormatLabel => _own.invalidDateFormatLabel;
  @override
  String get invalidDateRangeLabel => _own.invalidDateRangeLabel;
  @override
  String get dateOutOfRangeLabel => _own.dateOutOfRangeLabel;
  @override
  String get saveButtonLabel => _own.saveButtonLabel;
  @override
  String get datePickerHelpText => _own.datePickerHelpText;
  @override
  String get dateRangePickerHelpText => _own.dateRangePickerHelpText;
  @override
  String get calendarModeButtonLabel => _own.calendarModeButtonLabel;
  @override
  String get inputDateModeButtonLabel => _own.inputDateModeButtonLabel;
  @override
  String get timePickerDialHelpText => _own.timePickerDialHelpText;
  @override
  String get timePickerInputHelpText => _own.timePickerInputHelpText;
  @override
  String get timePickerHourLabel => _own.timePickerHourLabel;
  @override
  String get timePickerMinuteLabel => _own.timePickerMinuteLabel;
  @override
  String get invalidTimeLabel => _own.invalidTimeLabel;
  @override
  String get dialModeButtonLabel => _own.dialModeButtonLabel;
  @override
  String get inputTimeModeButtonLabel => _own.inputTimeModeButtonLabel;
  @override
  String get signedInLabel => _own.signedInLabel;
  @override
  String get hideAccountsLabel => _own.hideAccountsLabel;
  @override
  String get showAccountsLabel => _own.showAccountsLabel;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemToStart => _own.reorderItemToStart;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemToEnd => _own.reorderItemToEnd;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemUp => _own.reorderItemUp;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemDown => _own.reorderItemDown;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemLeft => _own.reorderItemLeft;
  @override
  // Flutter moved these to WidgetsLocalizations and still declares them
  // here, so they come along to be rid of them rather than for use.
  // ignore: deprecated_member_use
  String get reorderItemRight => _own.reorderItemRight;
  @override
  String get expandedIconTapHint => _own.expandedIconTapHint;
  @override
  String get collapsedIconTapHint => _own.collapsedIconTapHint;
  @override
  String get expansionTileExpandedHint => _own.expansionTileExpandedHint;
  @override
  String get expansionTileCollapsedHint => _own.expansionTileCollapsedHint;
  @override
  String get expansionTileExpandedTapHint => _own.expansionTileExpandedTapHint;
  @override
  String get expansionTileCollapsedTapHint => _own.expansionTileCollapsedTapHint;
  @override
  String get expandedHint => _own.expandedHint;
  @override
  String get collapsedHint => _own.collapsedHint;
  @override
  String remainingTextFieldCharacterCount(int remaining) => _own.remainingTextFieldCharacterCount(remaining);
  @override
  String get refreshIndicatorSemanticLabel => _own.refreshIndicatorSemanticLabel;
  @override
  String get keyboardKeyAlt => _own.keyboardKeyAlt;
  @override
  String get keyboardKeyAltGraph => _own.keyboardKeyAltGraph;
  @override
  String get keyboardKeyBackspace => _own.keyboardKeyBackspace;
  @override
  String get keyboardKeyCapsLock => _own.keyboardKeyCapsLock;
  @override
  String get keyboardKeyChannelDown => _own.keyboardKeyChannelDown;
  @override
  String get keyboardKeyChannelUp => _own.keyboardKeyChannelUp;
  @override
  String get keyboardKeyControl => _own.keyboardKeyControl;
  @override
  String get keyboardKeyDelete => _own.keyboardKeyDelete;
  @override
  String get keyboardKeyEject => _own.keyboardKeyEject;
  @override
  String get keyboardKeyEnd => _own.keyboardKeyEnd;
  @override
  String get keyboardKeyEscape => _own.keyboardKeyEscape;
  @override
  String get keyboardKeyFn => _own.keyboardKeyFn;
  @override
  String get keyboardKeyHome => _own.keyboardKeyHome;
  @override
  String get keyboardKeyInsert => _own.keyboardKeyInsert;
  @override
  String get keyboardKeyMeta => _own.keyboardKeyMeta;
  @override
  String get keyboardKeyMetaMacOs => _own.keyboardKeyMetaMacOs;
  @override
  String get keyboardKeyMetaWindows => _own.keyboardKeyMetaWindows;
  @override
  String get keyboardKeyNumLock => _own.keyboardKeyNumLock;
  @override
  String get keyboardKeyNumpad1 => _own.keyboardKeyNumpad1;
  @override
  String get keyboardKeyNumpad2 => _own.keyboardKeyNumpad2;
  @override
  String get keyboardKeyNumpad3 => _own.keyboardKeyNumpad3;
  @override
  String get keyboardKeyNumpad4 => _own.keyboardKeyNumpad4;
  @override
  String get keyboardKeyNumpad5 => _own.keyboardKeyNumpad5;
  @override
  String get keyboardKeyNumpad6 => _own.keyboardKeyNumpad6;
  @override
  String get keyboardKeyNumpad7 => _own.keyboardKeyNumpad7;
  @override
  String get keyboardKeyNumpad8 => _own.keyboardKeyNumpad8;
  @override
  String get keyboardKeyNumpad9 => _own.keyboardKeyNumpad9;
  @override
  String get keyboardKeyNumpad0 => _own.keyboardKeyNumpad0;
  @override
  String get keyboardKeyNumpadAdd => _own.keyboardKeyNumpadAdd;
  @override
  String get keyboardKeyNumpadComma => _own.keyboardKeyNumpadComma;
  @override
  String get keyboardKeyNumpadDecimal => _own.keyboardKeyNumpadDecimal;
  @override
  String get keyboardKeyNumpadDivide => _own.keyboardKeyNumpadDivide;
  @override
  String get keyboardKeyNumpadEnter => _own.keyboardKeyNumpadEnter;
  @override
  String get keyboardKeyNumpadEqual => _own.keyboardKeyNumpadEqual;
  @override
  String get keyboardKeyNumpadMultiply => _own.keyboardKeyNumpadMultiply;
  @override
  String get keyboardKeyNumpadParenLeft => _own.keyboardKeyNumpadParenLeft;
  @override
  String get keyboardKeyNumpadParenRight => _own.keyboardKeyNumpadParenRight;
  @override
  String get keyboardKeyNumpadSubtract => _own.keyboardKeyNumpadSubtract;
  @override
  String get keyboardKeyPageDown => _own.keyboardKeyPageDown;
  @override
  String get keyboardKeyPageUp => _own.keyboardKeyPageUp;
  @override
  String get keyboardKeyPower => _own.keyboardKeyPower;
  @override
  String get keyboardKeyPowerOff => _own.keyboardKeyPowerOff;
  @override
  String get keyboardKeyPrintScreen => _own.keyboardKeyPrintScreen;
  @override
  String get keyboardKeyScrollLock => _own.keyboardKeyScrollLock;
  @override
  String get keyboardKeySelect => _own.keyboardKeySelect;
  @override
  String get keyboardKeyShift => _own.keyboardKeyShift;
  @override
  String get keyboardKeySpace => _own.keyboardKeySpace;
}

extension WeekStartContext on BuildContext {
  /// The day a week starts on, as a `DateTime.weekday` number: Monday is one,
  /// Sunday is seven.
  ///
  /// This is the settled answer, whichever way it came - the person's own
  /// choice when they made one, the app's language when they did not. Anything
  /// that groups days asks it rather than working a week out for itself,
  /// because a week that means one thing to the calendar and another to the
  /// review underneath it is not a week, it is an argument.
  int get firstDayOfWeek {
    final index = MaterialLocalizations.of(this).firstDayOfWeekIndex;
    return index == 0 ? DateTime.sunday : index;
  }
}
