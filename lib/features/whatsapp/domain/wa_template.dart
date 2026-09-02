/// An approved WhatsApp message template (from Meta), usable for cold outreach.
class WaTemplate {
  const WaTemplate({
    required this.name,
    required this.language,
    this.status = '',
    this.category = '',
    this.body = '',
    this.headerFormat = 'NONE',
  });

  final String name;
  final String language;
  final String status; // APPROVED | PENDING | REJECTED
  final String category;
  final String body; // the BODY component text (may contain {{1}} placeholders)
  final String headerFormat; // NONE | TEXT | IMAGE | VIDEO | DOCUMENT

  bool get isApproved => status.toUpperCase() == 'APPROVED';

  /// Whether this template expects an image in its header component.
  bool get hasImageHeader => headerFormat.toUpperCase() == 'IMAGE';

  /// Number of {{n}} placeholders in the body that need filling.
  int get placeholderCount {
    final matches = RegExp(r'\{\{\s*\d+\s*\}\}').allMatches(body);
    return matches.length;
  }

  factory WaTemplate.fromJson(Map<String, dynamic> json) => WaTemplate(
        name: json['name']?.toString() ?? '',
        language: json['language']?.toString() ?? 'en_US',
        status: json['status']?.toString() ?? '',
        category: json['category']?.toString() ?? '',
        body: json['body']?.toString() ?? '',
        headerFormat: json['headerFormat']?.toString() ?? 'NONE',
      );
}
