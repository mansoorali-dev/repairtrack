import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class ReportState {
  const ReportState({this.today, this.month});
  final ReportData? today;
  final ReportData? month;
}

class ReportCubit extends Cubit<ReportState> {
  ReportCubit() : super(const ReportState()) {
    load();
  }

  Future<void> load() async {
    final now = DateTime.now();
    final startToday = DateTime(now.year, now.month, now.day);
    final startMonth = DateTime(now.year, now.month);
    final report = sl<GetReport>();
    final today = await report(startToday, startToday.add(const Duration(days: 1)));
    final month = await report(startMonth, DateTime(now.year, now.month + 1));
    emit(ReportState(today: today, month: month));
  }
}
