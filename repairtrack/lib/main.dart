import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
hide AuthState;

import 'core/config.dart';
import 'injection.dart';
import 'presentation/cubits/auth_cubit.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: Config.supabaseUrl, anonKey: Config.supabaseAnonKey);
  await setupInjection();
  runApp(const RepairTrackApp());
}

class RepairTrackApp extends StatelessWidget {
  const RepairTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: MaterialApp(
        title: 'RepairTrack',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, s) => s.user == null ? const LoginPage() : HomePage(user: s.user!),
        ),
      ),
    );
  }
}
