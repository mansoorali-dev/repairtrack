// Unit tests for the domain layer. No database, no Flutter UI, no internet.
import 'package:flutter_test/flutter_test.dart';
import 'package:repairtrack/core/helpers.dart';
import 'package:repairtrack/domain/entities.dart';
import 'package:repairtrack/domain/repositories.dart';
import 'package:repairtrack/domain/usecases.dart';

class FakeJobRepository extends Fake implements JobRepository {
  FakeJobRepository({this.detail, this.jobs = const [], this.payments = const []});
  JobDetail? detail;
  List<RepairJob> jobs;
  List<Payment> payments;
  JobStatus? lastStatus;
  double? lastPayment;
  NewJob? created;

  @override
  Future<JobDetail> getDetail(String id) async => detail!;
  @override
  Future<void> changeStatus(String id, JobStatus s) async => lastStatus = s;
  @override
  Future<void> addPayment(String id, double a) async => lastPayment = a;
  @override
  Future<void> createJob(NewJob j) async => created = j;
  @override
  Future<List<RepairJob>> getJobs() async => jobs;
  @override
  Future<List<Payment>> getPayments() async => payments;
}

RepairJob job({
  String id = 'j1',
  double estimate = 1000,
  bool approved = false,
  JobStatus status = JobStatus.received,
  DateTime? at,
}) =>
    RepairJob(
      id: id,
      customerName: 'Ali',
      customerPhone: '03001234567',
      deviceModel: 'Phone',
      fault: 'Screen',
      estimate: estimate,
      approved: approved,
      status: status,
      trackingCode: 'RT-TEST',
      version: 1,
      createdAt: at ?? DateTime(2026, 12, 19, 10),
      updatedAt: at ?? DateTime(2026, 12, 19, 10),
    );

NewJob newJob({String name = 'Ali', double estimate = 1000, double advance = 200}) => NewJob(
    customerName: name,
    phone: '03001234567',
    deviceModel: 'Phone',
    fault: 'Screen',
    estimate: estimate,
    advance: advance);

void main() {
  group('CreateJob', () {
    test('saves a valid job', () async {
      final repo = FakeJobRepository();
      await CreateJob(repo)(newJob());
      expect(repo.created, isNotNull);
    });

    test('rejects an empty customer name', () {
      expect(() => CreateJob(FakeJobRepository())(newJob(name: ' ')),
          throwsA(isA<DomainException>()));
    });

    test('rejects advance bigger than estimate', () {
      expect(() => CreateJob(FakeJobRepository())(newJob(estimate: 500, advance: 900)),
          throwsA(isA<DomainException>()));
    });
  });

  group('ChangeStatus', () {
    test('blocks repairing until the estimate is approved', () async {
      final repo = FakeJobRepository(detail: JobDetail(job(), const [], const []));
      expect(() => ChangeStatus(repo)('j1', JobStatus.repairing),
          throwsA(isA<DomainException>()));
    });

    test('allows repairing once approved', () async {
      final repo =
          FakeJobRepository(detail: JobDetail(job(approved: true), const [], const []));
      await ChangeStatus(repo)('j1', JobStatus.repairing);
      expect(repo.lastStatus, JobStatus.repairing);
    });

    test('blocks delivery while a balance is due', () async {
      final repo = FakeJobRepository(
          detail: JobDetail(job(approved: true), const [], [Payment('p', 'j1', 300, DateTime.now())]));
      expect(() => ChangeStatus(repo)('j1', JobStatus.delivered),
          throwsA(isA<DomainException>()));
    });

    test('allows delivery when fully paid', () async {
      final repo = FakeJobRepository(
          detail: JobDetail(job(approved: true), const [], [Payment('p', 'j1', 1000, DateTime.now())]));
      await ChangeStatus(repo)('j1', JobStatus.delivered);
      expect(repo.lastStatus, JobStatus.delivered);
    });
  });

  group('AddPayment', () {
    test('rejects more than the balance', () {
      final repo = FakeJobRepository(detail: JobDetail(job(), const [], const []));
      expect(() => AddPayment(repo)('j1', 5000), throwsA(isA<DomainException>()));
    });

    test('accepts a valid payment', () async {
      final repo = FakeJobRepository(detail: JobDetail(job(), const [], const []));
      await AddPayment(repo)('j1', 400);
      expect(repo.lastPayment, 400);
    });
  });

  group('GetReport', () {
    test('adds up collections and outstanding balance', () async {
      final day = DateTime(2026, 12, 19);
      final repo = FakeJobRepository(
        jobs: [job(id: 'a', estimate: 1000, at: day.add(const Duration(hours: 9)))],
        payments: [
          Payment('p1', 'a', 300, day.add(const Duration(hours: 10))),
          Payment('p2', 'a', 100, day.subtract(const Duration(days: 3))), // earlier day
        ],
      );
      final r = await GetReport(repo)(day, day.add(const Duration(days: 1)));
      expect(r.jobsReceived, 1);
      expect(r.collected, 300);
      expect(r.outstanding, 600); // 1000 - (300 + 100)
    });
  });
}
