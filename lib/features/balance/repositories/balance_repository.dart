import '../../../core/services/app_settings.dart';
import '../../../core/services/base_repository.dart';
import '../models/balance_model.dart';

/// Bakiye repository arayüzü.
///
/// Developer 5 (Backend & Balance Engine) bu arayüzü implemente eder.
abstract interface class IBalanceRepository {
  /// Bir oda için tüm üyelerin bakiyelerini hesaplar.
  Future<List<BalanceModel>> calculateBalances(String roomId);

  /// Minimum transfer sayısıyla ödeme tavsiyelerini hesaplar.
  Future<List<SettlementModel>> calculateSettlements(String roomId);

  /// Belirli bir üyenin net bakiyesini döner.
  Future<BalanceModel> getMemberBalance({
    required String roomId,
    required String memberId,
  });

  /// Gerçekleşen bir ödemeyi kaydeder (borç kapatma).
  Future<void> recordPayment({
    required String roomId,
    required String fromMemberId,
    required String toMemberId,
    required double amount,
  });
}

/// Bakiye repository implementasyonu.
///
/// Net bakiyeler ve "kim kime ne gönderecek" listesi veritabanındaki
/// `room_balances` fonksiyonunda hesaplanır (bkz. database/migrations),
/// böylece bütün istemciler aynı sonucu okur.
base class BalanceRepository extends BaseRepository
    implements IBalanceRepository {
  const BalanceRepository();

  static const _settlementsTable = 'settlements';

  Future<Map<String, dynamic>> _loadRoomBalances(String roomId) async {
    try {
      final response = await client.rpc(
        'room_balances',
        params: {'p_room_id': roomId},
      );
      return response as Map<String, dynamic>;
    } catch (e) {
      throw BackendException(tr('Bakiye verileri okunamadı: $e', 'Couldn\'t read balances: $e'));
    }
  }

  List<SettlementModel> _parseTransfers(Map<String, dynamic> data) {
    return (data['transfers'] as List)
        .map(
          (t) => SettlementModel(
            fromMemberId: t['from_member_id'] as String,
            fromMemberName: t['from_name'] as String,
            toMemberId: t['to_member_id'] as String,
            toMemberName: t['to_name'] as String,
            amount: (t['amount'] as num).toDouble(),
          ),
        )
        .toList();
  }

  /// Kişi başı toplam harcama payı (v_member_share görünümü).
  Future<Map<String, double>> _loadShares(String roomId) async {
    try {
      final rows = await client
          .from('v_member_share')
          .select('member_id, total_share')
          .eq('room_id', roomId);
      return {
        for (final row in rows as List)
          row['member_id'] as String: (row['total_share'] as num).toDouble(),
      };
    } catch (e) {
      throw BackendException(
        tr('Harcama toplamları okunamadı: $e', 'Couldn\'t read totals: $e'),
      );
    }
  }

  @override
  Future<List<BalanceModel>> calculateBalances(String roomId) async {
    final data = await _loadRoomBalances(roomId);
    final shares = await _loadShares(roomId);
    final debtRecords =
        _parseTransfers(data)
            .map(
              (s) => DebtRecord(
                fromMemberId: s.fromMemberId,
                fromMemberName: s.fromMemberName,
                toMemberId: s.toMemberId,
                toMemberName: s.toMemberName,
                amount: s.amount,
              ),
            )
            .toList();

    return (data['balances'] as List).map((row) {
      final id = row['member_id'] as String;
      return BalanceModel(
        memberId: id,
        memberName: row['name'] as String,
        netBalance: (row['net'] as num).toDouble(),
        owes: debtRecords.where((d) => d.fromMemberId == id).toList(),
        isOwed: debtRecords.where((d) => d.toMemberId == id).toList(),
        totalSpent: shares[id] ?? 0,
      );
    }).toList();
  }

  @override
  Future<List<SettlementModel>> calculateSettlements(String roomId) async {
    return _parseTransfers(await _loadRoomBalances(roomId));
  }

  @override
  Future<BalanceModel> getMemberBalance({
    required String roomId,
    required String memberId,
  }) async {
    final balances = await calculateBalances(roomId);
    return balances.firstWhere(
      (b) => b.memberId == memberId,
      orElse: () => throw NotFoundException(tr('Üye bakiyesi bulunamadı.', 'Member balance not found.')),
    );
  }

  @override
  Future<void> recordPayment({
    required String roomId,
    required String fromMemberId,
    required String toMemberId,
    required double amount,
  }) async {
    try {
      await client.from(_settlementsTable).insert({
        'room_id': roomId,
        'from_member_id': fromMemberId,
        'to_member_id': toMemberId,
        'amount': amount,
      });
    } on RepositoryException {
      rethrow;
    } catch (e) {
      throw BackendException(tr('Ödeme kaydedilirken bir hata oluştu: $e', 'Couldn\'t record the payment: $e'));
    }
  }
}
