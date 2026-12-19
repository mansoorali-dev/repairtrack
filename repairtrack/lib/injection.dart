// Dependency injection (get_it): the only place that knows which concrete
// class implements which interface.
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/auth_repository_impl.dart';
import 'data/job_repository_impl.dart';
import 'data/local/database.dart';
import 'data/remote/remote_data_source.dart';
import 'data/sync_repository_impl.dart';
import 'data/tracking_repository_impl.dart';
import 'domain/repositories.dart';
import 'domain/usecases.dart';

final sl = GetIt.instance;

Future<void> setupInjection() async {
  final prefs = await SharedPreferences.getInstance();

  // data
  sl.registerLazySingleton(() => AppDatabase());
  sl.registerLazySingleton(() => RemoteDataSource(Supabase.instance.client));

  // repositories (registered by their domain interface)
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(Supabase.instance.client));
  sl.registerLazySingleton<JobRepository>(() => JobRepositoryImpl(sl()));
  sl.registerLazySingleton<SyncRepository>(() => SyncRepositoryImpl(sl(), sl(), prefs));
  sl.registerLazySingleton<TrackingRepository>(() => TrackingRepositoryImpl(sl()));

  // use cases
  sl.registerFactory(() => SignIn(sl()));
  sl.registerFactory(() => SignUp(sl()));
  sl.registerFactory(() => SignOut(sl()));
  sl.registerFactory(() => CreateJob(sl()));
  sl.registerFactory(() => ChangeStatus(sl()));
  sl.registerFactory(() => UpdateJobDetails(sl()));
  sl.registerFactory(() => AddPayment(sl()));
  sl.registerFactory(() => ArchiveJob(sl()));
  sl.registerFactory(() => ResolveConflict(sl()));
  sl.registerFactory(() => WatchJobs(sl()));
  sl.registerFactory(() => GetJobDetail(sl()));
  sl.registerFactory(() => GetReport(sl()));
  sl.registerFactory(() => SyncNow(sl()));
  sl.registerFactory(() => WatchPending(sl()));
  sl.registerFactory(() => TrackJob(sl()));
  sl.registerFactory(() => ApproveEstimate(sl()));
}
