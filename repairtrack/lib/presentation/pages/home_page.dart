import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/jobs_cubit.dart';
import '../cubits/sync_cubit.dart';
import 'jobs_page.dart';
import 'reports_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.user});
  final AppUser user;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SyncCubit()),
        BlocProvider(create: (_) => JobsCubit(user)),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text(_tab == 0 ? 'Repair jobs' : 'Reports'),
          actions: [
            BlocBuilder<SyncCubit, SyncState>(
              builder: (context, s) => IconButton(
                tooltip: 'Sync now',
                icon: s.syncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                onPressed: () => context.read<SyncCubit>().syncNow(),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (_) => context.read<AuthCubit>().signOut(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'out',
                  child: Text('Sign out (${user.name}, ${user.role.name})'),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            const _SyncBanner(),
            Expanded(
              child: _tab == 0 || !user.isOwner
                  ? JobsPage(user: user)
                  : const ReportsPage(),
            ),
          ],
        ),
        bottomNavigationBar: user.isOwner
            ? NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.list_alt),
                    label: 'Jobs',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.bar_chart),
                    label: 'Reports',
                  ),
                ],
              )
            : null,
      ),
    );
  }
}

/// The visible offline indicator (non-functional requirement).
class _SyncBanner extends StatelessWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, s) {
        late final String text;
        late final Color color;
        if (!s.online) {
          text =
              'Offline - working locally${s.pending > 0 ? ' (${s.pending} changes waiting)' : ''}';
          color = Colors.orange.shade700;
        } else if (s.syncing) {
          text = 'Syncing...';
          color = Colors.blue.shade700;
        } else if (s.conflicts > 0) {
          text =
              '${s.conflicts} job(s) need your decision - open them to resolve';
          color = Colors.red.shade700;
        } else if (s.error != null || s.pending > 0) {
          text = s.error ?? '${s.pending} changes waiting to upload';
          color = Colors.orange.shade700;
        } else {
          text = 'Online - everything synced';
          color = Colors.green.shade700;
        }
        return Container(
          width: double.infinity,
          color: color,
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        );
      },
    );
  }
}
