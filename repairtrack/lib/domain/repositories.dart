// DOMAIN LAYER - repository contracts. The data layer implements these.
import 'entities.dart';

abstract class AuthRepository {
  AppUser? currentUser();
  Future<AppUser> signIn(String email, String password);
  Future<AppUser> signUp(String name, String email, String password, UserRole role);
  Future<void> signOut();
}

abstract class JobRepository {
  Stream<List<RepairJob>> watchJobs();
  Future<List<RepairJob>> getJobs();
  Future<List<Payment>> getPayments();
  Future<JobDetail> getDetail(String id);
  Future<void> createJob(NewJob job);
  Future<void> changeStatus(String id, JobStatus status);
  Future<void> updateDetails(String id,
      {required double estimate, String? technician, required bool approved});
  Future<void> addPayment(String id, double amount);
  Future<void> archive(String id);
  Future<void> resolveConflict(String id, {required bool keepMine});
}

abstract class SyncRepository {
  /// Number of local changes waiting to be uploaded (the outbox size).
  Stream<int> watchPending();

  /// Upload the outbox, then download remote changes.
  Future<SyncResult> sync();
}

abstract class TrackingRepository {
  Future<TrackingInfo?> track(String code);
  Future<bool> approveEstimate(String code);
}
