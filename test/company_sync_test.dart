import 'package:flutter_test/flutter_test.dart';
import 'company_sync_scenarios.dart';
import 'support/test_memory_cloud.dart';

void main() {
  final accounts = <String, TestMemoryCloud>{};
  setUp(accounts.clear);
  syncScenarios((uid) => accounts.putIfAbsent(uid, () => TestMemoryCloud(uid)));
}
