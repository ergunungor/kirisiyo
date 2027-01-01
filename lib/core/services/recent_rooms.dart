import 'dart:convert';

import 'local_storage_service.dart';

/// Bu cihazda girilmiş bir oda ve o odada kim olduğun.
class RecentRoom {
  const RecentRoom({
    required this.code,
    required this.name,
    required this.memberId,
    required this.memberName,
  });

  final String code;
  final String name;
  final String memberId;
  final String memberName;

  Map<String, String> toJson() => {
    'code': code,
    'name': name,
    'memberId': memberId,
    'memberName': memberName,
  };

  static RecentRoom fromJson(Map<String, dynamic> json) => RecentRoom(
    code: json['code'] as String,
    name: json['name'] as String,
    memberId: json['memberId'] as String,
    memberName: json['memberName'] as String,
  );
}

/// Son girilen odalar, en yenisi başta.
class RecentRooms {
  RecentRooms._();

  static const _key = 'recent_rooms';
  static const _limit = 10;

  static List<RecentRoom> all() => [
    for (final raw in LocalStorageService.getStringList(_key) ?? <String>[])
      RecentRoom.fromJson(jsonDecode(raw) as Map<String, dynamic>),
  ];

  static String? memberIdFor(String code) =>
      all().where((r) => r.code == code).firstOrNull?.memberId;

  static Future<void> save(RecentRoom room) =>
      _write([room, ...all().where((r) => r.code != room.code)]);

  static Future<void> remove(String code) =>
      _write([...all().where((r) => r.code != code)]);

  /// Listeden kaldırılan odayı eski sırasına geri koyar.
  static Future<void> insert(int index, RecentRoom room) {
    final rooms = all().where((r) => r.code != room.code).toList();
    rooms.insert(index.clamp(0, rooms.length), room);
    return _write(rooms);
  }

  static Future<void> clear() => LocalStorageService.remove(_key);

  static Future<void> _write(List<RecentRoom> rooms) =>
      LocalStorageService.setStringList(_key, [
        for (final r in rooms.take(_limit)) jsonEncode(r.toJson()),
      ]);
}
