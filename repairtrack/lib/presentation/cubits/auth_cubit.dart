import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../../domain/repositories.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class AuthState {
  const AuthState({this.user, this.loading = false, this.error});
  final AppUser? user;
  final bool loading;
  final String? error;
}

class AuthCubit extends Cubit<AuthState> {
  // starts from the session saved on the phone, so it works offline
  AuthCubit() : super(AuthState(user: sl<AuthRepository>().currentUser()));

  Future<void> signIn(String email, String password) =>
      _run(() => sl<SignIn>()(email, password));

  Future<void> signUp(String name, String email, String password, UserRole role) =>
      _run(() => sl<SignUp>()(name, email, password, role));

  Future<void> signOut() async {
    await sl<SignOut>()();
    emit(const AuthState());
  }

  Future<void> _run(Future<AppUser> Function() action) async {
    emit(const AuthState(loading: true));
    try {
      emit(AuthState(user: await action()));
    } on DomainException catch (e) {
      emit(AuthState(error: e.message));
    }
  }
}
