import 'package:equatable/equatable.dart';

/// Oda modeli.
///
/// Supabase [rooms] tablosuyla eşleşir.
/// Developer 2 (Room Management) bu modeli yönetir.
class RoomModel extends Equatable {
  const RoomModel({
    required this.id,
    required this.code,
    required this.name,
    required this.createdAt,
    this.members = const [],
    this.createdBy,
    this.currency = 'TRY',
  });

  final String id;

  /// 6 karakterli benzersiz oda kodu.
  final String code;

  final String name;
  final DateTime createdAt;
  final List<MemberModel> members;

  /// Odayı kuran anonim hesap; eski kayıtlarda boş olabilir.
  final String? createdBy;

  /// ISO para birimi kodu; oda kurulurken seçilir, değişmez.
  final String currency;

  // ── Serialization ─────────────────────────────────────────────────────────

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'] as String,
      code: json['room_code'] as String,
      name: json['room_name'] as String,
      createdBy: json['created_by'] as String?,
      currency: json['currency'] as String? ?? 'TRY',
      createdAt: DateTime.parse(json['created_at'] as String),
      members:
          (json['room_members'] as List<dynamic>?)
              ?.map((m) => MemberModel.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_code': code,
      'room_name': name,
      'currency': currency,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // ── Copy With ─────────────────────────────────────────────────────────────

  RoomModel copyWith({
    String? id,
    String? code,
    String? name,
    DateTime? createdAt,
    List<MemberModel>? members,
  }) {
    return RoomModel(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      members: members ?? this.members,
      createdBy: createdBy,
      currency: currency,
    );
  }

  @override
  List<Object?> get props => [id, code, name, createdAt, members, createdBy, currency];

  @override
  String toString() => 'RoomModel(code: $code, name: $name)';
}

/// Oda üyesi modeli.
///
/// Oda üyesi modeli.
///
class MemberModel extends Equatable {
  const MemberModel({
    required this.id,
    required this.roomId,
    required this.name,
    required this.joinedAt,
    this.fullName,
    this.iban,
  });

  final String id;
  final String roomId;
  final String name;
  final DateTime joinedAt;

  /// Üyenin ödeme için kayıtlı Ad Soyad'ı (isteğe bağlı).
  final String? fullName;

  /// Üyenin IBAN'ı (isteğe bağlı — henüz girmemiş olabilir).
  final String? iban;

  // ── Serialization ─────────────────────────────────────────────────────────

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    return MemberModel(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      name: json['name'] as String,
      joinedAt: DateTime.parse(json['created_at'] as String),
      fullName: json['full_name'] as String?,
      iban: json['iban'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'name': name,
      'created_at': joinedAt.toIso8601String(),
      'full_name': fullName,
      'iban': iban,
    };
  }

  // ── Copy With ─────────────────────────────────────────────────────────────

  MemberModel copyWith({
    String? id,
    String? roomId,
    String? name,
    DateTime? joinedAt,
    String? fullName,
    String? iban,
  }) {
    return MemberModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      name: name ?? this.name,
      joinedAt: joinedAt ?? this.joinedAt,
      fullName: fullName ?? this.fullName,
      iban: iban ?? this.iban,
    );
  }

  @override
  List<Object?> get props => [id, roomId, name, joinedAt, fullName, iban];

  @override
  String toString() => 'MemberModel(name: $name, fullName: $fullName)';
}
