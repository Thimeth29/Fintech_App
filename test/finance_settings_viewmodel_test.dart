import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/models/finance_settings_model.dart';
import 'package:my_app/services/finance_data_services.dart';
import 'package:my_app/viewmodels/finance_settings_viewmodel.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class _MissingTableService extends FinanceSettingsService {
  @override
  Future<FinanceSettings?> save(
    String userId, {
    double? monthlyIncome,
    int? incomeDay,
  }) async {
    throw const PostgrestException(
      message: 'Could not find the finance_settings table.',
      code: 'PGRST205',
    );
  }
}

void main() {
  test('explains how to fix a missing finance settings table', () async {
    final vm = FinanceSettingsViewModel(service: _MissingTableService())
      ..seedForTest(userId: 'test-user');

    expect(await vm.save(monthlyIncome: 25000), isFalse);
    expect(vm.errorMessage, contains('finance_settings table is missing'));
    expect(vm.errorMessage, contains('supabase_schema.sql'));
  });
}
