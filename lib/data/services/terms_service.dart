import 'package:flutter/foundation.dart';

import '../../core/config/supabase_config.dart';

class TermsService {
  const TermsService();

  Future<Map<String, dynamic>?> fetchLatest() => supabase
      .from('legal_documents')
      .select()
      .eq('type', 'terms')
      .lte('published_at', DateTime.now().toUtc().toIso8601String())
      .order('published_at', ascending: false)
      .limit(1)
      .maybeSingle();

  Future<List<dynamic>> fetchPending() async {
    if (supabase.auth.currentUser == null) return [];
    return await supabase.rpc('pending_terms') as List<dynamic>;
  }

  Future<void> insertAcceptance(String documentId) async {
    await supabase.from('legal_acceptances').insert({
      'user_id': supabase.auth.currentUser!.id,
      'document_id': documentId,
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
    });
  }
}