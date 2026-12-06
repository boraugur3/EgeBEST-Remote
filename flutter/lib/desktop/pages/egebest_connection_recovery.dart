import 'dart:convert';

/// Only resume a customer's existing service after its options have synced.
/// Preserve password, technician authorization and permission settings exactly.
String? resumedCustomerOptions(String raw, {required bool synced}) {
  if (!synced) return null;
  final options = Map<String, String>.from(jsonDecode(raw) as Map);
  if (options['stop-service'] != 'Y') return null;
  options['stop-service'] = 'N';
  return jsonEncode(options);
}
