import 'package:flutter/material.dart';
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
      'MobileLandingScreen renders SPINDO HRIS sections and interactive controls across breakpoints',
      (WidgetTester tester) async {
    Future<void> pumpLanding(
      Size size, {
      double textScale = 1.0,
      bool disableAnimations = false,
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
      await tester.pumpAndSettle();
    }

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Narrow 300px at 1.3x textScale must reflow cleanly with >= 48px primary CTA
    await pumpLanding(const Size(300, 720), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('landing_login_cta'))).height,
      greaterThanOrEqualTo(AppDimensions.minTouchTarget),
    );

    // Wide 640px desktop/tablet centered layout
    await pumpLanding(const Size(640, 900));
    expect(tester.takeException(), isNull);

    // Standard 375px phone: verify Bento HRIS sections & interactive controls
    await pumpLanding(const Size(375, 844));
    expect(tester.takeException(), isNull);

    // Hero & 4 Bento feature cards + bottom banner
    expect(find.text('Masuk Sekarang'), findsOneWidget);
    expect(find.text('Absensi &\nPresensi'), findsOneWidget);
    expect(find.text('Pengajuan\n& Approval'), findsOneWidget);
    expect(find.text('Data Karyawan'), findsOneWidget);
    expect(find.text('Laporan &\nAnalitik'), findsOneWidget);
    expect(find.text('HR Digital untuk\nProduktivitas Lebih Baik'), findsOneWidget);
    expect(find.text('Learn More'), findsOneWidget);

    // Extra sections, removed header/hero pills & quick-tour overlay, and company-specific SPINDO branding should not be present
    expect(find.byKey(const Key('landing_top_login_btn')), findsNothing);
    expect(find.byKey(const Key('landing_status_pill_btn')), findsNothing);
    expect(find.text('Platform SDM Terintegrasi'), findsNothing);
    expect(find.text('Together for a Better Tomorrow'), findsNothing);
    expect(find.text('Check-In Geofence Akurat'), findsNothing);
    expect(find.textContaining('SPINDO'), findsNothing);
    expect(find.textContaining('Steel Pipe'), findsNothing);
    expect(find.text('Tentang HRIS SPINDO'), findsNothing);
    expect(find.text('Mengapa Memilih SPINDO HRIS?'), findsNothing);

    // Tapping Hero building card should not open removed quick-tour overlay
    await tester.tap(find.byKey(const Key('landing_hero_building_card')));
    await tester.pumpAndSettle();
    expect(find.text('Check-In Geofence Akurat'), findsNothing);

    // Tap Bento feature card -> interactive sandbox sheet
    await tester.ensureVisible(find.byKey(const Key('landing_bento_feature_0')));
    await tester.tap(find.byKey(const Key('landing_bento_feature_0')));
    await tester.pumpAndSettle();
    expect(find.text('Simulasi Presensi GPS'), findsOneWidget);
    await tester.tap(find.text('Clock In'));
    await tester.pumpAndSettle();
    expect(find.text('Clock In 08:01 · Radius 14m'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    // Tap tilted phone illustration -> cycles productivity highlight chip
    await tester.ensureVisible(find.byKey(const Key('landing_phone_interactive')));
    await tester.tap(find.byKey(const Key('landing_phone_interactive')));
    await tester.pumpAndSettle();
    expect(find.text('Presensi GPS Anti-Mock'), findsOneWidget);

    // Tap 'Learn More' -> opens 'Informasi Akses Akun' sheet
    await tester.ensureVisible(find.byKey(const Key('landing_learn_more_btn')));
    await tester.tap(find.byKey(const Key('landing_learn_more_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Akses Akun'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    // Open Helpdesk bottom sheet via footer button and close
    await tester.ensureVisible(find.byKey(const Key('landing_help_btn')));
    await tester.tap(find.byKey(const Key('landing_help_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Akses Akun'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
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
