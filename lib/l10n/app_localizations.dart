import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_en.dart';
import 'app_hi.dart';
import 'app_mr.dart';

// ── Supported languages ───────────────────────────────────────────────────────

enum AppLanguage {
  english('en', 'English', 'English'),
  hindi('hi', 'हिंदी', 'Hindi'),
  marathi('mr', 'मराठी', 'Marathi');

  const AppLanguage(this.code, this.nativeName, this.englishName);
  final String code;
  final String nativeName;
  final String englishName;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String code) => AppLanguage.values.firstWhere(
    (l) => l.code == code,
    orElse: () => AppLanguage.english,
  );
}

// ── Riverpod provider ─────────────────────────────────────────────────────────

const _kLangKey = 'app_language';

class LanguageNotifier extends StateNotifier<AppLanguage> {
  LanguageNotifier(AppLanguage initial) : super(initial);

  Future<void> setLanguage(AppLanguage lang) async {
    state = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang.code);
  }

  static Future<AppLanguage> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLangKey) ?? 'en';
    return AppLanguage.fromCode(code);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, AppLanguage>(
  (ref) => LanguageNotifier(AppLanguage.english),
);

// ── Translations ──────────────────────────────────────────────────────────────

class AppLocalizations {
  final AppLanguage language;
  const AppLocalizations(this.language);

  Map<String, String> get _strings {
    switch (language) {
      case AppLanguage.hindi:
        return appHi;
      case AppLanguage.marathi:
        return appMr;
      case AppLanguage.english:
        return appEn;
    }
  }

  String t(String key) => _strings[key] ?? appEn[key] ?? key;

  // ── Getters ───────────────────────────────────────────────────────────────
  String get appName => t('app_name');
  String get appTagline => t('app_tagline');
  String get signIn => t('sign_in');
  String get signUp => t('sign_up');
  String get email => t('email');
  String get password => t('password');
  String get fullName => t('full_name');
  String get age => t('age');
  String get gender => t('gender');
  String get createAccount => t('create_account');
  String get continueGoogle => t('continue_google');
  String get dashboard => t('dashboard');
  String get history => t('history');
  String get myProfile => t('my_profile');
  String get editProfile => t('edit_profile');
  String get myHealthInfo => t('my_health_info');
  String get bloodGroup => t('blood_group');
  String get height => t('height');
  String get knownConditions => t('known_conditions');
  String get knownAllergies => t('known_allergies');
  String get addCondition => t('add_condition');
  String get addAllergy => t('add_allergy');
  String get settings => t('settings');
  String get notifications => t('notifications');
  String get langLabel => t('language');
  String get darkMode => t('dark_mode');
  String get shareData => t('share_data');
  String get privacyPolicy => t('privacy_policy');
  String get aboutApp => t('about_app');
  String get logout => t('logout');
  String get logOut => t('log_out');
  String get logOutConfirm => t('log_out_confirm');
  String get cancel => t('cancel');
  String get saveChanges => t('save_changes');
  String get continueBtn => t('continue_btn');
  String get fillNameAge => t('fill_name_age');
  String get describeSymptoms => t('describe_symptoms');
  String get commonSymptoms => t('common_symptoms');
  String get clearAll => t('clear_all');
  String get analyzeSymptoms => t('analyze_symptoms');
  String get assessmentResult => t('assessment_result');
  String get disclaimer => t('disclaimer');
  String get male => t('male');
  String get female => t('female');
  String get other => t('other');
  String get seeAll => t('see_all');
  String get noAssessments => t('no_assessments');
  String get recentAssessments => t('recent_assessments');
  String get totalChecks => t('total_checks');
  String get thisMonth => t('this_month');
  String get highRisk => t('high_risk');
  String get startAssessment => t('start_assessment');
  String get bodyMap => t('body_map');
  String get symptoms => t('symptoms');
  String get setUpProfile => t('set_up_profile');
  String get tellUs => t('tell_us');
  String get tellUsSub => t('tell_us_sub');
  String hi(String name) => '${t('hi')}, $name';
}

// ── Convenience extension on WidgetRef ───────────────────────────────────────

extension LocalizationsRef on WidgetRef {
  AppLocalizations get l => AppLocalizations(watch(languageProvider));
}

extension LocalizationsConsumerRef on ConsumerState {
  AppLocalizations get l => AppLocalizations(ref.watch(languageProvider));
}
