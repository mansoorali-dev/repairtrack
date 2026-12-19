import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../cubits/tracking_cubit.dart';

/// For customers: no login, just the tracking code. Needs internet.
class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key});
  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final _code = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackingCubit(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Track my repair')),
          body: BlocBuilder<TrackingCubit, TrackingState>(
            builder: (context, s) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                      labelText: 'Tracking code (RT-XXXXXXXX)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: s.loading ? null : () => context.read<TrackingCubit>().search(_code.text),
                  child: const Text('Check status'),
                ),
                const SizedBox(height: 16),
                if (s.loading) const Center(child: CircularProgressIndicator()),
                if (s.error != null) Text(s.error!, style: const TextStyle(color: Colors.red)),
                if (s.message != null) Text(s.message!, style: const TextStyle(color: Colors.green)),
                if (s.info != null) _info(context, s.info!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _info(BuildContext context, TrackingInfo i) {
    final canApprove =
        i.estimate > 0 && !i.approved && i.status == JobStatus.waitingApproval;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(i.deviceModel, style: Theme.of(context).textTheme.titleLarge),
          Text('Owner: ${i.customerName}'),
          const SizedBox(height: 8),
          Chip(label: Text(i.status.label)),
          Text('Last update: ${dateTimeText(i.updatedAt)}'),
          const Divider(),
          Text('Estimate: ${money(i.estimate)} ${i.approved ? '(approved)' : ''}'),
          Text('Paid: ${money(i.paid)}'),
          Text('Balance: ${money(i.estimate - i.paid)}'),
          if (canApprove)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: FilledButton(
                onPressed: () => context.read<TrackingCubit>().approve(),
                child: const Text('Approve estimate'),
              ),
            ),
          const SizedBox(height: 8),
          const Text('This shows what the shop has synchronised.',
              style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ),
    );
  }
}
