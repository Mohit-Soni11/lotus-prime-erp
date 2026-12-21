import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/data/realtime_store.dart';
import 'company_sync_scenarios.dart';

class _MemoryCloud implements RealtimeStore {
  _MemoryCloud(this.uid);
  @override
  final String uid;
  SyncHead? head;
  final _files = <String, List<int>>{};
  @override
  Future<RemoteVersion> current() async =>
      (head: head, tag: '${head?.revision ?? 0}');
  @override
  Future<void> commit(String tag, SyncHead next) async {
    if (tag != '${head?.revision ?? 0}' || !_files.containsKey(next.copy)) {
      throw const SyncFailure('Conflict');
    }
    head = next;
  }

  @override
  Future<void> upload(String copy, File source) async {
    _files[copy] = await source.readAsBytes();
  }

  @override
  Future<void> download(SyncHead head, File target) async {
    await target.writeAsBytes(_files[head.copy]!);
  }

  @override
  Future<void> discard(String id) async {
    if (head?.copy == id) throw const SyncFailure('Copy in use');
    _files.remove(id);
  }

  @override
  void close() {}
}

void main() => syncScenarios(_MemoryCloud.new);
