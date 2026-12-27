import 'package:uuid/uuid.dart';
import '../../settings/backup_restore/data/backup_file_safety.dart';
import '../data/company_snapshot.dart';
import '../data/realtime_store.dart';
import '../data/sync_binding.dart';
import '../data/sync_drive.dart';

enum OpenCompany { local, active, restart }

/// A single cloud writer publishes. Never merge divergent local histories.
class CompanySync {
  CompanySync(this.local, this.bindings, {DateTime Function()? clock})
      : clock = clock ?? DateTime.now;
  final DateTime Function() clock;
  int get _now => clock().millisecondsSinceEpoch;
  int get _deadline => _now + SyncHead.grant.inMilliseconds;
  final CompanySnapshot local;
  final BindingStore bindings;
  static const _conflict = SyncFailure(
      'This PC has a different business history. Sync stopped to protect local records.');
  static const _needsLogin =
      SyncFailure('Sign in online to confirm which PC can bill.');

  Future<bool> offlineAllowed(String uid) async {
    final binding = await bindings.read();
    return binding == null ||
        (binding.uid == uid && binding.access == BillingAccess.active);
  }

  Future<SyncBinding?> _read(String uid) async {
    final binding = await bindings.read();
    if (binding != null && binding.uid != uid) throw _conflict;
    return binding;
  }

  Future<void> _accept(
      RealtimeStore remote, RemoteVersion version, SyncBinding state,
      {Duration? reserve}) async {
    var head = version.head!;
    if (head.until < _now + const Duration(minutes: 6).inMilliseconds ||
        reserve != null) {
      head = head.claim(state.device,
          deadline: _now + (reserve ?? SyncHead.grant).inMilliseconds);
      await remote.commit(version.tag, head);
    }
    final cutoff = head.until - SyncHead.safety.inMilliseconds;
    if (state.allowedAt(_now) &&
        state.revision == head.revision &&
        state.operation == head.copy &&
        state.until == cutoff) {
      return;
    }
    await bindings.save(state.change(BillingAccess.active, head.revision,
        until: cutoff, grantedAt: _now, operation: head.copy));
  }

  Future<void> renew(RealtimeStore remote,
      {Duration? reserve, SyncDrive? drive}) async {
    final state = await _read(remote.uid);
    if (state == null || state.access != BillingAccess.active) {
      throw _needsLogin;
    }
    final version = await remote.current();
    final head = version.head;
    if (head == null || head.frozen || head.writer != state.device) {
      await bindings.save(state.change(BillingAccess.revoked, state.revision));
      throw const BillingRevoked();
    }
    if (head.revision != state.revision && head.copy != state.operation) {
      throw _conflict;
    }
    await _accept(remote, version, state, reserve: reserve);
    if (drive != null) await _retryCleanup(remote, drive, head);
  }

  Future<RecoveryRequired> freeze(RealtimeStore remote, String tag) async {
    final version = await remote.current();
    final head = version.head;
    if (head == null ||
        version.tag != tag ||
        head.writer == SyncHead.released ||
        head.frozen) {
      throw _conflict;
    }
    await remote.commit(version.tag, head.freeze());
    final updated = await remote.current();
    if (updated.head?.frozen != true || updated.head?.copy != head.copy) {
      throw _conflict;
    }
    return RecoveryRequired(updated.head!, updated.tag);
  }

