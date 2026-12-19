// DOMAIN LAYER - use cases. Each one is a single business action and holds
// the business rules, so they can be unit tested without Flutter.
import '../core/helpers.dart';
import 'entities.dart';
import 'repositories.dart';

// ---------- Auth ----------
class SignIn {
  SignIn(this._repo);
  final AuthRepository _repo;
  Future<AppUser> call(String email, String password) {
    if (email.trim().isEmpty || password.isEmpty) {
      throw DomainException('Enter email and password');
    }
    return _repo.signIn(email.trim(), password);
  }
}

class SignUp {
  SignUp(this._repo);
  final AuthRepository _repo;
  Future<AppUser> call(String name, String email, String password, UserRole role) {
    if (name.trim().isEmpty) throw DomainException('Enter your name');
    if (password.length < 6) throw DomainException('Password needs 6+ characters');
    return _repo.signUp(name.trim(), email.trim(), password, role);
  }
}

class SignOut {
  SignOut(this._repo);
  final AuthRepository _repo;
  Future<void> call() => _repo.signOut();
}

// ---------- Jobs ----------
class CreateJob {
  CreateJob(this._repo);
  final JobRepository _repo;

  Future<void> call(NewJob j) {
    if (j.customerName.trim().isEmpty) throw DomainException('Customer name is required');
    if (j.phone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      throw DomainException('Enter a valid phone number');
    }
    if (j.deviceModel.trim().isEmpty) throw DomainException('Device is required');
    if (j.fault.trim().isEmpty) throw DomainException('Describe the fault');
    if (j.estimate < 0 || j.advance < 0) throw DomainException('Amounts cannot be negative');
    if (j.estimate > 0 && j.advance > j.estimate) {
      throw DomainException('Advance cannot be more than the estimate');
    }
    return _repo.createJob(j);
  }
}

class ChangeStatus {
  ChangeStatus(this._repo);
  final JobRepository _repo;

  Future<void> call(String jobId, JobStatus status) async {
    final d = await _repo.getDetail(jobId);
    if (d.job.status == status) return;
    if (status == JobStatus.repairing && d.job.estimate > 0 && !d.job.approved) {
      throw DomainException('The customer must approve the estimate first');
    }
    if (status == JobStatus.delivered && d.balance > 0) {
      throw DomainException('Collect the remaining ${money(d.balance)} before delivery');
    }
    await _repo.changeStatus(jobId, status);
  }
}

class UpdateJobDetails {
  UpdateJobDetails(this._repo);
  final JobRepository _repo;

  Future<void> call(String jobId,
      {required double estimate, String? technician, required bool approved}) {
    if (estimate < 0) throw DomainException('Estimate cannot be negative');
    final tech = (technician ?? '').trim();
    return _repo.updateDetails(jobId,
        estimate: estimate, technician: tech.isEmpty ? null : tech, approved: approved);
  }
}

class AddPayment {
  AddPayment(this._repo);
  final JobRepository _repo;

  Future<void> call(String jobId, double amount) async {
    if (amount <= 0) throw DomainException('Enter an amount above zero');
    final d = await _repo.getDetail(jobId);
    if (amount > d.balance) {
      throw DomainException('Only ${money(d.balance)} is still due');
    }
    await _repo.addPayment(jobId, amount);
  }
}

class ArchiveJob {
  ArchiveJob(this._repo);
  final JobRepository _repo;
  Future<void> call(String id) => _repo.archive(id);
}

class ResolveConflict {
  ResolveConflict(this._repo);
  final JobRepository _repo;
  Future<void> call(String id, {required bool keepMine}) =>
      _repo.resolveConflict(id, keepMine: keepMine);
}

class WatchJobs {
  WatchJobs(this._repo);
  final JobRepository _repo;
  Stream<List<RepairJob>> call() => _repo.watchJobs();
}

class GetJobDetail {
  GetJobDetail(this._repo);
  final JobRepository _repo;
  Future<JobDetail> call(String id) => _repo.getDetail(id);
}

// ---------- Reports ----------
class GetReport {
  GetReport(this._repo);
  final JobRepository _repo;

  /// [from] inclusive, [to] exclusive.
  Future<ReportData> call(DateTime from, DateTime to) async {
    final jobs = await _repo.getJobs();
    final payments = await _repo.getPayments();
    bool inRange(DateTime d) => !d.isBefore(from) && d.isBefore(to);

    final collected = payments.where((p) => inRange(p.at)).fold<double>(0, (s, p) => s + p.amount);

    final paidByJob = <String, double>{};
    for (final p in payments) {
      paidByJob[p.jobId] = (paidByJob[p.jobId] ?? 0) + p.amount;
    }
    var outstanding = 0.0;
    for (final j in jobs) {
      final due = j.estimate - (paidByJob[j.id] ?? 0);
      if (due > 0) outstanding += due;
    }

    return ReportData(
      jobsReceived: jobs.where((j) => inRange(j.createdAt)).length,
      jobsDelivered:
          jobs.where((j) => j.status == JobStatus.delivered && inRange(j.updatedAt)).length,
      collected: collected,
      outstanding: outstanding,
    );
  }
}

// ---------- Sync ----------
class SyncNow {
  SyncNow(this._repo);
  final SyncRepository _repo;
  Future<SyncResult> call() => _repo.sync();
}

class WatchPending {
  WatchPending(this._repo);
  final SyncRepository _repo;
  Stream<int> call() => _repo.watchPending();
}

// ---------- Customer tracking ----------
class TrackJob {
  TrackJob(this._repo);
  final TrackingRepository _repo;
  Future<TrackingInfo?> call(String code) {
    if (code.trim().isEmpty) throw DomainException('Enter a tracking code');
    return _repo.track(code.trim().toUpperCase());
  }
}

class ApproveEstimate {
  ApproveEstimate(this._repo);
  final TrackingRepository _repo;
  Future<bool> call(String code) => _repo.approveEstimate(code.trim().toUpperCase());
}
