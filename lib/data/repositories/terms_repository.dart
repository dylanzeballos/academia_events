import '../models/legal_document_model.dart';
import '../services/terms_service.dart';

class TermsRepository {
  const TermsRepository({TermsService? service})
      : _service = service ?? const TermsService();

  final TermsService _service;

  Future<LegalDocumentModel?> latest() async {
    final json = await _service.fetchLatest();
    return json == null ? null : LegalDocumentModel.fromJson(json);
  }

  Future<LegalDocumentModel?> pending() async {
    final rows = await _service.fetchPending();
    return rows.isEmpty
        ? null
        : LegalDocumentModel.fromJson(rows.first as Map<String, dynamic>);
  }

  Future<void> accept(String documentId) =>
      _service.insertAcceptance(documentId);
}