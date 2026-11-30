import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';

import 'test_helpers.dart';

Map<String, dynamic> _experience({
  required String title,
  String category = 'part-time',
  String startedAt = '2026-02-01T00:00:00Z',
  String? endedAt,
  String? thumbnail,
}) => {
  'id': '3f9c1a52-0000-4000-8000-${title.length.toString().padLeft(12, '0')}',
  'title': title,
  'description': 'Deskripsi $title.',
  'category': category,
  'thumbnail': thumbnail,
  'started_at': startedAt,
  'ended_at': endedAt,
  'is_ongoing': endedAt == null,
};

Future<void> _openListFromHome(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Lihat Pengalaman'));
  await tester.tap(find.text('Lihat Pengalaman'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Daftar pengalaman publik diambil dari API tanpa login', (
    tester,
  ) async {
    final backend = FakeBackend(
      experiences: [
        _experience(title: 'Asisten Dosen PBP'),
        _experience(
          title: 'Software Engineer Intern',
          category: 'internship',
          startedAt: '2025-06-01T00:00:00Z',
          endedAt: '2025-08-31T00:00:00Z',
        ),
      ],
    );
    await tester.pumpWidget(buildTestApp(backend.handle));
    await _openListFromHome(tester);

    expect(find.byType(ExperienceListScreen), findsOneWidget);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
    expect(find.text('Software Engineer Intern'), findsOneWidget);
    expect(find.textContaining('Sekarang'), findsOneWidget);
    expect(
      backend.to('/api/v1/experiences/').single.headers['Authorization'],
      isNull,
    );
  });

  testWidgets('Daftar kosong menampilkan No experiences found.', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp(FakeBackend().handle));
    await _openListFromHome(tester);

    expect(find.text('No experiences found.'), findsOneWidget);
  });

  testWidgets('Error API menampilkan pesan dan Retry memuat ulang', (
    tester,
  ) async {
    var calls = 0;
    final backend = FakeBackend(
      experiences: [_experience(title: 'Asisten Dosen PBP')],
    );
    await tester.pumpWidget(
      buildTestScreen(
        const ExperienceListScreen(),
        handler: (request) async {
          calls++;
          if (calls == 1) return http.Response('Server Error', 500);
          return backend.handle(request);
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal memuat pengalaman: Terjadi kesalahan pada server.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
  });

  testWidgets('Menekan item membuka detail dengan seluruh field', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestScreen(
        const ExperienceListScreen(),
        handler: FakeBackend(
          experiences: [
            _experience(
              title: 'Asisten Dosen PBP',
              thumbnail: 'https://example.com/logo.png',
            ),
          ],
        ).handle,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Asisten Dosen PBP'));
    await tester.pumpAndSettle();

    expect(find.byType(ExperienceDetailScreen), findsOneWidget);
    expect(find.text('Asisten Dosen PBP'), findsOneWidget);
    expect(find.text('Deskripsi Asisten Dosen PBP.'), findsOneWidget);
    expect(find.text('Part-Time'), findsOneWidget);
    expect(find.text('Masih berlangsung'), findsOneWidget);
    expect(find.text('https://example.com/logo.png'), findsOneWidget);
    // Thumbnail ada, jadi widget gambar ditampilkan.
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Detail tanpa thumbnail tidak menampilkan gambar', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestScreen(
        const ExperienceListScreen(),
        handler: FakeBackend(
          experiences: [
            _experience(
              title: 'Software Engineer Intern',
              endedAt: '2025-08-31T00:00:00Z',
              startedAt: '2025-06-01T00:00:00Z',
            ),
          ],
        ).handle,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Software Engineer Intern'));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    expect(find.text('Masih berlangsung'), findsNothing);
  });

  testWidgets('Drawer Experiences membuka daftar pengalaman', (tester) async {
    await tester.pumpWidget(buildTestApp(FakeBackend().handle));

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Experiences'));
    await tester.pumpAndSettle();

    expect(find.byType(ExperienceListScreen), findsOneWidget);
  });
}
