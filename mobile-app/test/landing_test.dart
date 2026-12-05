import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/constants/app_dimensions.dart';
import 'package:mobile_app/core/network/api_client.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/features/attendance/data/attendance_models.dart';
import 'package:mobile_app/features/attendance/provider/attendance_provider.dart';
import 'package:mobile_app/features/auth/data/auth_repository.dart';
import 'package:mobile_app/features/auth/presentation/login_screen.dart';
import 'package:mobile_app/features/auth/provider/auth_provider.dart';
import 'package:mobile_app/features/home/presentation/home_screen.dart';
import 'package:mobile_app/features/landing/presentation/mobile_landing_screen.dart';
import 'package:mobile_app/features/notification/provider/notification_provider.dart';
import 'package:mobile_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApiClient extends Fake implements ApiClient {}

class _MockLandingAuthRepo extends AuthRepository {
  _MockLandingAuthRepo() : super(_FakeApiClient());

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    return {
      'access_token': 'landing_flow_token',
      'token_type': 'Bearer',
      'user': {
        'id_users': 1,
        'name': 'Budi Pratama',
        'email': email,
        'role': 'employee',
        'company': {'id_companies': 1, 'name': 'PT SPINDO'},
        'employee': {
          'id_employees': 1,
          'nik': 'EMP-001',
          'department': {'id_departments': 1, 'name': 'Operasional'},
          'job_position': {'id_job_positions': 1, 'name': 'Staff IT'},
          'branch': {'id_branches': 1, 'name': 'Kantor Pusat'},
        },
      },
    };
  }

  @override
  Future<void> logout() async {}

  @override
  Future<Map<String, dynamic>> getProfile() async => {};
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'MobileLandingScreen renders minimalist Apple Welcome layout and interactive controls across breakpoints',
      (WidgetTester tester) async {
    Future<void> pumpLanding(
      Size size, {
      double textScale = 1.0,
      bool disableAnimations = false,
      bool settle = true,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: MaterialApp(
              key: ValueKey('landing_${size.width}_${textScale}_$disableAnimations'),
              theme: AppTheme.lightTheme,
              home: const MobileLandingScreen(),
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Narrow 300px at 1.3x textScale must reflow cleanly with >= 48px touch targets
    await pumpLanding(const Size(300, 720), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('landing_login_cta'))).height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );
    expect(
      tester.getSize(find.byKey(const Key('landing_help_btn'))).height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );

    // Wide 640px desktop/tablet centered layout
    await pumpLanding(const Size(640, 900));
    expect(tester.takeException(), isNull);

    // Mid-entrance animation check: staggered opacity appears smoothly then settles
    await pumpLanding(const Size(375, 844), settle: false);
    await tester.pump(const Duration(milliseconds: 140));
    expect(find.byType(Opacity), findsWidgets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Standard 375px phone with reduced motion settles immediately
    await pumpLanding(const Size(375, 844), disableAnimations: true);
    expect(tester.takeException(), isNull);

    // Verify clean Apple Welcome elements & absence of removed Bento/building/banner elements
    expect(find.text('Masuk Sekarang'), findsOneWidget);
    expect(find.text('Absensi & Presensi'), findsOneWidget);
    expect(find.text('Pengajuan & Approval'), findsOneWidget);
    expect(find.text('Data Karyawan'), findsOneWidget);
    expect(find.text('Laporan & Analitik'), findsOneWidget);
    expect(find.text('Butuh bantuan akses akun?'), findsOneWidget);

    expect(find.byType(Image), findsNothing);
    expect(find.byKey(const Key('landing_hero_building_card')), findsNothing);
    expect(find.byKey(const Key('landing_phone_interactive')), findsNothing);
    expect(find.byKey(const Key('landing_learn_more_btn')), findsNothing);
    expect(find.textContaining('SPINDO'), findsNothing);
    expect(find.text('Learn More'), findsNothing);

    // Verify feature row touch targets >= 48px and test all 4 interactive preview sheets
    for (int i = 0; i < 4; i++) {
      expect(
        tester.getSize(find.byKey(Key('landing_feature_$i'))).height,
        greaterThanOrEqualTo(AppDimensions.minTouchTarget),
      );
    }

    // Feature 0: Absensi & Presensi simulation
    await tester.ensureVisible(find.byKey(const Key('landing_feature_0')));
    await tester.tap(find.byKey(const Key('landing_feature_0')));
    await tester.pumpAndSettle();
    expect(find.text('Simulasi Presensi GPS'), findsOneWidget);
    await tester.tap(find.text('Clock In'));
    await tester.pumpAndSettle();
    expect(find.text('Simulasi Clock In Tercatat'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Feature 1: Pengajuan & Approval simulation
    await tester.ensureVisible(find.byKey(const Key('landing_feature_1')));
    await tester.tap(find.byKey(const Key('landing_feature_1')));
    await tester.pumpAndSettle();
    expect(find.text('Simulasi Pengajuan Cuti'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(find.text('Status: Disetujui oleh Atasan'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Feature 2: Data Karyawan segment switcher
    await tester.ensureVisible(find.byKey(const Key('landing_feature_2')));
    await tester.tap(find.byKey(const Key('landing_feature_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadwal Shift'));
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan jam masuk, jam pulang, dan toleransi terlambat.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Feature 3: Laporan & Analitik toggle
    await tester.ensureVisible(find.byKey(const Key('landing_feature_3')));
    await tester.tap(find.byKey(const Key('landing_feature_3')));
    await tester.pumpAndSettle();
    expect(find.text('Mingguan'), findsOneWidget);
    await tester.tap(find.text('Mingguan'));
    await tester.pumpAndSettle();
    expect(find.text('Bulanan'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Helpdesk bottom sheet opens and closes cleanly
    await tester.ensureVisible(find.byKey(const Key('landing_help_btn')));
    await tester.tap(find.byKey(const Key('landing_help_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Akses Akun'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    // Keyboard focus traversal check
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AuthGate shows MobileLandingScreen before LoginScreen and navigates smoothly through login to HomeScreen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockRepo = _MockLandingAuthRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
          todayAttendanceProvider.overrideWith(
            (ref) async => const TodayAttendanceData(
              date: '2026-11-17',
              shiftName: 'Shift Pagi',
              startTime: '08:00',
              endTime: '17:00',
              lateToleranceMinutes: 15,
              status: 'Belum Hadir',
            ),
          ),
          unreadNotificationCountProvider.overrideWith((ref) async => 0),
        ],
        child: const HrisApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MobileLandingScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.byKey(const Key('landing_login_cta')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(const Key('login_back_to_landing_btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('login_back_to_landing_btn')));
    await tester.pumpAndSettle();
    expect(find.byType(MobileLandingScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.byKey(const Key('landing_login_cta')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'budi@spindo.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'password',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(MobileLandingScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
