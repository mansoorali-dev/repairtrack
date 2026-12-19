import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class JobDetailCubit extends Cubit<JobDetail?> {
  JobDetailCubit(this.jobId) : super(null) {
    load();
  }
  final String jobId;

  Future<void> load() async => emit(await sl<GetJobDetail>()(jobId));

  /// Runs an action; returns an error message for the UI, or null on success.
  Future<String?> _do(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return null;
    } on DomainException catch (e) {
      return e.message;
    }
  }

  Future<String?> changeStatus(JobStatus s) => _do(() => sl<ChangeStatus>()(jobId, s));

  Future<String?> updateDetails(double estimate, String? tech, bool approved) =>
      _do(() => sl<UpdateJobDetails>()(jobId,
          estimate: estimate, technician: tech, approved: approved));

  Future<String?> addPayment(double amount) => _do(() => sl<AddPayment>()(jobId, amount));

  Future<String?> archive() => _do(() => sl<ArchiveJob>()(jobId));

  Future<String?> resolve(bool keepMine) =>
      _do(() => sl<ResolveConflict>()(jobId, keepMine: keepMine));
}
