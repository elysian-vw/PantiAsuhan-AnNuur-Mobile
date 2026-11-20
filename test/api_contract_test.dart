import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:annuur_mobile/core/services/api_client.dart';
import 'package:annuur_mobile/data/repositories/auth_repository.dart';
import 'package:annuur_mobile/data/repositories/donation_repository.dart';
import 'package:annuur_mobile/data/repositories/transparency_repository.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const user = {
    'id': 1,
    'name': 'Donatur',
    'email': 'donor@example.test',
    'role': 'donatur',
    'account_status': 'aktif',
  };
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('login reports a missing API endpoint without exception text', () async {
    ApiClient.setClient(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        return http.Response('<html>Not Found</html>', 404);
      }),
    );
    final provider = AuthProvider();
    await provider.login(email: 'donor@example.test', password: 'password');
    expect(provider.isAuthenticated, false);
    expect(provider.error, contains('Layanan login tidak ditemukan'));
    expect(provider.error, isNot(contains('ApiException')));
    expect(provider.isLoading, false);
    provider.dispose();
  });

  test('login preserves backend credential validation messages', () async {
    ApiClient.setClient(
      MockClient((request) async {
        return http.Response(
          jsonEncode({
            'message': 'Email, password, atau akses akun tidak sesuai.',
          }),
          422,
        );
      }),
    );
    final provider = AuthProvider();
    await provider.login(email: 'donor@example.test', password: 'wrong');
    expect(provider.error, 'Email, password, atau akses akun tidak sesuai.');
    expect(provider.isAuthenticated, false);
    provider.dispose();
  });

  test(
    'Laravel root login/profile responses preserve login and update profile',
    () async {
      ApiClient.setClient(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'token': 'test-token',
                'token_type': 'Bearer',
                'user': user,
                'donor': null,
              }),
              200,
            );
          }
          expect(request.headers['Authorization'], 'Bearer test-token');
          expect(request.url.path, endsWith('/profile'));
          if (request.method == 'PUT') {
            expect(jsonDecode(request.body)['nama'], 'Nama Baru');
          }
          return http.Response(jsonEncode({'user': user, 'donor': null}), 200);
        }),
      );
      final login = await AuthRepository.login(
        email: 'donor@example.test',
        password: 'password',
      );
      expect(login.token, 'test-token');
      final provider = AuthProvider();
      await provider.initialize();
      expect(provider.isAuthenticated, true);
      expect(
        await provider.updateProfile(
          name: 'Nama Baru',
          whatsapp: '081234567890',
        ),
        true,
      );
      provider.dispose();
    },
  );

  test('donation routes and root paginator/summary match Laravel', () async {
    ApiClient.setClient(
      MockClient((request) async {
        final path = request.url.path;
        Object body;
        if (path.endsWith('/references/donation-categories')) {
          body = {
            'data': [
              {'id': 1, 'nama': 'Umum'},
            ],
          };
        } else if (path.endsWith('/donations/summary')) {
          body = {
            'total_nominal_berhasil': '0.00',
            'total_nominal_formatted': 'Rp 0',
            'count_berhasil': 0,
            'count_menunggu': 0,
            'count_total': 0,
          };
        } else if (path.endsWith('/donations/17/status')) {
          body = {'donation_id': 17, 'status': 'Menunggu pembayaran'};
        } else if (path.endsWith('/donations/17/cancel')) {
          body = {
            'message': 'Pembayaran donasi berhasil dibatalkan.',
            'data': {
              'id': 17,
              'kode': 'DON-17',
              'nominal': '50000.00',
              'nominal_formatted': 'Rp 50.000',
              'status': 'Dibatalkan',
            },
          };
        } else {
          expect(path, endsWith('/donations'));
          body = {'data': [], 'current_page': 1, 'last_page': 1, 'total': 0};
        }
        return http.Response(jsonEncode(body), 200);
      }),
    );
    expect((await DonationRepository.getCategories()).single.nama, 'Umum');
    expect((await DonationRepository.getDonations()).total, 0);
    expect((await DonationRepository.getSummary()).countTotal, 0);
    expect(
      (await DonationRepository.getPaymentStatus(17))['status'],
      'Menunggu pembayaran',
    );
    final cancelled = await DonationRepository.cancelDonation(17);
    expect(cancelled.status, 'Dibatalkan');
    expect(cancelled.isCancelled, isTrue);
  });

  test(
    'guest can create donation without login and track status via token',
    () async {
      const sampleToken =
          'a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2';
      ApiClient.setClient(
        MockClient((request) async {
          expect(request.headers.containsKey('Authorization'), isFalse);
          final path = request.url.path;
          if (path.endsWith('/guest/donations') && request.method == 'POST') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            expect(payload['nama'], 'Budi Santoso');
            expect(payload['whatsapp'], '081234567890');
            return http.Response(
              jsonEncode({
                'message': 'Transaksi donasi berhasil dibuat.',
                'data': {
                  'id': 55,
                  'kode': 'DON-GUEST-55',
                  'guest_token': sampleToken,
                  'nama_donatur': 'Budi Santoso',
                  'whatsapp_donatur': '6281234567890',
                  'nominal': '75000.00',
                  'nominal_formatted': 'Rp 75.000',
                  'status': 'Menunggu pembayaran',
                  'donor_status': {
                    'jenis': 'biasa',
                    'status_verifikasi': 'none',
                  },
                },
              }),
              201,
            );
          }
          if (path.endsWith('/guest/donations/$sampleToken/status')) {
            return http.Response(
              jsonEncode({
                'donation_id': 55,
                'kode': 'DON-GUEST-55',
                'status': 'Berhasil',
                'donor_status': {
                  'jenis': 'biasa',
                  'status_verifikasi': 'pending',
                },
              }),
              200,
            );
          }
          expect(path, endsWith('/guest/donations/$sampleToken'));
          return http.Response(
            jsonEncode({
              'data': {
                'id': 55,
                'kode': 'DON-GUEST-55',
                'guest_token': sampleToken,
                'nama_donatur': 'Budi Santoso',
                'whatsapp_donatur': '6281234567890',
                'nominal': '75000.00',
                'nominal_formatted': 'Rp 75.000',
                'status': 'Berhasil',
                'donor_status': {
                  'jenis': 'biasa',
                  'status_verifikasi': 'pending',
                },
              },
            }),
            200,
          );
        }),
      );

      final created = await DonationRepository.createGuestDonation(
        nama: 'Budi Santoso',
        whatsapp: '081234567890',
        kategoriId: 1,
        nominal: 75000,
      );
      expect((created['data'] as Map)['id'], 55);

      final localList = await DonationRepository.getLocalGuestDonations();
      expect(localList.single.guestToken, sampleToken);

      final statusRes = await DonationRepository.getPaymentStatus(55);
      expect(statusRes['status'], 'Berhasil');

      final detail = await DonationRepository.getDonation(55);
      expect(detail.isSuccess, isTrue);
      expect(detail.donorStatusVerifikasi, 'pending');
    },
  );

  test(
    'monthly summary and all expense pages use Laravel field names',
    () async {
      ApiClient.setClient(
        MockClient((request) async {
          expect(request.url.queryParameters['month'], '10');
          expect(request.url.queryParameters['year'], '2026');
          if (request.url.path.endsWith('/transparency/summary')) {
            return http.Response(
              jsonEncode({
                'periode': {'bulan': 10, 'tahun': 2026},
                'total_penerimaan': '98000.00',
                'total_pengeluaran': '1000.00',
                'saldo_akhir': '97000.00',
                'total_penerimaan_formatted': 'Rp 98.000',
                'total_pengeluaran_formatted': 'Rp 1.000',
                'saldo_akhir_formatted': 'Rp 97.000',
              }),
              200,
            );
          }
          expect(request.url.path, endsWith('/transparency/expenses'));
          final page = int.parse(request.url.queryParameters['page']!);
          return http.Response(
            jsonEncode({
              'last_page': 2,
              'data': [
                {
                  'id': page,
                  'tanggal': '2026-10-20',
                  'nominal': '500.00',
                  'nominal_formatted': 'Rp 500',
                  'keperluan': 'Beras',
                  'keterangan': null,
                  'has_public_proof': false,
                  'bukti_url': null,
                  'kategori': {'id': 1, 'nama': 'Pangan'},
                },
              ],
            }),
            200,
          );
        }),
      );
      final summary = await TransparencyRepository.getMonthlyCashflow(
        month: 10,
        year: 2026,
      );
      expect(summary.saldo, '97000.00');
      final expenses = await TransparencyRepository.getExpenses(
        month: 10,
        year: 2026,
      );
      expect(expenses.length, 2);
      expect(expenses.first.kategori, 'Pangan');
      expect(expenses.first.keterangan, 'Beras');
      expect(expenses.first.isPublic, false);
    },
  );

  test(
    'forgotPassword and nominalPresets match Laravel /api/v1 endpoints',
    () async {
      ApiClient.setClient(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/forgot-password')) {
            expect(request.method, 'POST');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['email'], 'donor@example.test');
            return http.Response(
              jsonEncode({
                'message':
                    'Jika email terdaftar pada akun donatur aktif, tautan pemulihan akan diproses.',
              }),
              200,
            );
          }
          expect(request.url.path, endsWith('/references/nominal-presets'));
          expect(request.method, 'GET');
          return http.Response(
            jsonEncode({
              'presets': [25000, 50000, 100000, 250000],
              'minimum_nominal': 10000,
              'currency': 'IDR',
            }),
            200,
          );
        }),
      );

      final forgotMsg = await AuthRepository.forgotPassword(
        email: ' donor@example.test ',
      );
      expect(forgotMsg, contains('tautan pemulihan'));

      final presetRes = await DonationRepository.getNominalPresets();
      expect(presetRes.presets, [25000, 50000, 100000, 250000]);
      expect(presetRes.minimumNominal, 10000);
    },
  );
}
