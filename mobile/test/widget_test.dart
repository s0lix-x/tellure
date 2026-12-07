import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tellure_mobile/config/api_client.dart';
import 'package:tellure_mobile/main.dart';

void main() {
  testWidgets('registers, logs in, and opens the customer home page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var bookingCreated = false;

    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MyApp());
        await tester.pump();
        expect(find.byKey(const ValueKey('splash-screen')), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('Selamat datang kembali'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('register-tab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('register-username')),
          'Damar',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-email')),
          'damar@example.com',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-phone')),
          '081234567890',
        );
        await tester.enterText(
          find.byKey(const ValueKey('register-password')),
          'rahasia123',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('register-submit')),
        );
        await tester.tap(find.byKey(const ValueKey('register-submit')));
        await tester.pumpAndSettle();

        expect(
          find.text('Akun berhasil dibuat. Silakan masuk.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'rahasia123',
        );
        await tester.tap(find.byKey(const ValueKey('login-submit')));
        await tester.pumpAndSettle();

        expect(await ApiService.getToken(), 'token-test');
        expect(find.text('Halo, Damar 👋'), findsOneWidget);

        final homeCageCard = find.byKey(const ValueKey('home-cage-4'));
        await tester.ensureVisible(homeCageCard);
        await tester.tap(homeCageCard);
        await tester.pumpAndSettle();
        expect(find.text('Detail Kandang'), findsOneWidget);
        expect(find.text('Booking Sekarang'), findsOneWidget);
        expect(find.text('Hewan yang diterima'), findsNothing);
        expect(find.text('Tanggal menginap'), findsNothing);

        await tester.tap(find.text('Booking Sekarang'));
        await tester.pumpAndSettle();
        expect(find.text('Form Booking'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('booking-pet-name')),
          'Milo',
        );
        final petDescription = find.byKey(
          const ValueKey('booking-pet-description'),
        );
        await tester.ensureVisible(petDescription);
        await tester.enterText(petDescription, 'Alergi makanan tertentu');
        final petType = find.byKey(const ValueKey('booking-pet-type'));
        await tester.ensureVisible(petType);
        await tester.tap(petType);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kucing').last);
        await tester.pumpAndSettle();

        final formScroll = find
            .descendant(
              of: find.byKey(const ValueKey('booking-form-list')),
              matching: find.byType(Scrollable),
            )
            .first;
        final checkInButton = find.byKey(const ValueKey('booking-check-in'));
        await tester.scrollUntilVisible(
          checkInButton,
          100,
          scrollable: formScroll,
        );
        await tester.tap(find.byKey(const ValueKey('booking-check-in')));
        await tester.pumpAndSettle();

        final checkInDate = DateTime.now().add(const Duration(days: 1));
        await tester.tap(find.text('${checkInDate.day}').last);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        final checkOutButton = find.byKey(const ValueKey('booking-check-out'));
        await tester.scrollUntilVisible(
          checkOutButton,
          100,
          scrollable: formScroll,
        );
        await tester.tap(find.byKey(const ValueKey('booking-check-out')));
        await tester.pumpAndSettle();
        final checkOutDate = DateTime.now().add(const Duration(days: 2));
        await tester.tap(find.text('${checkOutDate.day}').last);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Grooming'),
          100,
          scrollable: formScroll,
        );
        await tester.tap(find.text('Grooming'));
        await tester.scrollUntilVisible(
          find.text('Mandi'),
          100,
          scrollable: formScroll,
        );
        await tester.tap(find.text('Mandi'));
        await tester.tap(find.byKey(const ValueKey('booking-submit')));
        await tester.pumpAndSettle();
        expect(find.text('Halo, Damar 👋'), findsOneWidget);
        expect(find.text('Milo'), findsOneWidget);
        expect(find.text('Menunggu'), findsOneWidget);

        await tester.tap(find.text('Kandang'));
        await tester.pumpAndSettle();
        final cageCard = find.byKey(const ValueKey('cage-card-4'));
        await tester.ensureVisible(cageCard);
        await tester.tap(cageCard);
        await tester.pumpAndSettle();
        expect(find.text('Suite Kucing Deluxe'), findsOneWidget);
        expect(find.text('Hewan yang diterima'), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('cage-search')),
          'tidak ada',
        );
        await tester.pumpAndSettle();
        expect(find.text('Kandang tidak ditemukan.'), findsOneWidget);
      },
      () => MockClient((request) async {
        if (request.url.path == '/api/auth/register') {
          expect(jsonDecode(request.body), {
            'username': 'Damar',
            'email': 'damar@example.com',
            'phoneNumber': '081234567890',
            'password': 'rahasia123',
          });
          return _response({'success': true, 'data': null}, status: 201);
        }

        if (request.url.path == '/api/auth/login') {
          return _response({
            'success': true,
            'data': {'token': 'token-test'},
          });
        }

        if (request.url.path == '/api/v1/users/me') {
          return _response({
            'success': true,
            'data': {'username': 'Damar'},
          });
        }

        if (request.url.path == '/api/v1/cages') {
          return _response({
            'success': true,
            'data': [
              {
                'id': 4,
                'name': 'Suite Kucing Deluxe',
                'price': 120000,
                'acceptedTypes': '["cat"]',
                'isAvailable': true,
                'imageUrl': '',
              },
            ],
          });
        }

        if (request.url.path == '/api/v1/bookings') {
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['cageId'], 4);
            expect(body['petName'], 'Milo');
            expect(body['petType'], 'cat');
            expect(body['petDescription'], 'Alergi makanan tertentu');
            expect(body['serviceIds'], [2, 3]);
            expect(body['checkInDate'], isA<String>());
            expect(body['checkOutDate'], isA<String>());
            bookingCreated = true;
            return _response({
              'success': true,
              'message': 'Booking berhasil diajukan.',
              'data': {'id': 8},
            }, status: 201);
          }
          return _response({
            'success': true,
            'data': bookingCreated
                ? [
                    {
                      'id': 8,
                      'cageId': 4,
                      'petName': 'Milo',
                      'petType': 'cat',
                      'petDescription': 'Alergi makanan tertentu',
                      'checkInDate': '2026-12-08',
                      'checkOutDate': '2026-12-09',
                      'status': 'pending',
                    },
                  ]
                : [],
          });
        }

        if (request.url.path == '/api/v1/care-updates') {
          return _response({'success': true, 'data': []});
        }

        if (request.url.path == '/api/v1/services') {
          return _response({
            'success': true,
            'data': [
              {'id': 2, 'name': 'Grooming', 'price': 50000},
              {'id': 3, 'name': 'Mandi', 'price': 30000},
              {'id': 4, 'name': 'Antar-Jemput', 'price': 40000},
            ],
          });
        }

        throw StateError('Unexpected endpoint: ${request.url.path}');
      }),
    );
  });
}

http.Response _response(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}
