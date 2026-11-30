import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/screens/menu.dart';

import 'test_helpers.dart';

const _experiencesPath = '/api/v1/experiences/';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

// Form dibuka langsung dalam keadaan sudah login (kecuali token null).
Future<void> _pumpForm(
  WidgetTester tester,
  FakeBackend backend, {
  String? token = FakeBackend.token,
}) async {
  await tester.pumpWidget(
    buildTestScreen(
      const ExperienceFormPage(),
      handler: backend.handle,
      token: token,
    ),
  );
}

Future<void> _tapSave(WidgetTester tester) async {
  final saveButton = find.widgetWithText(ElevatedButton, 'Simpan');
  await tester.ensureVisible(saveButton);
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

// Memilih tanggal hari ini (initialDate date picker) sebagai tanggal mulai.
Future<void> _pickTodayAsStartDate(WidgetTester tester) async {
  await tester.tap(_field('Tanggal Mulai'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _fillValidForm(WidgetTester tester) async {
  await tester.enterText(
    _field('Judul Pengalaman'),
    'Software Engineer Intern',
  );
  await tester.enterText(_field('Deskripsi'), 'Membangun aplikasi mobile.');
  await tester.enterText(
    _field('URL Thumbnail (opsional)'),
    'https://example.com/logo.png',
  );
  await _pickTodayAsStartDate(tester);
  await tester.tap(find.text('Masih berlangsung'));
  await tester.pump();
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(_field('Username'), FakeBackend.validUsername);
  await tester.enterText(_field('Password'), FakeBackend.validPassword);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
  await tester.pumpAndSettle();
}

Future<void> _openDrawerAndTap(WidgetTester tester, String menu) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, menu));
  await tester.pumpAndSettle();
}

void main() {
  group('Navigasi ke ExperienceFormPage', () {
    testWidgets('Kartu Tambah Pengalaman meminta login, lalu Back ke menu', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(FakeBackend().handle));

      await tester.ensureVisible(find.text('Tambah Pengalaman'));
      await tester.tap(find.text('Tambah Pengalaman'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await _login(tester);
      expect(find.byType(ExperienceFormPage), findsOneWidget);

      // Navigator.push menyisakan halaman utama di bawah form, jadi tombol
      // Back bawaan perangkat (disimulasikan di sini) kembali ke menu.
      // AppBar form menampilkan ikon drawer, bukan panah back.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceFormPage), findsNothing);
      expect(find.byType(MyHomePage), findsOneWidget);
    });

    testWidgets('Drawer Add Experience dilindungi login, Home kembali', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(FakeBackend().handle));

      await _openDrawerAndTap(tester, 'Add Experience');
      expect(find.byType(LoginScreen), findsOneWidget);
      await _login(tester);
      expect(find.byType(ExperienceFormPage), findsOneWidget);

      await _openDrawerAndTap(tester, 'Home');
      expect(find.byType(ExperienceFormPage), findsNothing);
      expect(find.byType(MyHomePage), findsOneWidget);
    });
  });

  group('Validasi ExperienceFormPage', () {
    testWidgets('Form kosong menampilkan pesan error dan tidak dikirim', (
      tester,
    ) async {
      final backend = FakeBackend();
      await _pumpForm(tester, backend);
      await _tapSave(tester);

      expect(find.text('Judul pengalaman tidak boleh kosong!'), findsOneWidget);
      expect(find.text('Deskripsi tidak boleh kosong!'), findsOneWidget);
      expect(find.text('Tanggal mulai wajib dipilih!'), findsOneWidget);
      expect(
        find.text('Pilih tanggal selesai atau centang "Masih berlangsung"!'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(backend.to(_experiencesPath), isEmpty);
    });

    testWidgets('Isian yang hanya berisi spasi ditolak', (tester) async {
      await _pumpForm(tester, FakeBackend());

      await tester.enterText(_field('Judul Pengalaman'), '   ');
      await tester.enterText(_field('Deskripsi'), '   ');
      await _tapSave(tester);

      expect(find.text('Judul pengalaman tidak boleh kosong!'), findsOneWidget);
      expect(find.text('Deskripsi tidak boleh kosong!'), findsOneWidget);
    });

    testWidgets('URL thumbnail yang tidak valid ditolak', (tester) async {
      await _pumpForm(tester, FakeBackend());

      await tester.enterText(_field('URL Thumbnail (opsional)'), 'bukan-url');
      await _tapSave(tester);

      expect(
        find.text('Masukkan URL yang valid (diawali http:// atau https://)!'),
        findsOneWidget,
      );
    });

    testWidgets('Tanggal selesai sebelum tanggal mulai ditolak', (
      tester,
    ) async {
      await _pumpForm(tester, FakeBackend());

      await _pickTodayAsStartDate(tester);

      // Pilih tanggal 15 bulan lalu sebagai tanggal selesai.
      await tester.tap(_field('Tanggal Selesai'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await _tapSave(tester);

      expect(
        find.text('Tanggal selesai tidak boleh sebelum tanggal mulai!'),
        findsOneWidget,
      );
    });
  });

  group('Pengiriman ExperienceFormPage ke API', () {
    testWidgets('Input valid dikirim dengan token dan menampilkan ringkasan', (
      tester,
    ) async {
      final backend = FakeBackend();
      await _pumpForm(tester, backend);

      await _fillValidForm(tester);
      await _tapSave(tester);

      final post = backend.to(_experiencesPath).single;
      expect(post.method, 'POST');
      expect(post.headers['Authorization'], 'Token ${FakeBackend.token}');
      final body = jsonDecode(post.body) as Map<String, dynamic>;
      expect(body['title'], 'Software Engineer Intern');
      expect(body['category'], 'full-time');
      expect(body['thumbnail'], 'https://example.com/logo.png');
      expect(body['ended_at'], isNull);
      // Tanggal dikirim dalam UTC agar sesuai dengan TIME_ZONE Django.
      expect(body['started_at'], endsWith('Z'));
      expect(body.containsKey('id'), isFalse);

      expect(find.text('Pengalaman berhasil ditambahkan!'), findsOneWidget);
      for (final value in [
        'Software Engineer Intern',
        'Full-Time',
        'Masih berlangsung',
      ]) {
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining(value, findRichText: true),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('Tambah Lagi menutup dialog dan mengosongkan form', (
      tester,
    ) async {
      await _pumpForm(tester, FakeBackend());
      await _fillValidForm(tester);
      await _tapSave(tester);

      await tester.tap(find.text('Tambah Lagi'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ExperienceFormPage), findsOneWidget);
      expect(find.text('Software Engineer Intern'), findsNothing);
    });

    testWidgets('Lihat Daftar membuka daftar berisi entri yang baru dibuat', (
      tester,
    ) async {
      await _pumpForm(tester, FakeBackend());
      await _fillValidForm(tester);
      await _tapSave(tester);

      await tester.tap(find.text('Lihat Daftar'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceListScreen), findsOneWidget);
      expect(find.text('Software Engineer Intern'), findsOneWidget);
    });

    testWidgets('Belum login: Simpan meminta login lalu tetap mengirim', (
      tester,
    ) async {
      final backend = FakeBackend();
      await _pumpForm(tester, backend, token: null);
      await _fillValidForm(tester);

      await _tapSave(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(backend.to(_experiencesPath), isEmpty);

      await _login(tester);

      expect(backend.to(_experiencesPath), hasLength(1));
      expect(find.text('Pengalaman berhasil ditambahkan!'), findsOneWidget);
    });

    testWidgets('Respons 401 menghapus sesi dan meminta login ulang', (
      tester,
    ) async {
      await _pumpForm(tester, FakeBackend(createStatus: 401));
      await _fillValidForm(tester);
      await _tapSave(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Respons 403 menampilkan pesan hak akses', (tester) async {
      await _pumpForm(tester, FakeBackend(createStatus: 403));
      await _fillValidForm(tester);
      await _tapSave(tester);

      expect(
        find.text(
          'Hanya pemilik portofolio (superuser) yang bisa menambah pengalaman.',
        ),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Respons 400 menampilkan pesan validasi dari server', (
      tester,
    ) async {
      await _pumpForm(
        tester,
        FakeBackend(
          createStatus: 400,
          createErrorBody: jsonEncode({
            'started_at': ['Tanggal mulai tidak boleh di masa depan.'],
          }),
        ),
      );
      await _fillValidForm(tester);
      await _tapSave(tester);

      expect(
        find.text('Gagal menyimpan: Tanggal mulai tidak boleh di masa depan.'),
        findsOneWidget,
      );
    });
  });
}
