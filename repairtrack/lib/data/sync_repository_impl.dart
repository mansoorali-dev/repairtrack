// DATA LAYER - offline synchronisation.
//
//  PUSH  : upload every record listed in the outbox (oldest first).
//          Ids are UUIDs, so a retry never creates a duplicate.
//          Jobs carry a version number: if the server already has the same
//          or a newer version written by ANOTHER device, we do not overwrite;
//          the job is flagged as a conflict and the owner chooses.
//          Status history and payments are insert-only (never overwritten).
//  PULL  : download everything and save it locally, except records that
//          still wait in the outbox or are in conflict.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'local/database.dart';
import 'mappers.dart';
import 'remote/remote_data_source.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(this._db, this._remote, this._prefs);
  final AppDatabase _db;
  final RemoteDataSource _remote;
  final SharedPreferences _prefs;
  bool _busy = false;

  /// Identifies this phone so we can tell "my own earlier upload" from
  /// "somebody else's edit".
  String get _deviceId {
    var id = _prefs.getString('device_id');
    if (id == null) {
      id = const Uuid().v4();
      _prefs.setString('device_id', id);
    }
    return id;
  }

  @override
  Stream<int> watchPending() => _db.select(_db.outbox).watch().map((l) => l.length);

  @override
  Future<SyncResult> sync() async {
    if (_busy) return const SyncResult();
    _busy = true;
    try {
      final conflicts = await _push();
      await _pull();
      return SyncResult(conflicts: conflicts);
    } finally {
      _busy = false;
    }
  }

  // ---------------- PUSH ----------------
  static const _order = ['customer', 'job', 'history', 'payment'];

  Future<int> _push() async {
    final entries = await _db.select(_db.outbox).get();
    entries.sort((a, b) {
      final byType = _order.indexOf(a.entity).compareTo(_order.indexOf(b.entity));
      return byType != 0 ? byType : a.id.compareTo(b.id);
    });

    var conflicts = 0;
    for (final e in entries) {
      switch (e.entity) {
        case 'customer':
          final c = await (_db.select(_db.customers)..where((t) => t.id.equals(e.entityId)))
              .getSingleOrNull();
          if (c != null) await _remote.upsert('customers', customerToRemote(c));
        case 'job':
          if (await _pushJob(e.entityId)) conflicts++;
        case 'history':
          final h = await (_db.select(_db.statusHistory)..where((t) => t.id.equals(e.entityId)))
              .getSingleOrNull();
          if (h != null) {
            await _remote.upsert('status_history', historyToRemote(h), ignoreDuplicates: true);
          }
        case 'payment':
          final p = await (_db.select(_db.payments)..where((t) => t.id.equals(e.entityId)))
              .getSingleOrNull();
          if (p != null) {
            await _remote.upsert('payments', paymentToRemote(p), ignoreDuplicates: true);
          }
      }
      // reached only if the upload worked; on error the entry stays queued
      await (_db.delete(_db.outbox)..where((t) => t.id.equals(e.id))).go();
    }
    return conflicts;
  }

  /// Returns true if the job ended up in conflict.
  Future<bool> _pushJob(String id) async {
    var row = await (_db.select(_db.jobs)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return false;

    // upload the intake photo once
    if (row.photoPath != null && row.photoUrl == null && File(row.photoPath!).existsSync()) {
      final url = await _remote.uploadPhoto(File(row.photoPath!), row.id);
      await (_db.update(_db.jobs)..where((t) => t.id.equals(id)))
          .write(JobsCompanion(photoUrl: Value(url)));
      row = row.copyWith(photoUrl: Value(url));
    }

    final remote = await _remote.findById('jobs', id);
    final clash = remote != null &&
        (remote['version'] as int) >= row.version &&
        remote['edited_by'] != _deviceId;

    if (clash) {
      await (_db.update(_db.jobs)..where((t) => t.id.equals(id)))
          .write(JobsCompanion(conflictJson: Value(jsonEncode(remote))));
      return true;
    }
    await _remote.upsert('jobs', jobToRemote(row, _deviceId));
    return false;
  }

  // ---------------- PULL ----------------
  Future<void> _pull() async {
    final queued = (await _db.select(_db.outbox).get())
        .map((e) => '${e.entity}:${e.entityId}')
        .toSet();

    for (final m in await _remote.all('customers')) {
      if (queued.contains('customer:${m['id']}')) continue;
      await _db.into(_db.customers).insertOnConflictUpdate(customerFromRemote(m));
    }

    for (final m in await _remote.all('jobs')) {
      final id = m['id'] as String;
      if (queued.contains('job:$id')) continue;
      final local = await (_db.select(_db.jobs)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (local?.conflictJson != null) continue; // waits for the owner
      await _db.into(_db.jobs).insertOnConflictUpdate(jobFromRemote(m));
    }

    for (final m in await _remote.all('status_history')) {
      await _db
          .into(_db.statusHistory)
          .insert(historyFromRemote(m), mode: InsertMode.insertOrIgnore);
    }
    for (final m in await _remote.all('payments')) {
      await _db.into(_db.payments).insert(paymentFromRemote(m), mode: InsertMode.insertOrIgnore);
    }
  }
}
