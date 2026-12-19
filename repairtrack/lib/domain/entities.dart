// DOMAIN LAYER - plain Dart. No Flutter, no database, no Supabase here.

enum JobStatus {
  received,
  diagnosing,
  waitingApproval,
  repairing,
  ready,
  delivered;

  String get label => switch (this) {
        received => 'Received',
        diagnosing => 'Diagnosing',
        waitingApproval => 'Waiting approval',
        repairing => 'Repairing',
        ready => 'Ready',
        delivered => 'Delivered',
      };

  static JobStatus parse(String s) =>
      JobStatus.values.firstWhere((e) => e.name == s, orElse: () => received);
}

enum UserRole { owner, technician }

class AppUser {
  const AppUser({required this.id, required this.name, required this.role});
  final String id;
  final String name;
  final UserRole role;
  bool get isOwner => role == UserRole.owner;
}

class RepairJob {
  const RepairJob({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.deviceModel,
    required this.fault,
    required this.estimate,
    required this.approved,
    required this.status,
    required this.trackingCode,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.technician,
    this.photoPath,
    this.photoUrl,
    this.conflictSummary,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final String deviceModel;
  final String fault;
  final double estimate;
  final bool approved;
  final JobStatus status;
  final String? technician;
  final String trackingCode;
  final String? photoPath;
  final String? photoUrl;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Set when someone else edited the same job offline (see sync strategy).
  final String? conflictSummary;
  bool get hasConflict => conflictSummary != null;
}

class StatusEntry {
  const StatusEntry(this.status, this.at);
  final JobStatus status;
  final DateTime at;
}

class Payment {
  const Payment(this.id, this.jobId, this.amount, this.at);
  final String id;
  final String jobId;
  final double amount;
  final DateTime at;
}

class JobDetail {
  const JobDetail(this.job, this.history, this.payments);
  final RepairJob job;
  final List<StatusEntry> history;
  final List<Payment> payments;

  double get paid => payments.fold(0, (s, p) => s + p.amount);
  double get balance => job.estimate - paid;
}

class NewJob {
  const NewJob({
    required this.customerName,
    required this.phone,
    required this.deviceModel,
    required this.fault,
    required this.estimate,
    required this.advance,
    this.technician,
    this.photoPath,
  });
  final String customerName;
  final String phone;
  final String deviceModel;
  final String fault;
  final double estimate;
  final double advance;
  final String? technician;
  final String? photoPath;
}

/// What a customer sees when typing a tracking code.
class TrackingInfo {
  const TrackingInfo({
    required this.customerName,
    required this.deviceModel,
    required this.status,
    required this.estimate,
    required this.approved,
    required this.paid,
    required this.updatedAt,
  });
  final String customerName;
  final String deviceModel;
  final JobStatus status;
  final double estimate;
  final bool approved;
  final double paid;
  final DateTime updatedAt;
}

class ReportData {
  const ReportData({
    required this.jobsReceived,
    required this.jobsDelivered,
    required this.collected,
    required this.outstanding,
  });
  final int jobsReceived;
  final int jobsDelivered;
  final double collected;
  final double outstanding;
}

class SyncResult {
  const SyncResult({this.conflicts = 0});
  final int conflicts;
}
