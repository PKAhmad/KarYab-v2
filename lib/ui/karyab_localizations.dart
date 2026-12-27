import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../services/official_letter_strings.dart';

/// Phase 34: framework localisation gaps for Pashto/Urdu.
///
/// Flutter's bundled Pashto Material localisation leaves
/// datePickerHelpText untranslated ("SELECT DATE") and intl's ps/ur
/// date symbols carry English narrow weekday letters (S M T W T F S),
/// so the date picker header and weekday row stayed English in a
/// Pashto UI (emulator re-test 2026-12-27). This delegate wraps the
/// global Material localisations and overrides only those two
/// getters; everything else forwards to the framework values.
///
/// Weekday labels are authored short forms of the intl short weekday
/// names (ps: يونۍ دونۍ درېنۍ څلرنۍ پينځنۍ جمعه اونۍ; ur: اتوار پیر
/// منگل بدھ جمعرات جمعہ ہفتہ), Sunday first, disambiguated where a
/// single letter would repeat. CEO proofread owed.
class KaryabMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const KaryabMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      GlobalMaterialLocalizations.delegate.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    // .then on the global delegate's SynchronousFuture stays
    // synchronous, so the first frame is not blank while waiting.
    return GlobalMaterialLocalizations.delegate.load(locale).then(
      (inner) => _KaryabMaterialLocalizations(inner, locale.languageCode),
    );
  }

  @override
  bool shouldReload(KaryabMaterialLocalizationsDelegate old) => false;
}

class _KaryabMaterialLocalizations implements MaterialLocalizations {
  final MaterialLocalizations _inner;
  final String _language;

  _KaryabMaterialLocalizations(this._inner, this._language);

  @override
  String get datePickerHelpText =>
      OfficialLetterStrings.selectDate(_language);

  @override
  List<String> get narrowWeekdays {
    switch (_language) {
      case 'ps':
        return const ['ی', 'دو', 'در', 'څ', 'پ', 'ج', 'او'];
      case 'ur':
        return const ['ات', 'پی', 'من', 'بد', 'جمر', 'جمع', 'ہف'];
      default:
        return _inner.narrowWeekdays;
    }
  }

