// DATA LAYER - Supabase authentication. The session is stored on the phone,
// so a signed-in user stays signed in while offline.
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/helpers.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client);
  final SupabaseClient _client;

  AppUser? _toUser(User? u) {
    if (u == null) return null;
    final meta = u.userMetadata ?? {};
    return AppUser(
      id: u.id,
      name: (meta['name'] as String?) ?? u.email ?? 'User',
      role: meta['role'] == 'owner' ? UserRole.owner : UserRole.technician,
    );
  }

  @override
  AppUser? currentUser() => _toUser(_client.auth.currentUser);

  @override
  Future<AppUser> signIn(String email, String password) async {
    try {
      final res = await _client.auth.signInWithPassword(email: email, password: password);
      return _toUser(res.user)!;
    } on AuthException catch (e) {
      throw DomainException(e.message);
    } catch (_) {
      throw DomainException('No internet. Signing in needs internet the first time.');
    }
  }

  @override
  Future<AppUser> signUp(String name, String email, String password, UserRole role) async {
    try {
      final res = await _client.auth
          .signUp(email: email, password: password, data: {'name': name, 'role': role.name});
      if (res.session == null) {
        throw DomainException(
            'Account created. Confirm your email (or turn off email confirmation in Supabase), then sign in.');
      }
      return _toUser(res.user)!;
    } on AuthException catch (e) {
      throw DomainException(e.message);
    } on DomainException {
      rethrow;
    } catch (_) {
      throw DomainException('No internet. Creating an account needs internet.');
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
