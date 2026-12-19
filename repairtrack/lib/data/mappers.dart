// DATA LAYER - converts between local rows and Supabase JSON.
import 'package:drift/drift.dart';

import 'local/database.dart';

DateTime _dt(dynamic v) => DateTime.parse(v as String).toLocal();
String _iso(DateTime d) => d.toUtc().toIso8601String();

Map<String, dynamic> customerToRemote(CustomerRow c) =>
    {'id': c.id, 'name': c.name, 'phone': c.phone};

CustomersCompanion customerFromRemote(Map<String, dynamic> m) => CustomersCompanion(
      id: Value(m['id'] as String),
      name: Value(m['name'] as String),
      phone: Value(m['phone'] as String),
    );

Map<String, dynamic> jobToRemote(JobRow j, String deviceId) => {
      'id': j.id,
      'customer_id': j.customerId,
      'device_model': j.deviceModel,
      'fault': j.fault,
      'estimate': j.estimate,
      'approved': j.approved,
      'status': j.status,
      'technician': j.technician,
      'tracking_code': j.trackingCode,
      'photo_url': j.photoUrl,
      'version': j.version,
      'archived': j.archived,
      'edited_by': deviceId,
      'created_at': _iso(j.createdAt),
      'updated_at': _iso(j.updatedAt),
    };

JobsCompanion jobFromRemote(Map<String, dynamic> m) => JobsCompanion(
      id: Value(m['id'] as String),
      customerId: Value(m['customer_id'] as String),
      deviceModel: Value(m['device_model'] as String),
      fault: Value(m['fault'] as String),
      estimate: Value((m['estimate'] as num).toDouble()),
      approved: Value(m['approved'] as bool),
      status: Value(m['status'] as String),
      technician: Value(m['technician'] as String?),
      trackingCode: Value(m['tracking_code'] as String),
      photoUrl: Value(m['photo_url'] as String?),
      version: Value(m['version'] as int),
      archived: Value(m['archived'] as bool),
      createdAt: Value(_dt(m['created_at'])),
      updatedAt: Value(_dt(m['updated_at'])),
    );

Map<String, dynamic> historyToRemote(HistoryRow h) => {
      'id': h.id,
      'job_id': h.jobId,
      'status': h.status,
      'changed_at': _iso(h.changedAt),
    };

StatusHistoryCompanion historyFromRemote(Map<String, dynamic> m) => StatusHistoryCompanion(
      id: Value(m['id'] as String),
      jobId: Value(m['job_id'] as String),
      status: Value(m['status'] as String),
      changedAt: Value(_dt(m['changed_at'])),
    );

Map<String, dynamic> paymentToRemote(PaymentRow p) => {
      'id': p.id,
      'job_id': p.jobId,
      'amount': p.amount,
      'created_at': _iso(p.createdAt),
    };

PaymentsCompanion paymentFromRemote(Map<String, dynamic> m) => PaymentsCompanion(
      id: Value(m['id'] as String),
      jobId: Value(m['job_id'] as String),
      amount: Value((m['amount'] as num).toDouble()),
      createdAt: Value(_dt(m['created_at'])),
    );
