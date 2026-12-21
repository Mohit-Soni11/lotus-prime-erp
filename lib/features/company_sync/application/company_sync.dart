import 'package:uuid/uuid.dart';
import '../../settings/backup_restore/data/backup_file_safety.dart';
import '../data/company_snapshot.dart';
import '../data/realtime_store.dart';
import '../data/sync_binding.dart';

enum OpenCompany { local, active, restart }

/// Billing remains exclusive until release or the end of a verified grant.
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
    return binding == null || (binding.uid == uid && binding.allowedAt(_now));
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

  Future<void> renew(RealtimeStore remote, {Duration? reserve}) async {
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
      {required bool fresh, String? recoverTag}) async {
    final stored = await _read(remote.uid);
    final version = await remote.current();
    final head = version.head;
    if (head == null) {
      if (stored != null && stored.revision != 0) throw _conflict;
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
    } else if (recoverTag != null) {
      throw _conflict;
    }
    if (!recovery && state != null && head.writer == state.device) {
      if (state.access == BillingAccess.active && !fresh) {
        if (state.revision != head.revision && state.operation != head.copy) {
          throw _conflict;
        }
        if (state.operation != null && state.operation != head.copy) {
          await _discard(remote, state.operation!);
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
        await _publish(remote, version, state, false);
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
    final device = state ?? SyncBinding.first(remote.uid);
    final scratch = await local.scratch();
    try {
      final incoming = await local.archive.receive(remote, head, scratch);
      final review =
          await local.inspect(incoming.file, incoming.head, remote.uid, fresh);
      if (!fresh && state?.fingerprint != review.current.fingerprint) {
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
      {bool enable = false,
      bool release = false,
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
    await _publish(
        remote, version, state ?? SyncBinding.first(remote.uid), release);
    if (review) await local.acknowledgeReview();
  }

  Future<void> _publish(RealtimeStore remote, RemoteVersion version,
      SyncBinding state, bool release) async {
    if (await local.restore.pending.exists()) {
      throw const SyncFailure('Finish the pending restore before syncing.');
    }
    final scratch = await local.scratch();
    final previous = version.head;
    final revision = previous?.revision ?? 0;
    try {
      final saved = await local.capture(scratch, remote.uid, revision + 1,
          release ? SyncHead.released : state.device,
          previous: previous);
      if (saved == null) {
        // A pending release must be fenced even if no business bytes changed.
        if (state.access == BillingAccess.releasing) {
          final renewed = previous!.claim(state.device, deadline: _deadline);
          await remote.commit(version.tag, renewed);
          await bindings.save(state.change(
              BillingAccess.active, renewed.revision,
              until: renewed.until - SyncHead.safety.inMilliseconds,
              grantedAt: _now,
              operation: renewed.copy));
        } else {
          await _accept(remote, version, state);
        }
        return;
      }
      var next = saved.head;
      final abandoned = state.operation;
      if (abandoned != null &&
          abandoned != previous?.copy &&
          state.access == BillingAccess.active) {
        await _discard(remote, abandoned);
      }
      // Persist upload identity before sending bytes. A retry can reconcile
      // an acknowledged version even if the first HTTP response was lost.
      final access = state.access == BillingAccess.releasing
          ? BillingAccess.releasing
          : BillingAccess.active;
      await bindings.save(state.change(access, revision,
          operation: next.copy, fingerprint: state.fingerprint));
      await remote.upload(next.copy, saved.file);
      if (release) {
        final verified = await local.archive.receive(remote, next, scratch);
        await local.inspect(verified.file, verified.head, remote.uid, false);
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
      await remote.commit(version.tag, next);
      await bindings.save(state.change(
          release ? BillingAccess.released : BillingAccess.active,
          next.revision,
          until: next.until - SyncHead.safety.inMilliseconds,
          grantedAt: _now,
          operation: next.copy,
          fingerprint: release ? saved.fingerprint : null));
      await local.archive.remember(scratch);
      if (previous != null && next.parents.isEmpty) {
        for (final part in previous.chain) {
          await _discard(remote, part.copy);
        }
      }
    } finally {
      await deleteBackupEntity(scratch.path);
    }
  }

  Future<void> _discard(RealtimeStore remote, String copy) async {
    try {
      await remote.discard(copy);
    } on SyncFailure {
      // Never roll back an acknowledged version because cleanup failed.
    }
  }
}
