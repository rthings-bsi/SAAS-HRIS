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

    // Standard 375px phone: verify all SPINDO HRIS sections & interactive controls
    await pumpLanding(const Size(375, 844));
    expect(tester.takeException(), isNull);

    // Hero & 4 Value Strip pillars
    expect(find.text('Aman & Terpercaya'), findsOneWidget);
    expect(find.text('Akses Mudah'), findsOneWidget);
    expect(find.text('Terintegrasi'), findsOneWidget);
    expect(find.text('Dukungan Profesional'), findsOneWidget);

    // Extra sections and company-specific SPINDO branding should not be present
    expect(find.textContaining('SPINDO'), findsNothing);
    expect(find.textContaining('Steel Pipe'), findsNothing);
    expect(find.text('Tentang HRIS SPINDO'), findsNothing);
    expect(find.text('Mengapa Memilih SPINDO HRIS?'), findsNothing);

    // Tap 'Pelajari Lebih Lanjut' -> opens 'Informasi Akses Akun' sheet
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

    await tester.tap(find.byKey(const Key('landing_top_login_btn')));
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
