// DATA LAYER - customer tracking by code (online only, no login).
import '../core/helpers.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';
import 'remote/remote_data_source.dart';

class TrackingRepositoryImpl implements TrackingRepository {
  TrackingRepositoryImpl(this._remote);
  final RemoteDataSource _remote;

  @override
  Future<TrackingInfo?> track(String code) async {
    try {
      final rows = await _remote.trackJob(code);
      if (rows.isEmpty) return null;
      final m = rows.first;
      return TrackingInfo(
        customerName: m['customer_name'] as String,
        deviceModel: m['device_model'] as String,
        status: JobStatus.parse(m['status'] as String),
        estimate: (m['estimate'] as num).toDouble(),
        approved: m['approved'] as bool,
        paid: (m['paid'] as num).toDouble(),
        updatedAt: DateTime.parse(m['updated_at'] as String).toLocal(),
      );
    } catch (_) {
      throw DomainException('Could not reach the server. Tracking needs internet.');
    }
  }

  @override
  Future<bool> approveEstimate(String code) async {
    try {
      return await _remote.approveEstimate(code);
    } catch (_) {
      throw DomainException('Could not reach the server. Try again with internet.');
    }
  }
}
