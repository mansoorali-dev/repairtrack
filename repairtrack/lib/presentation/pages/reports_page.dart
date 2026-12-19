import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../cubits/report_cubit.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReportCubit(),
      child: BlocBuilder<ReportCubit, ReportState>(
        builder: (context, s) {
          if (s.today == null || s.month == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: context.read<ReportCubit>().load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section(context, 'Today', s.today!),
                _section(context, 'This month', s.month!),
                const Text('Pull down to refresh.', textAlign: TextAlign.center),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _section(BuildContext context, String title, ReportData r) {
    Widget box(String label, String value) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      Row(children: [
        box('Jobs received', '${r.jobsReceived}'),
        box('Delivered', '${r.jobsDelivered}'),
      ]),
      Row(children: [
        box('Money collected', money(r.collected)),
        box('Total outstanding', money(r.outstanding)),
      ]),
      const SizedBox(height: 12),
    ]);
  }
}
