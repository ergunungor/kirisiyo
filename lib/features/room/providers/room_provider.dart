import '../../../core/services/app_settings.dart';
import '../../../core/services/recent_rooms.dart';
import '../../../core/services/base_repository.dart';
import 'package:flutter/foundation.dart';
import '../models/room_model.dart';
import '../repositories/room_repository.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/services/local_storage_service.dart';

/// Oda yönetimi state enum'u.
enum RoomStatus { idle, loading, success, error }

/// Oda yönetimi provider'ı.
///
/// Developer 2 (Room Management) bu provider'ı yönetir.
///
/// Sorumluluklar:
///   - Oda oluşturma flow'u
///   - Odaya katılma flow'u
///   - Aktif oda/üye state'ini tutmak
///   - Local storage ile session yönetimi
class RoomProvider extends ChangeNotifier {
  RoomProvider({IRoomRepository? roomRepository})
    : _roomRepository = roomRepository ?? const RoomRepository();

  final IRoomRepository _roomRepository;

  // ── State ─────────────────────────────────────────────────────────────────

  RoomStatus _status = RoomStatus.idle;
  RoomStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == RoomStatus.loading;
  bool get hasError => _status == RoomStatus.error;

  /// Mevcut aktif oda
  RoomModel? _currentRoom;
  RoomModel? get currentRoom => _currentRoom;

  /// Mevcut aktif üye (giriş yapılan kimlik)
  MemberModel? _currentMember;
  MemberModel? get currentMember => _currentMember;

  /// Oda oluşturma flow'unda kullanılacak üye isim listesi
  List<String> _pendingMemberNames = [];
  List<String> get pendingMemberNames => List.unmodifiable(_pendingMemberNames);

  /// Üretilen oda kodu (paylaşım için)
  String? _generatedRoomCode;
  String? get generatedRoomCode => _generatedRoomCode;

  /// Tutarlar her zaman açık odanın biriminde yazılır.
  @override
  void notifyListeners() {
    CurrencyFormatter.code =
        _currentRoom?.currency ?? AppConstants.defaultCurrency;
    super.notifyListeners();
  }

  // ── Aksiyon Metodları ────────────────────────────────────────────────────

  /// Oda oluşturma flow'unda üye ismi ekler.
  void addMemberName(String name) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    if (_pendingMemberNames.length >= AppConstants.maxParticipants) return;

    // Aynı ismin eklenmesini engelleme (Büyük/küçük harf duyarsız)
    final isDuplicate = _pendingMemberNames.any(
      (existing) => existing.toLowerCase() == trimmedName.toLowerCase(),
    );

    if (isDuplicate) {
      _setError(
        tr(
          'Bu isim zaten listeye eklenmiş.',
          'This name is already on the list.',
        ),
      );
      return;
    }