  Future<OpenCompany> open(RealtimeStore remote,
      {required bool fresh, String? recoverTag, SyncDrive? drive}) async {
    // A reinstall can leave a previous owner's billing grant in Windows.
    // Never use it as authority for a new workspace or discard it on cancel.
    var stored = await bindings.read();
    if (stored != null && stored.uid != remote.uid) {
      if (!fresh) throw _conflict;
      await local.requireVacantForRecovery();
      stored = null;
    }
    final version = await remote.current();
    final head = version.head;
    if (head == null) {
      if (stored != null && stored.revision != 0) {
        if (!fresh) throw _conflict;
        await local.requireVacantForRecovery();
      }
      return OpenCompany.local;
    }
    if (!fresh && stored == null) throw _conflict;
    if (stored != null && head.revision < stored.revision) throw _conflict;
    // A surviving Windows vault is not proof that the business files survived.
    // Require a new owner claim unless resuming an interrupted download.
    final state =
        fresh && stored?.access != BillingAccess.receiving ? null : stored;
    final recovery = head.frozen ||
        (head.writer != SyncHead.released && head.writer != state?.device);
    if (recovery) {
      if (state?.access == BillingAccess.active ||
          state?.access == BillingAccess.revoked) {
        await bindings
            .save(state!.change(BillingAccess.revoked, state.revision));
        throw const BillingRevoked();
      }
      if (recoverTag == null ||
          recoverTag != version.tag ||
          _now < head.until) {
        throw RecoveryRequired(head, version.tag);
      }
    } else if (recoverTag != null &&
        (recoverTag != version.tag ||
            !DriveReference.matches(head.chain.first) ||
            (head.writer != SyncHead.released &&
                state?.access != BillingAccess.receiving))) {
      throw _conflict;
    }
    if (!recovery && state != null && head.writer == state.device) {
      if (state.access == BillingAccess.active && !fresh) {
        if (state.revision != head.revision && state.operation != head.copy) {
          throw _conflict;
        }
        if (state.operation != null && state.operation != head.copy) {
          if (!head.parents.any((part) => part.copy == state.operation)) {
            await _retire(remote, drive, {state.operation!});
          }
        }
        await _accept(remote, version, state);
        return OpenCompany.active;
      }
      if (state.access == BillingAccess.releasing && !fresh) {
        // A lost response may still complete. Fence that outstanding release
        // with a conditional write before allowing this PC to bill again.
        if (head.copy == state.operation &&
            head.revision == state.revision + 1) {
          await _accept(remote, version, state);
          return OpenCompany.active;
        }
        if (head.revision != state.revision) throw _conflict;
        // Replace the old ETag before login finishes. Drive linking requires
        // an active owner session and can resume on the next background tick.
        final remaining = head.until - _now;
        await _accept(remote, version, state,
            reserve: remaining > SyncHead.grant.inMilliseconds
                ? Duration(milliseconds: remaining)
                : SyncHead.grant);
        if (state.operation != null &&
            !head.chain.any((part) => part.copy == state.operation)) {
          await _retire(remote, drive, {state.operation!});
        }
        return OpenCompany.active;
      }
      if (state.access == BillingAccess.receiving &&
          !fresh &&
          await local.applied(state.operation)) {
        await _accept(remote, version, state);
        return OpenCompany.active;
      }
    }
    if (state?.access == BillingAccess.active ||
        state?.access == BillingAccess.revoked) {
      throw _conflict;
    }
    if (await local.restore.pending.exists()) return OpenCompany.restart;
    if (!recovery &&
        DriveReference.matches(head.chain.first) &&
        recoverTag == null) {
      throw DriveRestoreRequired(head, version.tag);
    }
    final device = state ?? SyncBinding.first(remote.uid);
    final scratch = await local.scratch();
    try {
      final incoming =
          await local.archive.receive(remote, head, scratch, drive: drive);
      final review =
          await local.inspect(incoming.file, incoming.head, remote.uid, fresh);
      if (!fresh && !review.current.matchesFingerprint(state?.fingerprint)) {
        throw _conflict;
      }
      final claim = head.writer == SyncHead.released || recovery
          ? head.claim(recovery ? const Uuid().v4() : device.device,
              deadline: _deadline)
          : head;
      final operation = const Uuid().v4();
      await bindings.save(SyncBinding(
          remote.uid, claim.writer, BillingAccess.receiving, head.revision,
          operation: operation, fingerprint: state?.fingerprint));
      if (claim != head) await remote.commit(version.tag, claim);
      await local.stage(incoming.file, incoming.head, review, fresh, operation);
      return OpenCompany.restart;
    } finally {
      await deleteBackupEntity(scratch.path);
    }
  }

  Future<void> publish(RealtimeStore remote,
      {SyncDrive? drive,
      bool enable = false,
      bool release = false,
      String? verifiedContent,
      bool approveRestore = false}) async {
    final state = await _read(remote.uid);
    final version = await remote.current();
    final head = version.head;
    final review = await local.needsReview();
    if (review && head != null && (!approveRestore || release)) {
      throw const SyncFailure(
          'Review the restored records before replacing your cloud copy.');
    }
    if (head == null) {
      if (!enable || release || (state != null && state.revision != 0)) {
        throw _needsLogin;
      }
    } else {
      if (head.writer != state?.device || head.frozen) {
        if (state != null && state.access == BillingAccess.active) {
          await bindings
              .save(state.change(BillingAccess.revoked, state.revision));
        }
        throw const BillingRevoked();
      }
      if (state == null ||
          state.access != BillingAccess.active ||
          (head.revision != state.revision && state.operation != head.copy)) {
        throw _conflict;
      }
    }
    await _publish(remote, version, state ?? SyncBinding.first(remote.uid),
        release, drive, verifiedContent);
    if (review) await local.acknowledgeReview();
  }

