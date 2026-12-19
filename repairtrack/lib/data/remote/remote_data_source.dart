// DATA LAYER - the only file that talks to Supabase tables/storage/RPC.
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class RemoteDataSource {
  RemoteDataSource(this._client);
  final SupabaseClient _client;

  Future<void> upsert(String table, Map<String, dynamic> json,
      {bool ignoreDuplicates = false}) async {
    await _client.from(table).upsert(json, onConflict: 'id', ignoreDuplicates: ignoreDuplicates);
  }

  Future<Map<String, dynamic>?> findById(String table, String id) =>
      _client.from(table).select().eq('id', id).maybeSingle();

  Future<List<Map<String, dynamic>>> all(String table) async {
    final rows = await _client.from(table).select();
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> uploadPhoto(File file, String jobId) async {
    final path = '$jobId.jpg';
    await _client.storage
        .from('job-photos')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));
    return _client.storage.from('job-photos').getPublicUrl(path);
  }

  Future<List<Map<String, dynamic>>> trackJob(String code) async {
    final res = await _client.rpc('track_job', params: {'code': code});
    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<bool> approveEstimate(String code) async {
    final res = await _client.rpc('approve_estimate', params: {'code': code});
    return res == true;
  }
}
