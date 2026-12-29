class LegalDocumentModel {
  const LegalDocumentModel({
    required this.id,
    required this.version,
    required this.content,
  });

  final String id;
  final String version;
  final String content;

  factory LegalDocumentModel.fromJson(Map<String, dynamic> json) =>
      LegalDocumentModel(
        id: json['id'] as String,
        version: json['version'] as String,
        content: json['content'] as String,
      );
}