  Future<void> _publish(
      RealtimeStore remote,
      RemoteVersion version,
      SyncBinding state,
      bool release,
      SyncDrive? drive,
      String? verifiedContent) async {
    if (await local.restore.pending.exists()) {
      throw const SyncFailure('Finish the pending restore before syncing.');
    }
    final scratch = await local.scratch();
    final previous = version.head;
    final revision = previous?.revision ?? 0;
    try {
      final linked =
          previous != null && DriveReference.matches(previous.chain.first);
      if (linked && drive == null) {
        throw const SyncFailure(
            'Reconnect Google Drive to continue company sync.');
      }
      // Never append to a chain whose Drive checkpoint has disappeared.
      final rebuild = linked && !await drive!.available(previous);
      final saved = await local.capture(scratch, remote.uid, revision + 1,
          release ? SyncHead.released : state.device,
          previous: rebuild ? null : previous,
          lightweight: drive != null,
          verifiedContent: drive == null || release ? null : verifiedContent);
      if (saved == null) {
        await _accept(remote, version, state);
        if (drive != null) await _retryCleanup(remote, drive, previous!);
        return;
      }
      var next = saved.head;
      final abandoned = state.operation;
      if (abandoned != null &&
          previous?.chain.any((part) => part.copy == abandoned) != true &&
          state.access == BillingAccess.active) {
        await _retire(remote, drive, {abandoned});
      }
      // Persist upload identity before sending bytes. A retry can reconcile
      // an acknowledged version even if the first HTTP response was lost.
      await bindings.save(state.change(BillingAccess.active, revision,
          operation: next.copy, fingerprint: state.fingerprint));
      var payload = saved.file;
      if (saved.external) {
        final reference = await DriveReference.upload(drive!, next, payload);
        next = reference.head;
        payload = reference.file;
      }
      await remote.upload(next.copy, payload);
      // The ordinary rolling Drive file may change at the next backup.
      // Verify a separate immutable checkpoint before switching the live head.
      if (release ||
          (saved.external && next.parents.isEmpty && previous != null)) {
        final verified =
            await local.archive.receive(remote, next, scratch, drive: drive);
        await local.inspect(verified.file, verified.head, remote.uid, false);
      }
      if (release) {
        if (await local.fingerprint() != saved.fingerprint) {
          throw const SyncFailure(
              'Data changed during transfer. Keep this PC active and try again.');
        }
        await bindings.save(state.change(BillingAccess.releasing, revision,
            operation: next.copy, fingerprint: saved.fingerprint));
      }
      next = next.published(
          _now,
          previous != null && previous.until > _deadline
              ? previous.until
              : _deadline);
      final replacing = previous != null && next.parents.isEmpty;
      if (replacing && drive != null) {
        // Write intent before the conditional commit. If the response is lost,
        // a later authenticated read still protects every live layer.
        final pending = await local.pendingCleanup(remote.uid);
        for (final layer in previous.chain) {
          pending[layer.copy] = DriveReference.matches(layer);
        }
        await local.saveCleanup(remote.uid, pending);
      }
      await remote.commit(version.tag, next);
      await bindings.save(state.change(
          release ? BillingAccess.released : BillingAccess.active,
          next.revision,
          until: next.until - SyncHead.safety.inMilliseconds,
          grantedAt: _now,
          operation: next.copy,
          fingerprint: release ? saved.fingerprint : null));
      await local.archive.remember(scratch);
      if (drive != null) {
        await _retryCleanup(remote, drive, next);
      } else if (replacing) {
        await _retire(
            remote, null, previous.chain.map((layer) => layer.copy).toSet());
      }
    } finally {
      await deleteBackupEntity(scratch.path);
    }
  }

  Future<void> _retryCleanup(
      RealtimeStore remote, SyncDrive drive, SyncHead current) async {
    try {
      final pending = await local.pendingCleanup(remote.uid);
      if (pending.isEmpty) return;
      final protected = current.chain.map((part) => part.copy).toSet();
      final available = pending.keys.toSet().difference(protected);
      if (available.isEmpty) return;
      final removed = await _retire(remote, drive, available,
          live: available.where((id) => pending[id] == true).toSet());
      if (removed.isNotEmpty) {
        pending.removeWhere((id, _) => removed.contains(id));
        await local.saveCleanup(remote.uid, pending);
      }
    } on Exception {
      // The active version is already committed. Retry on the next online tick.
    }
  }

  Future<Set<String>> _retire(
      RealtimeStore remote, SyncDrive? drive, Set<String> copies,
      {Set<String>? live}) async {
    final retired = <String>{};
    for (final copy in copies) {
      try {
        await remote.discard(copy);
        retired.add(copy);
      } on SyncFailure {
        // The server refuses to discard any part still in the current chain.
      }
    }
    try {
      final external = live == null ? retired : retired.intersection(live);
      if (external.isNotEmpty) await drive?.retire(external);
    } on SyncFailure {
      if (live == null) return {};
      retired.removeAll(live);
    }
    return retired;
  }
}