  /// Forward every other member to the framework localisations.
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.isGetter) {
      return _forwardGetter(invocation.memberName);
    }
    if (invocation.isMethod) {
      return _forwardMethod(invocation);
    }
    return super.noSuchMethod(invocation);
  }

  dynamic _forwardGetter(Symbol name) {
    // Reflective forwarding is not available in Flutter; the members
    // the date picker and dialogs actually read are listed here.
    switch (name) {
      case #firstDayOfWeekIndex:
        return _inner.firstDayOfWeekIndex;
      case #dateHelpText:
        return _inner.dateHelpText;
      case #dateOutOfRangeLabel:
        return _inner.dateOutOfRangeLabel;
      case #cancelButtonLabel:
        return _inner.cancelButtonLabel;
      case #okButtonLabel:
        return _inner.okButtonLabel;
      case #saveButtonLabel:
        return _inner.saveButtonLabel;
      case #inputDateModeButtonLabel:
        return _inner.inputDateModeButtonLabel;
      case #calendarModeButtonLabel:
        return _inner.calendarModeButtonLabel;
      case #datePickerHelpText:
        return datePickerHelpText;
      case #narrowWeekdays:
        return narrowWeekdays;
      case #scriptCategory:
        return _inner.scriptCategory;
      case #timeOfDayFormat:
        return _inner.timeOfDayFormat;
      case #modalBarrierDismissLabel:
        return _inner.modalBarrierDismissLabel;
      case #backButtonTooltip:
        return _inner.backButtonTooltip;
      case #closeButtonTooltip:
        return _inner.closeButtonTooltip;
      case #deleteButtonTooltip:
        return _inner.deleteButtonTooltip;
      case #searchFieldLabel:
        return _inner.searchFieldLabel;
      case #showMenuTooltip:
        return _inner.showMenuTooltip;
      case #pageRowsInfoTitle:
        return _inner.pageRowsInfoTitle;
      case #rowsPerPageTitle:
        return _inner.rowsPerPageTitle;
      case #tabLabel:
        return _inner.tabLabel;
      case #selectedRowCountTitle:
        return _inner.selectedRowCountTitle;
      case #copyButtonLabel:
        return _inner.copyButtonLabel;
      case #cutButtonLabel:
        return _inner.cutButtonLabel;
      case #pasteButtonLabel:
        return _inner.pasteButtonLabel;
      case #selectAllButtonLabel:
        return _inner.selectAllButtonLabel;
      case #lookUpButtonLabel:
        return _inner.lookUpButtonLabel;
      case #searchWebButtonLabel:
        return _inner.searchWebButtonLabel;
      case #shareButtonLabel:
        return _inner.shareButtonLabel;
      case #licensesPageTitle:
        return _inner.licensesPageTitle;
      case #licensesPackageDetailText:
        return _inner.licensesPackageDetailText;
      case #nextMonthTooltip:
        return _inner.nextMonthTooltip;
      case #previousMonthTooltip:
        return _inner.previousMonthTooltip;
      case #nextPageTooltip:
        return _inner.nextPageTooltip;
      case #previousPageTooltip:
        return _inner.previousPageTooltip;
      case #firstPageTooltip:
        return _inner.firstPageTooltip;
      case #lastPageTooltip:
        return _inner.lastPageTooltip;
      case #openAppDrawerTooltip:
        return _inner.openAppDrawerTooltip;
      case #drawerLabel:
        return _inner.drawerLabel;
      case #popupMenuLabel:
        return _inner.popupMenuLabel;
      case #dialogLabel:
        return _inner.dialogLabel;
      case #alertDialogLabel:
        return _inner.alertDialogLabel;
      case #signedInLabel:
        return _inner.signedInLabel;
      case #hideAccountsLabel:
        return _inner.hideAccountsLabel;
      case #showAccountsLabel:
        return _inner.showAccountsLabel;
      case #anteMeridiemAbbreviation:
        return _inner.anteMeridiemAbbreviation;
      case #postMeridiemAbbreviation:
        return _inner.postMeridiemAbbreviation;
      case #timePickerHourLabel:
        return _inner.timePickerHourLabel;
      case #timePickerMinuteLabel:
        return _inner.timePickerMinuteLabel;
      case #timePickerInputHelpText:
        return _inner.timePickerInputHelpText;
      case #inputTimeModeButtonLabel:
        return _inner.inputTimeModeButtonLabel;
      case #invalidTimeLabel:
        return _inner.invalidTimeLabel;
      case #moreButtonTooltip:
        return _inner.moreButtonTooltip;
      case #refreshIndicatorSemanticLabel:
        return _inner.refreshIndicatorSemanticLabel;
      case #remainingTextFieldCharacterCount:
        return _inner.remainingTextFieldCharacterCount;
      case #expansionTileExpandedHint:
        return _inner.expansionTileExpandedHint;
      case #expansionTileCollapsedHint:
        return _inner.expansionTileCollapsedHint;
      case #expandedIconTapHint:
        return _inner.expandedIconTapHint;
      case #scrimLabel:
        return _inner.scrimLabel;
      case #scrimOnTapHint:
        return _inner.scrimOnTapHint;
      case #currentDateLabel:
        return _inner.currentDateLabel;
      case #selectedDateLabel:
        return _inner.selectedDateLabel;
      case #dateSeparator:
        return _inner.dateSeparator;
      case #dateRangePickerHelpText:
        return _inner.dateRangePickerHelpText;
      case #dateRangeStartLabel:
        return _inner.dateRangeStartLabel;
      case #dateRangeEndLabel:
        return _inner.dateRangeEndLabel;
      case #invalidDateFormatLabel:
        return _inner.invalidDateFormatLabel;
      case #invalidDateRangeLabel:
        return _inner.invalidDateRangeLabel;
      case #dateInputLabel:
        return _inner.dateInputLabel;
      case #selectYearSemanticsLabel:
        return _inner.selectYearSemanticsLabel;
      case #unspecifiedDate:
        return _inner.unspecifiedDate;
      case #unspecifiedDateRange:
        return _inner.unspecifiedDateRange;
      case #continueButtonLabel:
        return _inner.continueButtonLabel;
      case #clearButtonTooltip:
        return _inner.clearButtonTooltip;
      case #bottomSheetLabel:
        return _inner.bottomSheetLabel;
      case #timePickerDialHelpText:
        return _inner.timePickerDialHelpText;
      case #timePickerHourModeAnnouncement:
        return _inner.timePickerHourModeAnnouncement;
      case #timePickerMinuteModeAnnouncement:
        return _inner.timePickerMinuteModeAnnouncement;
      case #aboutListTileTitle:
        return _inner.aboutListTileTitle;
      case #viewLicensesButtonLabel:
        return _inner.viewLicensesButtonLabel;
      case #scanTextButtonLabel:
        return _inner.scanTextButtonLabel;
      case #menuBarMenuLabel:
        return _inner.menuBarMenuLabel;
      case #menuDismissLabel:
        return _inner.menuDismissLabel;
      case #expansionTileExpandedTapHint:
        return _inner.expansionTileExpandedTapHint;
      case #expansionTileCollapsedTapHint:
        return _inner.expansionTileCollapsedTapHint;
      default:
        throw NoSuchMethodError.withInvocation(this, invocationFor(name));
    }
  }

  Invocation invocationFor(Symbol name) => Invocation.getter(name);

  dynamic _forwardMethod(Invocation invocation) {
    final args = invocation.positionalArguments;
    final named = invocation.namedArguments;
    switch (invocation.memberName) {
      case #formatYear:
        return _inner.formatYear(args[0] as DateTime);
      case #formatShortDate:
        return _inner.formatShortDate(args[0] as DateTime);
      case #formatMediumDate:
        return _inner.formatMediumDate(args[0] as DateTime);
      case #formatFullDate:
        return _inner.formatFullDate(args[0] as DateTime);
      case #formatMonthYear:
        return _inner.formatMonthYear(args[0] as DateTime);
      case #formatShortMonthDay:
        return _inner.formatShortMonthDay(args[0] as DateTime);
      case #formatDecimal:
        return _inner.formatDecimal(args[0] as int);
      case #formatTimeOfDay:
        return _inner.formatTimeOfDay(
          args[0] as TimeOfDay,
          alwaysUse24HourFormat:
              named[#alwaysUse24HourFormat] as bool? ?? false,
        );
      case #parseCompactDate:
        return _inner.parseCompactDate(args[0] as String?);
      case #formatCompactDate:
        return _inner.formatCompactDate(args[0] as DateTime);
      case #formatHour:
        return _inner.formatHour(
          args[0] as TimeOfDay,
          alwaysUse24HourFormat:
              named[#alwaysUse24HourFormat] as bool? ?? false,
        );
      case #formatMinute:
        return _inner.formatMinute(args[0] as TimeOfDay);
      case #remainingTextFieldCharacterCount:
        return _inner.remainingTextFieldCharacterCount(args[0] as int);
      case #selectedRowCountTitle:
        return _inner.selectedRowCountTitle(args[0] as int);
      case #pageRowsInfoTitle:
        return _inner.pageRowsInfoTitle(
          args[0] as int,
          args[1] as int,
          args[2] as int,
          args[3] as bool,
        );
      case #tabLabel:
        return _inner.tabLabel(
          tabIndex: named[#tabIndex] as int,
          tabCount: named[#tabCount] as int,
        );
      case #licensesPackageDetailText:
        return _inner.licensesPackageDetailText(args[0] as int);
      default:
        throw NoSuchMethodError.withInvocation(this, invocation);
    }
  }
}
