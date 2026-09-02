/// A WhatsApp chat thread with one customer.
class WaConversation {
  const WaConversation({
    required this.id,
    required this.waId,
    required this.name,
    this.contactId,
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastInboundAt,
    this.unreadCount = 0,
    this.withinWindow = false,
  });

  final int id;
  final String waId; // customer number, digits only
  final int? contactId;
  final String name;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? lastInboundAt;
  final int unreadCount;

  /// Whether we can still send free-form messages (customer messaged < 24h ago).
  final bool withinWindow;

  String get displayName => name.isNotEmpty ? name : waId;

  factory WaConversation.fromJson(Map<String, dynamic> json) {
    return WaConversation(
      id: _int(json['id']),
      waId: json['waId']?.toString() ?? '',
      contactId: json['contactId'] == null ? null : _int(json['contactId']),
      name: json['name']?.toString() ?? '',
      lastMessage: json['lastMessage']?.toString() ?? '',
      lastMessageAt: _date(json['lastMessageAt']),
      lastInboundAt: _date(json['lastInboundAt']),
      unreadCount: _int(json['unreadCount']),
      withinWindow: json['withinWindow'] == true,
    );
  }

  WaConversation copyWith({int? unreadCount, bool? withinWindow, String? lastMessage}) {
    return WaConversation(
      id: id,
      waId: waId,
      contactId: contactId,
      name: name,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt,
      lastInboundAt: lastInboundAt,
      unreadCount: unreadCount ?? this.unreadCount,
      withinWindow: withinWindow ?? this.withinWindow,
    );
  }

  static int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
  static DateTime? _date(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
}
