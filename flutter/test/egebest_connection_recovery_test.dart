import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/desktop/pages/egebest_connection_recovery.dart';

void main() {
  test('opening support resumes a stopped service without changing access settings', () {
    final original = {'stop-service':'Y', 'verification-method':'use-temporary-password',
      'approve-mode':'password', 'enable-keyboard':'Y', 'egebest-device-token':'opaque-fixture'};
    final result = jsonDecode(resumedCustomerOptions(jsonEncode(original), synced:true)!);
    expect(result, {...original, 'stop-service':'N'});
    expect(original['stop-service'], 'Y');
  });
  test('unsynchronized and already enabled configurations are not written', () {
    expect(resumedCustomerOptions('{"stop-service":"Y"}', synced:false), isNull);
    expect(resumedCustomerOptions('{"stop-service":"N"}', synced:true), isNull);
    expect(resumedCustomerOptions('{}', synced:true), isNull);
  });
}
