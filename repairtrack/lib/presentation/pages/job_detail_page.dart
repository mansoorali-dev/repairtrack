import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../cubits/job_detail_cubit.dart';

class JobDetailPage extends StatelessWidget {
  const JobDetailPage({super.key, required this.jobId, required this.user});
  final String jobId;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => JobDetailCubit(jobId),
      child: _View(user: user),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.user});
  final AppUser user;

  void _show(BuildContext context, String? error) {
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JobDetailCubit>();
    return BlocBuilder<JobDetailCubit, JobDetail?>(
      builder: (context, d) {
        if (d == null) {
          return Scaffold(
              appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
        }
        final j = d.job;
        return Scaffold(
          appBar: AppBar(title: Text(j.deviceModel)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (j.hasConflict) _conflictCard(context, j, cubit),
              Text(j.customerName, style: Theme.of(context).textTheme.titleLarge),
              Text(j.customerPhone),
              const SizedBox(height: 8),
              Row(children: [
                Text('Code: ${j.trackingCode}'),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () => Clipboard.setData(ClipboardData(text: j.trackingCode)),
                ),
              ]),
              Text('Fault: ${j.fault}'),
              Text('Technician: ${j.technician ?? 'not assigned'}'),
              const Divider(height: 24),
              Text('Estimate: ${money(j.estimate)}  ${j.approved ? '(approved)' : '(not approved)'}'),
              Text('Paid: ${money(d.paid)}'),
              Text('Balance: ${money(d.balance)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if (j.photoPath != null && File(j.photoPath!).existsSync())
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Image.file(File(j.photoPath!), height: 180))
              else if (j.photoUrl != null)
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Image.network(j.photoUrl!, height: 180,
                        errorBuilder: (_, __, ___) => const Text('Photo not available offline'))),
              const Divider(height: 24),
              Text('Status', style: Theme.of(context).textTheme.titleMedium),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in JobStatus.values)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: j.status == s,
                      onSelected: j.hasConflict
                          ? null
                          : (_) async => _show(context, await cubit.changeStatus(s)),
                    ),
                ],
              ),
              if (j.status == JobStatus.ready)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.message),
                    label: const Text('Tell customer it is ready'),
                    onPressed: () => _notify(context, j),
                  ),
                ),
              if (user.isOwner && !j.hasConflict) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('Estimate / technician'),
                    onPressed: () => _editDialog(context, cubit, j),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.payments),
                    label: const Text('Add payment'),
                    onPressed: () => _paymentDialog(context, cubit),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.archive),
                    label: const Text('Archive'),
                    onPressed: () async {
                      final e = await cubit.archive();
                      if (!context.mounted) return;
                      e == null ? Navigator.pop(context) : _show(context, e);
                    },
                  ),
                ]),
              ],
              const Divider(height: 24),
              Text('Status history', style: Theme.of(context).textTheme.titleMedium),
              for (final h in d.history)
                ListTile(
                    dense: true,
                    leading: const Icon(Icons.history),
                    title: Text(h.status.label),
                    subtitle: Text(dateTimeText(h.at))),
              const SizedBox(height: 8),
              Text('Payments', style: Theme.of(context).textTheme.titleMedium),
              if (d.payments.isEmpty) const Text('No payments yet'),
              for (final p in d.payments)
                ListTile(
                    dense: true,
                    leading: const Icon(Icons.attach_money),
                    title: Text(money(p.amount)),
                    subtitle: Text(dateTimeText(p.at))),
            ],
          ),
        );
      },
    );
  }

  Widget _conflictCard(BuildContext context, RepairJob j, JobDetailCubit cubit) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Edit conflict', style: TextStyle(fontWeight: FontWeight.bold)),
          const Text('Someone else changed this job while you were offline.'),
          Text('Server copy - ${j.conflictSummary}'),
          Text('Your copy - Status: ${j.status.label}, estimate: ${money(j.estimate)}, '
              'technician: ${j.technician ?? '-'}'),
          const SizedBox(height: 8),
          if (user.isOwner)
            Row(children: [
              FilledButton(
                  onPressed: () => cubit.resolve(true), child: const Text('Keep mine')),
              const SizedBox(width: 8),
              OutlinedButton(
                  onPressed: () => cubit.resolve(false), child: const Text('Use server copy')),
            ])
          else
            const Text('Ask the owner to resolve this.'),
        ]),
      ),
    );
  }

  void _notify(BuildContext context, RepairJob j) {
    final text = Uri.encodeComponent(
        'Hello ${j.customerName}, your ${j.deviceModel} is ready for collection. Code: ${j.trackingCode}');
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.sms),
            title: const Text('Send SMS'),
            onTap: () {
              Navigator.pop(context);
              launchUrl(Uri.parse('sms:${j.customerPhone}?body=$text'));
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat),
            title: const Text('Send WhatsApp'),
            onTap: () {
              Navigator.pop(context);
              launchUrl(Uri.parse('https://wa.me/${whatsappNumber(j.customerPhone)}?text=$text'),
                  mode: LaunchMode.externalApplication);
            },
          ),
        ]),
      ),
    );
  }

  void _editDialog(BuildContext context, JobDetailCubit cubit, RepairJob j) {
    final est = TextEditingController(text: j.estimate.toStringAsFixed(0));
    final tech = TextEditingController(text: j.technician ?? '');
    var approved = j.approved;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setState) => AlertDialog(
          title: const Text('Estimate and technician'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: est,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Estimate (Rs)')),
            TextField(
                controller: tech,
                decoration: const InputDecoration(labelText: 'Technician name')),
            SwitchListTile(
              title: const Text('Customer approved'),
              value: approved,
              onChanged: (v) => setState(() => approved = v),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final e = await cubit.updateDetails(
                    double.tryParse(est.text) ?? 0, tech.text, approved);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) _show(context, e);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _paymentDialog(BuildContext context, JobDetailCubit cubit) {
    final amount = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add payment'),
        content: TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount (Rs)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final e = await cubit.addPayment(double.tryParse(amount.text) ?? 0);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) _show(context, e);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
