import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../cubits/jobs_cubit.dart';
import 'job_detail_page.dart';
import 'new_job_page.dart';

class JobsPage extends StatelessWidget {
  const JobsPage({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: user.isOwner
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New job'),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NewJobPage())),
            )
          : null,
      body: BlocBuilder<JobsCubit, JobsState>(
        builder: (context, s) {
          final jobs = s.visible;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search name, phone, code or device',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: context.read<JobsCubit>().search,
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: s.filter == null,
                        onSelected: (_) => context.read<JobsCubit>().setFilter(null),
                      ),
                    ),
                    for (final st in JobStatus.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(st.label),
                          selected: s.filter == st,
                          onSelected: (_) => context.read<JobsCubit>().setFilter(st),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: s.loading
                    ? const Center(child: CircularProgressIndicator())
                    : jobs.isEmpty
                        ? Center(
                            child: Text(user.isOwner
                                ? 'No jobs yet. Tap "New job".'
                                : 'No jobs assigned to ${user.name}.'))
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 80),
                            itemCount: jobs.length,
                            itemBuilder: (_, i) => _JobTile(job: jobs[i], user: user),
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.user});
  final RepairJob job;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        title: Text('${job.deviceModel} - ${job.customerName}'),
        subtitle: Text('${job.fault}\n${job.trackingCode}  |  ${money(job.estimate)}'),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (job.hasConflict) const Icon(Icons.warning, color: Colors.red),
            Chip(label: Text(job.status.label, style: const TextStyle(fontSize: 11))),
          ],
        ),
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => JobDetailPage(jobId: job.id, user: user))),
      ),
    );
  }
}
