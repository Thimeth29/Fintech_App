import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../models/finance_settings_model.dart';
import '../services/finance_data_services.dart';

class FinanceSettingsViewModel extends ChangeNotifier {
  FinanceSettingsViewModel({FinanceSettingsService? service})
      : _service = service ?? FinanceSettingsService();

  final FinanceSettingsService _service;

  String? _userId;
  bool isLoading = false;
  String? errorMessage;
  FinanceSettings settings = const FinanceSettings();

  bool get isLoggedIn => (_userId ?? '').isNotEmpty;

  @visibleForTesting
  void seedForTest({required String userId, FinanceSettings settings = const FinanceSettings()}) {
    _userId = userId;
    this.settings = settings;
    notifyListeners();
  }

  Future<void> load(String userId) async {
    _userId = userId;
    if (userId.isEmpty) return;
    isLoading = true;
    notifyListeners();
    try {
      settings = await _service.fetch(userId) ?? const FinanceSettings();
      errorMessage = null;
    } catch (_) {
      errorMessage = 'Could not load income settings.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save({double? monthlyIncome, int? incomeDay}) async {
    if (!isLoggedIn) {
      errorMessage = 'Sign in before saving income settings.';
      notifyListeners();
      return false;
    }
    try {
      settings = await _service.save(_userId!, monthlyIncome: monthlyIncome, incomeDay: incomeDay) ??
          settings;
      errorMessage = null;
      notifyListeners();
      return true;
    } catch (error) {
      errorMessage = _saveError(error);
      notifyListeners();
      return false;
    }
  }

  String _saveError(Object error) {
    if (error is PostgrestException) {
      return switch (error.code) {
        'PGRST205' ||
        '42P01' =>
          'The finance_settings table is missing. Run supabase_schema.sql on the Supabase project configured in the app.',
        'PGRST204' ||
        '42P10' =>
          'The finance_settings schema is outdated. Re-run supabase_schema.sql on the Supabase project configured in the app.',
        '42501' =>
          'Supabase blocked this save. Check the finance_settings INSERT and UPDATE row-level security policies.',
        '23503' =>
          'This account has no matching profile row. Check the Supabase profile trigger and try signing in again.',
        _ => 'Supabase error ${error.code ?? 'unknown'}: ${error.message}',
      };
    }
    if (error is StateError) return error.message.toString();
    return 'Could not save income settings (${error.runtimeType}). Check your connection and sign-in.';
  }
}
