// DATA LAYER - implements JobRepository. Every write goes to the LOCAL
// database first and adds a line to the outbox so sync can upload it later.
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/helpers.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'local/database.dart';
import 'mappers.dart';

class JobRepositoryImpl implements JobRepository {
  JobRepositoryImpl(this._db);
  final AppDatabase _db;
  static const _uuid = Uuid();

  // ---------- reading ----------
  JoinedSelectStatement<HasResultSet, dynamic> _joined() =>
      _db.select(_db.jobs).join([
        innerJoin(_db.customers, _db.customers.id.equalsExp(_db.jobs.customerId)),
      ]);

  RepairJob _map(JobRow j, CustomerRow c) {
    String? summary;
    if (j.conflictJson != null) {
      final m = jsonDecode(j.conflictJson!) as Map<String, dynamic>;
      summary = 'Status: ${JobStatus.parse(m['status'] as String).label}, '
          'estimate: ${money((m['estimate'] as num).toDouble())}, '
          'technician: ${m['technician'] ?? '-'}';
    }
    return RepairJob(
      id: j.id,
      customerName: c.name,
      customerPhone: c.phone,
      deviceModel: j.deviceModel,
      fault: j.fault,
      estimate: j.estimate,
      approved: j.approved,
      status: JobStatus.parse(j.status),
      technician: j.technician,
      trackingCode: j.trackingCode,
      photoPath: j.photoPath,
      photoUrl: j.photoUrl,
      version: j.version,
      createdAt: j.createdAt,
      updatedAt: j.updatedAt,
      conflictSummary: summary,
    );
  }

  List<RepairJob> _mapAll(List<TypedResult> rows) => rows
      .map((r) => _map(r.readTable(_db.jobs), r.readTable(_db.customers)))
      .toList();

  @override
  Stream<List<RepairJob>> watchJobs() {
    final q = _joined()
      ..where(_db.jobs.archived.equals(false))
      ..orderBy([OrderingTerm.desc(_db.jobs.createdAt)]);
    return q.watch().map(_mapAll);
  }

  @override
  Future<List<RepairJob>> getJobs() async {
    final q = _joined()..where(_db.jobs.archived.equals(false));
    return _mapAll(await q.get());
  }

  @override
  Future<List<Payment>> getPayments() async {
    final rows = await _db.select(_db.payments).get();
    return rows.map((p) => Payment(p.id, p.jobId, p.amount, p.createdAt)).toList();
  }

  @override
  Future<JobDetail> getDetail(String id) async {
    final q = _joined()..where(_db.jobs.id.equals(id));
    final r = await q.getSingle();
    final job = _map(r.readTable(_db.jobs), r.readTable(_db.customers));

    final history = await (_db.select(_db.statusHistory)
          ..where((t) => t.jobId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.changedAt)]))
        .get();
    final payments = await (_db.select(_db.payments)
          ..where((t) => t.jobId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();

    return JobDetail(
      job,
      history.map((h) => StatusEntry(JobStatus.parse(h.status), h.changedAt)).toList(),
      payments.map((p) => Payment(p.id, p.jobId, p.amount, p.createdAt)).toList(),
    );
  }

  // ---------- writing ----------
  Future<void> _enqueue(String entity, String id) => _db.into(_db.outbox).insert(
        OutboxCompanion.insert(entity: entity, entityId: id),
        mode: InsertMode.insertOrIgnore, // already queued -> nothing to do
      );

  /// Change a job and bump its version so sync can detect clashes.
  Future<void> _updateJob(String id, JobsCompanion changes) async {
    final row = await (_db.select(_db.jobs)..where((t) => t.id.equals(id))).getSingle();
    await (_db.update(_db.jobs)..where((t) => t.id.equals(id))).write(
      changes.copyWith(version: Value(row.version + 1), updatedAt: Value(DateTime.now())),
    );
    await _enqueue('job', id);
  }

  Future<void> _addHistory(String jobId, JobStatus status, DateTime at) async {
    final id = _uuid.v4();
    await _db.into(_db.statusHistory).insert(StatusHistoryCompanion.insert(
        id: id, jobId: jobId, status: status.name, changedAt: at));
    await _enqueue('history', id);
  }

  Future<void> _addPayment(String jobId, double amount, DateTime at) async {
    final id = _uuid.v4();
    await _db.into(_db.payments).insert(
        PaymentsCompanion.insert(id: id, jobId: jobId, amount: amount, createdAt: at));
    await _enqueue('payment', id);
  }

  @override
  Future<void> createJob(NewJob d) => _db.transaction(() async {
        final now = DateTime.now();
        final phone = d.phone.trim();

        // reuse the customer if the phone number is already known
        final existing = await (_db.select(_db.customers)
              ..where((t) => t.phone.equals(phone)))
            .getSingleOrNull();
        final customerId = existing?.id ?? _uuid.v4();
        if (existing == null) {
          await _db.into(_db.customers).insert(CustomersCompanion.insert(
              id: customerId, name: d.customerName.trim(), phone: phone));
          await _enqueue('customer', customerId);
        }

        final jobId = _uuid.v4();
        final tech = (d.technician ?? '').trim();
        await _db.into(_db.jobs).insert(JobsCompanion.insert(
              id: jobId,
              customerId: customerId,
              deviceModel: d.deviceModel.trim(),
              fault: d.fault.trim(),
              estimate: Value(d.estimate),
              technician: Value(tech.isEmpty ? null : tech),
              trackingCode: generateTrackingCode(),
              photoPath: Value(d.photoPath),
              createdAt: now,
              updatedAt: now,
            ));
        await _enqueue('job', jobId);
        await _addHistory(jobId, JobStatus.received, now);
        if (d.advance > 0) await _addPayment(jobId, d.advance, now);
      });

  @override
  Future<void> changeStatus(String id, JobStatus status) => _db.transaction(() async {
        await _updateJob(id, JobsCompanion(status: Value(status.name)));
        await _addHistory(id, status, DateTime.now());
      });

  @override
  Future<void> updateDetails(String id,
          {required double estimate, String? technician, required bool approved}) =>
      _updateJob(
        id,
        JobsCompanion(
            estimate: Value(estimate), technician: Value(technician), approved: Value(approved)),
      );

  @override
  Future<void> addPayment(String id, double amount) =>
      _db.transaction(() => _addPayment(id, amount, DateTime.now()));

  @override
  Future<void> archive(String id) => _updateJob(id, const JobsCompanion(archived: Value(true)));

  @override
  Future<void> resolveConflict(String id, {required bool keepMine}) async {
    final row = await (_db.select(_db.jobs)..where((t) => t.id.equals(id))).getSingle();
    if (row.conflictJson == null) return;
    final server = jsonDecode(row.conflictJson!) as Map<String, dynamic>;

    if (keepMine) {
      // my copy wins: give it a newer version than the server's and upload it
      await (_db.update(_db.jobs)..where((t) => t.id.equals(id))).write(JobsCompanion(
        version: Value((server['version'] as int) + 1),
        updatedAt: Value(DateTime.now()),
        conflictJson: const Value(null),
      ));
      await _enqueue('job', id);
    } else {
      // server copy wins: overwrite mine
      await (_db.update(_db.jobs)..where((t) => t.id.equals(id))).write(
        jobFromRemote(server).copyWith(conflictJson: const Value(null)),
      );
    }
  }
}
