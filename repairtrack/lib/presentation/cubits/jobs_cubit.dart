import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class JobsState {
  const JobsState({this.all = const [], this.query = '', this.filter, this.loading = true});
  final List<RepairJob> all;
  final String query;
  final JobStatus? filter;
  final bool loading;

  /// FR6: search by name, phone, code or device and filter by status.
  List<RepairJob> get visible {
    final q = query.trim().toLowerCase();
    return all.where((j) {
      if (filter != null && j.status != filter) return false;
      if (q.isEmpty) return true;
      return j.customerName.toLowerCase().contains(q) ||
          j.customerPhone.contains(q) ||
          j.trackingCode.toLowerCase().contains(q) ||
          j.deviceModel.toLowerCase().contains(q);
    }).toList();
  }

  JobsState copyWith({List<RepairJob>? all, String? query, JobStatus? filter, bool clearFilter = false}) =>
      JobsState(
        all: all ?? this.all,
        query: query ?? this.query,
        filter: clearFilter ? null : (filter ?? this.filter),
        loading: false,
      );
}

class JobsCubit extends Cubit<JobsState> {
  JobsCubit(this.user) : super(const JobsState()) {
    _sub = sl<WatchJobs>()().listen((jobs) {
      // technicians only see the jobs assigned to them
      final mine = user.isOwner
          ? jobs
          : jobs
              .where((j) => (j.technician ?? '').toLowerCase() == user.name.toLowerCase())
              .toList();
      emit(state.copyWith(all: mine));
    });
  }

  final AppUser user;
  late final StreamSubscription<List<RepairJob>> _sub;

  void search(String q) => emit(state.copyWith(query: q));
  void setFilter(JobStatus? s) => emit(state.copyWith(filter: s, clearFilter: s == null));

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