    _pendingMemberNames = [..._pendingMemberNames, trimmedName];
    notifyListeners();
  }

  /// Oda oluşturma flow'unda üye ismini kaldırır.
  void removeMemberName(int index) {
    if (index < 0 || index >= _pendingMemberNames.length) return;
    final updated = [..._pendingMemberNames];
    updated.removeAt(index);
    _pendingMemberNames = updated;
    notifyListeners();
  }

  /// Pending üye listesini temizler.
  void clearPendingMembers() {
    _pendingMemberNames = [];
    notifyListeners();
  }

  /// "Oda oluştur" formunu temiz başlatır (bildirim göndermez).
  void startNewRoom() {
    _generatedRoomCode = null;
    _pendingMemberNames = [];
    _errorMessage = null;
    _status = RoomStatus.idle;
  }

  /// Yeni oda oluşturur.
  Future<void> createRoom({
    required String name,
    required List<String> memberNames,
    String currency = AppConstants.defaultCurrency,
  }) async {
    _setLoading();

    try {
      final room = await _roomRepository.createRoom(
        name: name,
        memberNames: memberNames,
        currency: currency,
      );
      _currentRoom = room;
      _generatedRoomCode = room.code;
      await LocalStorageService.setString(
        AppConstants.prefCurrentRoomCode,
        room.code,
      );
      _setSuccess();
    } catch (e) {
      _setError(e.toString());
    }
  }

  /// Oda koduna göre odayı yükler ve varsa önceden seçilmiş üyeyi eşleştirir.
  Future<void> loadRoomByCode(String code) async {
    // Oda zaten elimizdeyse hemen göster, arkada tazele.
    if (_currentRoom?.code != code) _setLoading();

    try {
      final room = await _roomRepository.getRoomByCode(code);
      _currentRoom = room;

      // Bu odada daha önce kim olduğunu hatırla.
      final savedMemberId =
          RecentRooms.memberIdFor(room.code) ??
          LocalStorageService.getString(AppConstants.prefCurrentMemberId);
      _currentMember =
          room.members.where((m) => m.id == savedMemberId).firstOrNull;
      if (_currentMember != null) await _remember();

      _setSuccess();
    } on NotFoundException catch (e) {
      await RecentRooms.remove(code); // silinmiş oda listede kalmasın
      _setError(e.toString());
    } catch (e) {
      _setError(e.toString());
    }
  }

  /// Aktif üyeyi seçer.
  Future<void> selectMember(MemberModel member) async {
    try {
      await _roomRepository.claimMember(member.id);
    } catch (e) {
      debugPrint('claimMember hatası: $e');
    }
    _currentMember = member;
    await _remember();
    notifyListeners();
  }

  Future<void> updateMyPaymentInfo({String? fullName, String? iban}) async {
    if (_currentMember == null) return;

    // _setLoading kullanmıyoruz çünkü ekranın yeniden yüklenmesini (loading spinner) istemiyoruz
    // Sadece veri güncellensin, UI'da reaktif olarak değişsin.
    try {
      await _roomRepository.updateMemberPaymentInfo(
        memberId: _currentMember!.id,
        fullName: fullName,
        iban: iban,
      );

      // 1. Güncel veriyi modelden kopya alarak güncelle
      _currentMember = _currentMember!.copyWith(fullName: fullName, iban: iban);

      // 2. Odanın içindeki üyeyi de bul ve güncelle (Önemli!)
      if (_currentRoom != null) {
        final updatedMembers =
            _currentRoom!.members.map((m) {
              if (m.id == _currentMember!.id) {
                return m.copyWith(fullName: fullName, iban: iban);
              }
              return m;
            }).toList();

        _currentRoom = _currentRoom!.copyWith(members: updatedMembers);
      }

      notifyListeners(); // Arayüzün güncellenmesini tetikleyelim
    } catch (e) {
      // Hata durumunda sessiz kalabiliriz veya log atabiliriz
      debugPrint('Ödeme bilgisi güncellenemedi: $e');
    }
  }

  /// Provider state'ini sıfırlar.
  void reset() {
    _status = RoomStatus.idle;
    _errorMessage = null;
    _currentRoom = null;
    _currentMember = null;
    _pendingMemberNames = [];
    _generatedRoomCode = null;
    notifyListeners();
  }

  /// Odayı veritabanından herkes için siler. Silinemezse hata fırlatır.
  Future<void> deleteRoom() async {
    final room = _currentRoom;
    if (room == null) return;
    await _roomRepository.deleteRoom(room.id);
    await leaveRoom();
  }

  /// Odadan çıkar: local session bilgisini temizler ve state'i sıfırlar.
  Future<void> leaveRoom() async {
    final code = _currentRoom?.code;
    if (code != null) await RecentRooms.remove(code);
    await LocalStorageService.remove(AppConstants.prefCurrentRoomCode);
    await LocalStorageService.remove(AppConstants.prefCurrentMemberId);
    reset();
  }

  // ── Private Yardımcı Metodlar ─────────────────────────────────────────────

  /// Odayı hem "açık oda" hem de "son odalar" olarak kaydeder.
  Future<void> _remember() async {
    final room = _currentRoom;
    final member = _currentMember;
    if (room == null || member == null) return;
    await LocalStorageService.setString(
      AppConstants.prefCurrentRoomCode,
      room.code,
    );
    await LocalStorageService.setString(
      AppConstants.prefCurrentMemberId,
      member.id,
    );
    await RecentRooms.save(
      RecentRoom(
        code: room.code,
        name: room.name,
        memberId: member.id,
        memberName: member.name,
      ),
    );
  }

  void _setLoading() {
    _status = RoomStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setSuccess() {
    _status = RoomStatus.success;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _status = RoomStatus.error;
    _errorMessage = message;
    notifyListeners();
  }
}
