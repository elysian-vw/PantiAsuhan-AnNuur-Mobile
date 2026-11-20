// lib/data/repositories/donation_repository.dart

import 'dart:convert';
import 'dart:math';

import 'package:annuur_mobile/core/services/auth_storage.dart';
import 'package:annuur_mobile/core/services/api_client.dart';
import 'package:annuur_mobile/data/models/donation_models.dart';

class DonationRepository {
  DonationRepository._();

  static Future<List<DonationCategoryModel>> getCategories() async {
    final body = await ApiClient.get(
      '/references/donation-categories',
      auth: false,
    );
    final List data = body['data'] as List;
    return data
        .map((e) => DonationCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<({List<int> presets, int minimumNominal})>
  getNominalPresets() async {
    final body = await ApiClient.get(
      '/references/nominal-presets',
      auth: false,
    );
    final rawPresets = body['presets'] as List?;
    final presets =
        rawPresets
            ?.map((e) => (e as num).toInt())
            .where((v) => v > 0)
            .toList() ??
        const <int>[];
    final minimumNominal = (body['minimum_nominal'] as num?)?.toInt() ?? 5000;
    return (presets: presets, minimumNominal: minimumNominal);
  }

  static Future<Map<String, String>> getSavedGuestIdentity() async {
    try {
      final raw = await AuthStorage.readGuestIdentity();
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveGuestIdentity({
    required String nama,
    required String whatsapp,
    String? email,
  }) async {
    await AuthStorage.writeGuestIdentity(
      jsonEncode({
        'nama': nama,
        'whatsapp': whatsapp,
        if (email != null && email.isNotEmpty) 'email': email,
      }),
    );
  }

  static Future<List<DonationModel>> getLocalGuestDonations() async {
    try {
      final raw = await AuthStorage.readGuestDonations();
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => DonationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveLocalGuestDonation(DonationModel donation) async {
    final current = await getLocalGuestDonations();
    final idx = current.indexWhere((d) => d.id == donation.id);
    if (idx >= 0) {
      final existingToken = current[idx].guestToken;
      final mergedJson = donation.toJson();
      if (mergedJson['guest_token'] == null && existingToken != null) {
        mergedJson['guest_token'] = existingToken;
      }
      current[idx] = DonationModel.fromJson(mergedJson);
    } else {
      current.insert(0, donation);
    }
    await AuthStorage.writeGuestDonations(
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
  }

  static Future<String?> _findGuestTokenForId(int donationId) async {
    final list = await getLocalGuestDonations();
    for (final item in list) {
      if (item.id == donationId &&
          item.guestToken != null &&
          item.guestToken!.isNotEmpty) {
        return item.guestToken;
      }
    }
    return null;
  }

  static Future<Map<String, dynamic>> createGuestDonation({
    required String nama,
    required String whatsapp,
    String? email,
    required int kategoriId,
    required int nominal,
    String? catatan,
  }) async {
    final payload = <String, dynamic>{
      'nama': nama,
      'whatsapp': whatsapp,
      if (email != null && email.isNotEmpty) 'email': email,
      'kategori_donasi_id': kategoriId,
      'nominal': nominal,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
    };

    final fingerprint = jsonEncode(['guest:$whatsapp', payload]);
    final pending = Map<String, dynamic>.from(
      jsonDecode(await AuthStorage.readPendingDonations() ?? '{}') as Map,
    );
    final random = Random.secure();
    final key =
        pending[fingerprint] as String? ??
        List.generate(
          32,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
    pending[fingerprint] = key;
    await AuthStorage.writePendingDonations(jsonEncode(pending));

    final result = await ApiClient.post(
      '/guest/donations',
      auth: false,
      body: {...payload, 'idempotency_key': key},
    );
    if (result['data'] is! Map || (result['data'] as Map)['id'] is! int) {
      throw const ApiException(
        statusCode: 502,
        message:
            'Hasil donasi belum dapat dipastikan. Coba lagi untuk memeriksa transaksi yang sama.',
      );
    }
    pending.remove(fingerprint);
    await AuthStorage.writePendingDonations(jsonEncode(pending));

    final model = DonationModel.fromJson(
      result['data'] as Map<String, dynamic>,
    );
    await saveLocalGuestDonation(model);
    await saveGuestIdentity(nama: nama, whatsapp: whatsapp, email: email);
    return result;
  }

  static Future<Map<String, dynamic>> createDonation({
    required int kategoriId,
    required int nominal,
    String? catatan,
  }) async {
    final payload = <String, dynamic>{
      'kategori_donasi_id': kategoriId,
      'nominal': nominal,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
    };
    // Persist the key before sending. Retrying after a timeout or app restart
    // resolves the original order, even after the old 15-second window.
    final fingerprint = jsonEncode([
      await AuthStorage.getOwnerId() ?? await AuthStorage.getToken(),
      payload,
    ]);
    final pending = Map<String, dynamic>.from(
      jsonDecode(await AuthStorage.readPendingDonations() ?? '{}') as Map,
    );
    final random = Random.secure();
    final key =
        pending[fingerprint] as String? ??
        List.generate(
          32,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
    pending[fingerprint] = key;
    await AuthStorage.writePendingDonations(jsonEncode(pending));
    final result = await ApiClient.post(
      '/donations',
      auth: true,
      body: {...payload, 'idempotency_key': key},
    );
    if (result['data'] is! Map || (result['data'] as Map)['id'] is! int) {
      throw const ApiException(
        statusCode: 502,
        message: 'Hasil donasi belum dapat dipastikan. Coba lagi untuk memeriksa transaksi yang sama.',
      );
    }
    pending.remove(fingerprint);
    await AuthStorage.writePendingDonations(jsonEncode(pending));
    return result;
  }

  static Future<PaginatedDonations> getDonations({
    int page = 1,
    String? status,
    int? year,
  }) async {
    final query = <String, dynamic>{'page': page};
    if (status != null) query['status'] = status;
    if (year != null) query['year'] = year;

    final body = await ApiClient.get('/donations', auth: true, query: query);
    return PaginatedDonations.fromJson(body);
  }

  static Future<DonationModel> getDonation(int id) async {
    final hasToken = await AuthStorage.hasToken();
    if (!hasToken) {
      final list = await getLocalGuestDonations();
      DonationModel? localMatch;
      for (final item in list) {
        if (item.id == id) {
          localMatch = item;
          break;
        }
      }
      final guestToken = localMatch?.guestToken;
      if (guestToken != null && guestToken.isNotEmpty) {
        try {
          return await getGuestDonation(guestToken);
        } catch (_) {
          if (localMatch != null) return localMatch;
          rethrow;
        }
      }
      if (localMatch != null) return localMatch;
    }
    final body = await ApiClient.get('/donations/$id', auth: true);
    return DonationModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  static Future<DonationModel> getGuestDonation(String token) async {
    final body = await ApiClient.get('/guest/donations/$token', auth: false);
    final model = DonationModel.fromJson(body['data'] as Map<String, dynamic>);
    await saveLocalGuestDonation(model);
    return model;
  }

  static Future<DonationSummaryModel> getSummary() async {
    final body = await ApiClient.get('/donations/summary', auth: true);
    return DonationSummaryModel.fromJson(body);
  }

  static Future<Map<String, dynamic>> getPaymentStatus(int donationId) async {
    final hasToken = await AuthStorage.hasToken();
    if (!hasToken) {
      final guestToken = await _findGuestTokenForId(donationId);
      if (guestToken != null) {
        return ApiClient.get(
          '/guest/donations/$guestToken/status',
          auth: false,
        );
      }
    }
    return ApiClient.get('/donations/$donationId/status', auth: true);
  }

  static Future<Map<String, dynamic>> preparePayment(int donationId) async {
    final hasToken = await AuthStorage.hasToken();
    if (!hasToken) {
      final guestToken = await _findGuestTokenForId(donationId);
      if (guestToken != null) {
        return ApiClient.post('/guest/donations/$guestToken/pay', auth: false);
      }
    }
    return ApiClient.post('/donations/$donationId/pay', auth: true);
  }

  static Future<DonationModel> cancelDonation(int donationId) async {
    final hasToken = await AuthStorage.hasToken();
    if (!hasToken) {
      final guestToken = await _findGuestTokenForId(donationId);
      if (guestToken != null) {
        final body = await ApiClient.post(
          '/guest/donations/$guestToken/cancel',
          auth: false,
        );
        final model = DonationModel.fromJson(
          body['data'] as Map<String, dynamic>,
        );
        await saveLocalGuestDonation(model);
        return model;
      }
    }
    final body = await ApiClient.post(
      '/donations/$donationId/cancel',
      auth: true,
    );
    return DonationModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
