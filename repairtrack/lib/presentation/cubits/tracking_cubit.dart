import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class TrackingState {
  const TrackingState({this.loading = false, this.info, this.error, this.code = '', this.message});
  final bool loading;
  final TrackingInfo? info;
  final String? error;
  final String code;
  final String? message;
}

class TrackingCubit extends Cubit<TrackingState> {
  TrackingCubit() : super(const TrackingState());

  Future<void> search(String code) async {
    emit(TrackingState(loading: true, code: code));
    try {
      final info = await sl<TrackJob>()(code);
      emit(TrackingState(
        code: code,
        info: info,
        error: info == null ? 'No repair found for this code' : null,
      ));
    } on DomainException catch (e) {
      emit(TrackingState(code: code, error: e.message));
    }
  }

  Future<void> approve() async {
    try {
      final ok = await sl<ApproveEstimate>()(state.code);
      if (ok) {
        await search(state.code);
        emit(TrackingState(code: state.code, info: state.info, message: 'Estimate approved. Thank you!'));
      } else {
        emit(TrackingState(code: state.code, info: state.info, error: 'Nothing to approve'));
      }
    } on DomainException catch (e) {
      emit(TrackingState(code: state.code, info: state.info, error: e.message));
    }
  }
}
