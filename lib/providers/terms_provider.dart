import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/legal_document_model.dart';
import '../data/repositories/terms_repository.dart';
import 'auth_provider.dart';

final termsRepositoryProvider = Provider((ref) => const TermsRepository());

final latestTermsProvider = FutureProvider<LegalDocumentModel?>(
  (ref) => ref.watch(termsRepositoryProvider).latest(),
);

final pendingTermsProvider = FutureProvider<LegalDocumentModel?>((ref) {
  ref.watch(authStateProvider.select((a) => a.value?.session?.user.id));
  return ref.watch(termsRepositoryProvider).pending();
});