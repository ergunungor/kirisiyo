import '../../../core/services/app_settings.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/base_repository.dart';
import '../../../core/utils/room_code_generator.dart';
import '../models/room_model.dart';

/// Oda repository arayüzü.
abstract interface class IRoomRepository {
  Future<RoomModel> createRoom({
    required String name,
    required List<String> memberNames,
    String currency,
  });

  Future<RoomModel> getRoomByCode(String code);

  Future<RoomModel> getRoomById(String id);

  Future<MemberModel> addMember({required String roomId, required String name});

  Future<MemberModel> updateMemberIban({
    required String memberId,
    required String iban,
  });

  Future<MemberModel> updateMemberPaymentInfo({
    required String memberId,
    String? fullName,
    String? iban,
  });

  Future<void> claimMember(String memberId);

  Future<void> deleteRoom(String roomId);
}

/// Oda repository implementasyonu.
base class RoomRepository extends BaseRepository implements IRoomRepository {
  const RoomRepository();

  static const _roomsTable = 'rooms';
  static const _membersTable = 'room_members';

  @override
  Future<RoomModel> createRoom({
    required String name,
    required List<String> memberNames,
    String currency = 'TRY',
  }) async {
    // Odalar yalnızca sunucudaki create_room() ile açılır (RLS).
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        final response = await client.rpc(
          'create_room',
          params: {
            'p_code': RoomCodeGenerator.generate(),
            'p_name': name,
            'p_member_names': memberNames,
            // TL'de gönderilmez: SQL güncellenmemiş sunucuda da çalışır.
            if (currency != 'TRY') 'p_currency': currency,
          },
        );
        return RoomModel.fromJson(response as Map<String, dynamic>);
      } on PostgrestException catch (e) {
        if (e.code == '23505') continue; // Kod kullanımda, yenisini dene
        throw BackendException(
          tr(
            'Oda oluşturulurken bir hata oluştu: $e',
            'Couldn\'t create the room: $e',
          ),
        );
      } catch (e) {
        throw BackendException(
          tr(
            'Oda oluşturulurken bir hata oluştu: $e',
            'Couldn\'t create the room: $e',
          ),
        );
      }
    }
    throw BackendException(
      tr(
        'Benzersiz oda kodu üretilemedi, lütfen tekrar deneyin.',
        'Couldn\'t generate a room code, please try again.',
      ),
    );
  }

  @override
  Future<RoomModel> getRoomByCode(String code) async {
    try {
      // join_room() kodu doğrular ve kullanıcıya bu odanın erişimini verir.
      final response = await client.rpc('join_room', params: {'p_code': code});

      if (response == null) {
        throw NotFoundException(
          tr('Bu kod ile bir oda bulunamadı.', 'No room found with this code.'),
        );
      }

      return RoomModel.fromJson(response as Map<String, dynamic>);
    } on RepositoryException {
      rethrow;
    } catch (e) {
      throw BackendException(
        tr(
          'Oda getirilirken bir hata oluştu: $e',
          'Couldn\'t load the room: $e',
        ),
      );
    }
  }

  @override
  Future<RoomModel> getRoomById(String id) async {
    try {
      final response =
          await client
              .from(_roomsTable)
              .select('*, room_members(*)')
              .eq('id', id)
              .maybeSingle();

      if (response == null) {
        throw NotFoundException(tr('Oda bulunamadı.', 'Room not found.'));
      }

      return RoomModel.fromJson(response);
    } on RepositoryException {
      rethrow;
    } catch (e) {
      throw BackendException(
        tr(
          'Oda getirilirken bir hata oluştu: $e',
          'Couldn\'t load the room: $e',
        ),
      );
    }
  }

  @override
  Future<MemberModel> addMember({
    required String roomId,
    required String name,
  }) async {
    try {
      final response =
          await client
              .from(_membersTable)
              .insert({
                'room_id': roomId,
                'name': name,
                'auth_user_id': client.auth.currentUser?.id,
              })
              .select()
              .single();

      return MemberModel.fromJson(response);
    } catch (e) {
      throw BackendException(
        tr(
          'Katılımcı eklenirken bir hata oluştu: $e',
          'Couldn\'t add the person: $e',
        ),
      );
    }
  }

  @override
  Future<MemberModel> updateMemberIban({
    required String memberId,
    required String iban,
  }) async {
    try {
      final response =
          await client
              .from(_membersTable)
              .update({'iban': iban})
              .eq('id', memberId)
              .select()
              .single();

      return MemberModel.fromJson(response);
    } catch (e) {
      throw BackendException(
        tr(
          'IBAN güncellenirken bir hata oluştu: $e',
          'Couldn\'t update the IBAN: $e',
        ),
      );
    }
  }

  @override
  Future<MemberModel> updateMemberPaymentInfo({
    required String memberId,
    String? fullName,
    String? iban,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      // Boş metin alanı siler; null ise dokunulmaz.
      if (fullName != null) {
        updateData['full_name'] = fullName.isEmpty ? null : fullName;
      }
      if (iban != null) updateData['iban'] = iban.isEmpty ? null : iban;

      final response =
          await client
              .from(_membersTable)
              .update(updateData)
              .eq('id', memberId)
              .select()
              .single();

      return MemberModel.fromJson(response);
    } catch (e) {
      throw BackendException(
        tr(
          'Ödeme bilgileri güncellenirken bir hata oluştu: $e',
          'Couldn\'t update payment details: $e',
        ),
      );
    }
  }

  @override
  Future<void> claimMember(String memberId) async {
    try {
      await client.rpc('claim_room_member', params: {'p_member_id': memberId});
    } catch (e) {
      throw BackendException(
        tr('Üyelik doğrulanamadı: $e', 'Couldn\'t verify membership: $e'),
      );
    }
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    // Yetki sunucuda denetlenir: yalnızca odayı kuran silebilir.
    await client.rpc('delete_room', params: {'p_room_id': roomId});
  }
}
