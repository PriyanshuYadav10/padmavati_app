/// Contact domain model. Mirrors the backend Contact schema.
class Contact {
  const Contact({
    this.id,
    required this.name,
    required this.phone,
    this.location = '',
    this.city = '',
    this.businessType = '',
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  final String? id;
  final String name;
  final String phone;
  final String location;
  final String city;
  final String businessType;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: (json['id'] ?? json['_id'])?.toString(),
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      businessType: json['businessType']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  /// Body for create/update requests (server controls id & timestamps).
  Map<String, dynamic> toRequestBody() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'location': location.trim(),
        'city': city.trim(),
        'businessType': businessType.trim(),
        'notes': notes.trim(),
      };

  Contact copyWith({
    String? id,
    String? name,
    String? phone,
    String? location,
    String? city,
    String? businessType,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      city: city ?? this.city,
      businessType: businessType ?? this.businessType,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Concatenated haystack for client-side instant filtering.
  String get searchHaystack =>
      [name, phone, location, city, businessType, notes].join(' ').toLowerCase();

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
