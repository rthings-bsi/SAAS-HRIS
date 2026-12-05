import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_app/core/constants/app_dimensions.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/core/widgets/ios_glass_menu_icon.dart';
import 'package:mobile_app/features/attendance/data/attendance_models.dart';
import 'package:mobile_app/features/attendance/presentation/admin_attendance_recap_view.dart';
import 'package:mobile_app/features/attendance/provider/attendance_provider.dart';
import 'package:mobile_app/features/auth/data/auth_repository.dart';
import 'package:mobile_app/features/auth/provider/auth_provider.dart';
import 'package:mobile_app/features/home/presentation/admin_dashboard_view.dart';
import 'package:mobile_app/features/home/presentation/home_dashboard_view.dart';
import 'package:mobile_app/features/home/presentation/home_screen.dart';
import 'package:mobile_app/features/notification/provider/notification_provider.dart';
import 'package:mobile_app/core/network/api_client.dart';
import 'package:mobile_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTestApiClient extends Fake implements ApiClient {}

class _FakeAdminAuthRepo extends AuthRepository {
  _FakeAdminAuthRepo() : super(_FakeTestApiClient());
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App launches with ProviderScope smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: HrisApp(),
      ),
    );

    expect(find.byType(HrisApp), findsOneWidget);
  });

  testWidgets('HomeScreen renders floating bottom navigation dock', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Absensi'), findsOneWidget);
    expect(find.text('Lembur'), findsOneWidget);
    expect(find.text('Cuti'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);

    final berandaX = tester.getCenter(find.text('Beranda')).dx;
    final lemburX = tester.getCenter(find.text('Lembur')).dx;
    final absensiX = tester.getCenter(find.text('Absensi')).dx;
    final cutiX = tester.getCenter(find.text('Cuti')).dx;
    final profilX = tester.getCenter(find.text('Profil')).dx;
    expect(lemburX, greaterThan(berandaX));
    expect(absensiX, greaterThan(lemburX));
    expect(cutiX, greaterThan(absensiX));
    expect(profilX, greaterThan(cutiX));

    final berandaY = tester.getCenter(find.byIcon(Icons.home_rounded)).dy;
    final absensiY = tester.getCenter(find.byIcon(LucideIcons.scanFace)).dy;
    expect(absensiY, lessThan(berandaY));
  });

  Widget buildDashboardHarness({double textScale = 1.0}) {
    return ProviderScope(
      overrides: [
        todayAttendanceProvider.overrideWith(
          (ref) async => const TodayAttendanceData(
            date: '2026-11-11',
            shiftName: 'Shift Reguler Operasional',
            startTime: '08:00',
            endTime: '17:00',
            lateToleranceMinutes: 15,
            status: 'Belum Hadir',
          ),
        ),
        unreadNotificationCountProvider.overrideWith((ref) async => 2),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: HomeDashboardView(
            onNavigateToTab: (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('HomeDashboardView reflows card-less Favorite Menu and single-surface Shift card cleanly',
      (WidgetTester tester) async {
    Future<void> pumpAtSize(Size size, {double textScale = 1.0}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(buildDashboardHarness(textScale: textScale));
      await tester.pumpAndSettle();
    }

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 1. Ultra-narrow phone (300px): 3 columns, stacked Clock In / Clock Out, zero overflow
    await pumpAtSize(const Size(300, 900));
    expect(tester.takeException(), isNull);
    final row1Item = tester.getTopLeft(find.text('Pengajuan\nLembur'));
    final row2Col4Item = tester.getTopLeft(find.text('Presensi\nKamera GPS'));
    expect(row2Col4Item.dy, greaterThan(row1Item.dy));
    final lemburBoxNarrow = tester.getSize(find.text('Pengajuan\nLembur'));
    expect(lemburBoxNarrow.width, greaterThan(0));

    final narrowClockInPos = tester.getTopLeft(find.text('Clock In'));
    final narrowClockOutPos = tester.getTopLeft(find.text('Clock Out'));
    expect(narrowClockOutPos.dy, greaterThan(narrowClockInPos.dy + 20));

    // 2. Standard phone (375px): 4 columns, side-by-side Clock In / Clock Out, flush header + >= 48px touch target
    await pumpAtSize(const Size(375, 900));
    expect(tester.takeException(), isNull);
    final phoneRow1A = tester.getTopLeft(find.text('Pengajuan\nLembur'));
    final phoneRow1D = tester.getTopLeft(find.text('Presensi\nKamera GPS'));
    final phoneRow2A = tester.getTopLeft(find.text('Tugas Luar\n(On Duty)'));
    expect((phoneRow1D.dy - phoneRow1A.dy).abs(), lessThan(4.0));
    expect(phoneRow2A.dy, greaterThan(phoneRow1A.dy + 40));

    final phoneClockInPos = tester.getTopLeft(find.text('Clock In'));
    final phoneClockOutPos = tester.getTopLeft(find.text('Clock Out'));
    expect((phoneClockOutPos.dy - phoneClockInPos.dy).abs(), lessThan(4.0));

    // Flush shift header InkWell has no nested bordered Container inside it
    final shiftHeaderTextFinder = find.textContaining('Shift: Shift Reguler Operasional');
    final shiftHeaderInkWell = find.ancestor(
      of: shiftHeaderTextFinder,
      matching: find.byType(InkWell),
    ).first;
    final shiftHeaderSize = tester.getSize(shiftHeaderInkWell);
    expect(shiftHeaderSize.height, greaterThanOrEqualTo(AppDimensions.minTouchTarget));
    final innerBorderedBoxes = find.descendant(
      of: shiftHeaderInkWell,
      matching: find.byWidgetPredicate((widget) {
        if (widget is Container && widget.decoration is BoxDecoration) {
          final dec = widget.decoration! as BoxDecoration;
          return dec.border != null;
        }
        return false;
      }),
    );
    expect(innerBorderedBoxes, findsNothing);

    final menuInkWell = tester.widgetList<InkWell>(
      find.ancestor(
        of: find.text('Pengajuan\nLembur'),
        matching: find.byType(InkWell),
      ),
    ).first;
    expect(menuInkWell.onTap, isNotNull);
    final tileSize = tester.getSize(
      find.ancestor(
        of: find.text('Pengajuan\nLembur'),
        matching: find.byType(InkWell),
      ).first,
    );
    expect(tileSize.width, greaterThanOrEqualTo(AppDimensions.minTouchTarget));
    expect(tileSize.height, greaterThanOrEqualTo(AppDimensions.minTouchTarget));

    // 3. Phone (375px) at 1.3x OS font scale stacks Clock In / Clock Out with zero overflow
    await pumpAtSize(const Size(375, 900), textScale: 1.3);
    expect(tester.takeException(), isNull);
    final scaledClockInPos = tester.getTopLeft(find.text('Clock In'));
    final scaledClockOutPos = tester.getTopLeft(find.text('Clock Out'));
    expect(scaledClockOutPos.dy, greaterThan(scaledClockInPos.dy + 20));

    // 4. Wide tablet / desktop (640px): 6 columns -> all 6 default menus sit in a single horizontal row
    await pumpAtSize(const Size(640, 900));
    expect(tester.takeException(), isNull);
    final wideFirst = tester.getTopLeft(find.text('Pengajuan\nLembur'));
    final wideLast = tester.getTopLeft(find.text('Profil &\nData Diri'));
    expect((wideLast.dy - wideFirst.dy).abs(), lessThan(4.0));

    // Verify tapping flush shift header opens Rincian Shift Kerja modal cleanly
    await tester.tap(shiftHeaderInkWell);
    await tester.pumpAndSettle();
    expect(find.text('Rincian Shift Kerja'), findsOneWidget);
  });

  testWidgets('Favorite Menu renders iOS 2026 Liquid Glass icons in grid and Edit sheet',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(375, 900),
          disableAnimations: true,
        ),
        child: buildDashboardHarness(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(IosGlassMenuIcon), findsNWidgets(6));
    expect(tester.takeException(), isNull);

    // Open Edit Favorite Menu sheet and verify lazy list items render iOS glass icons cleanly
    await tester.tap(find.byKey(const Key('favorite_menu_edit_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Atur Favorite Menu'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(IosGlassMenuIcon),
      ),
      findsWidgets,
    );
    await tester.scrollUntilVisible(
      find.text('Pedoman & Regulasi'),
      180,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Pedoman & Regulasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen animates smoothly on navbar and Favorite Menu transitions',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayAttendanceProvider.overrideWith(
            (ref) async => const TodayAttendanceData(
              date: '2026-11-11',
              shiftName: 'Shift Reguler Operasional',
              startTime: '08:00',
              endTime: '17:00',
              lateToleranceMinutes: 15,
              status: 'Belum Hadir',
            ),
          ),
          unreadNotificationCountProvider.overrideWith((ref) async => 2),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap navbar item 'Lembur' -> verify smooth mid-transition frame then clean settle
    await tester.tap(find.text('Lembur'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final midTranslations = tester
        .widgetList<FractionalTranslation>(find.byType(FractionalTranslation))
        .where((w) => w.translation != Offset.zero)
        .toList();
    expect(midTranslations, isNotEmpty);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final settledTranslations = tester
        .widgetList<FractionalTranslation>(find.byType(FractionalTranslation))
        .where((w) => w.translation != Offset.zero)
        .toList();
    expect(settledTranslations, isEmpty);

    // Jump back to Beranda, then switch via Favorite Menu shortcut ('Profil &\nData Diri')
    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil &\nData Diri'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Reduced-motion mode must switch immediately without active translation frames
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayAttendanceProvider.overrideWith(
            (ref) async => const TodayAttendanceData(
              date: '2026-11-11',
              shiftName: 'Shift Reguler Operasional',
              startTime: '08:00',
              endTime: '17:00',
              lateToleranceMinutes: 15,
              status: 'Belum Hadir',
            ),
          ),
          unreadNotificationCountProvider.overrideWith((ref) async => 0),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 900),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cuti'));
    await tester.pump(const Duration(milliseconds: 80));
    final reducedTranslations = tester
        .widgetList<FractionalTranslation>(find.byType(FractionalTranslation))
        .where((w) => w.translation != Offset.zero)
        .toList();
    expect(reducedTranslations, isEmpty);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppTheme uses SmoothMenuPageTransitionsBuilder and honors reduced motion',
      (WidgetTester tester) async {
    Widget buildNavApp({required bool disableAnimations}) {
      return MediaQuery(
        data: MediaQueryData(
          size: const Size(375, 900),
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          key: ValueKey('nav_app_$disableAnimations'),
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(
                          body: Center(child: Text('Detail Menu Tujuan')),
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Menu'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    expect(
      AppTheme.lightTheme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<SmoothMenuPageTransitionsBuilder>(),
    );
    expect(
      AppTheme.lightTheme.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isA<SmoothMenuPageTransitionsBuilder>(),
    );

    await tester.pumpWidget(buildNavApp(disableAnimations: false));
    await tester.tap(find.text('Buka Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(SlideTransition), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Detail Menu Tujuan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(buildNavApp(disableAnimations: true));
    await tester.tap(find.text('Buka Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(FadeTransition), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Detail Menu Tujuan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeDashboardView renders AdminDashboardView for Super Admin user',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final adminNotifier = AuthNotifier(_FakeAdminAuthRepo())
      ..state = const AuthState(
        status: AuthStatus.authenticated,
        user: {
          'id_users': 1,
          'name': 'Admin SPINDO',
          'email': 'admin@spindo.com',
          'role': 'superadmin',
          'company': {
            'id_companies': 1,
            'name': 'PT Steel Pipe Industry of Indonesia Tbk',
          },
          'employee': null,
        },
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => adminNotifier),
          unreadNotificationCountProvider.overrideWith((ref) async => 3),
          adminDashboardSummaryProvider.overrideWith(
            (ref) async => const AdminDashboardSummary(
              employees: [
                AdminEmployeeSummary(
                  id: 1,
                  name: 'Ricky Satria',
                  nik: 'EMP-001',
                  department: 'IT & Digital',
                  position: 'Software Engineer',
                  isActive: true,
                  basicSalary: 8500000,
                  allowanceFixed: 1500000,
                ),
                AdminEmployeeSummary(
                  id: 2,
                  name: 'Budi Pratama',
                  nik: 'EMP-002',
                  department: 'Produksi',
                  position: 'Supervisor',
                  isActive: true,
                  basicSalary: 9000000,
                  allowanceFixed: 2000000,
                ),
              ],
              totalPresent: 2,
              totalLate: 1,
              pendingLeavesCount: 3,
              pendingOvertimeCount: 2,
              todayAttendances: [
                AdminAttendanceEntry(
                  employeeName: 'Ricky Satria',
                  department: 'IT & Digital',
                  clockIn: '07:55',
                  clockOut: '17:02',
                  isLate: false,
                  lateMinutes: 0,
                ),
                AdminAttendanceEntry(
                  employeeName: 'Budi Pratama',
                  department: 'Produksi',
                  clockIn: '08:20',
                  clockOut: '--:--',
                  isLate: true,
                  lateMinutes: 5,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: HomeDashboardView(
              onNavigateToTab: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardView), findsOneWidget);
    expect(find.text('Super Admin'), findsNothing);
    expect(find.text('Hi, Selamat Datang 👋'), findsOneWidget);
    expect(find.text('Total Karyawan'), findsOneWidget);
    expect(find.text('Hadir Hari Ini'), findsOneWidget);
    expect(find.text('Persetujuan Cuti'), findsOneWidget);
    expect(find.text('Persetujuan Lembur'), findsOneWidget);
    expect(find.text('Estimasi Beban Payroll Bulanan'), findsNothing);
    expect(find.text('Pantauan Presensi Hari Ini'), findsOneWidget);
    expect(find.text('Ricky Satria'), findsOneWidget);
    expect(find.text('Budi Pratama'), findsOneWidget);

    await tester.tap(find.text('Total Karyawan'));
    await tester.pumpAndSettle();
    expect(find.text('Direktori Karyawan (2)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Absensi tab shows AdminAttendanceRecapView for Super Admin',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) {
            final notifier = AuthNotifier(_FakeAdminAuthRepo(), ref);
            notifier.state = const AuthState(
              status: AuthStatus.authenticated,
              user: {
                'id_users': 1,
                'name': 'Ricky Satria',
                'email': 'rickysatria@hris.com',
                'role': 'superadmin',
                'company': {
                  'id_companies': 1,
                  'name': 'PT Steel Pipe Industry of Indonesia Tbk',
                },
              },
            );
            return notifier;
          }),
          unreadNotificationCountProvider.overrideWith((ref) async => 0),
          adminDashboardSummaryProvider.overrideWith(
            (ref) async => const AdminDashboardSummary(
              employees: [],
              totalPresent: 0,
              totalLate: 0,
              pendingLeavesCount: 0,
              pendingOvertimeCount: 0,
              todayAttendances: [],
            ),
          ),
          adminAttendanceRecapProvider.overrideWith(
            (ref, dateIso) async => AdminAttendanceRecapData(
              period: dateIso,
              totalEmployees: 6,
              totalPresent: 2,
              onTimeCount: 1,
              lateCount: 1,
              earlyLeaveCount: 0,
              attendances: const [
                AdminAttendanceRecapItem(
                  id: 1,
                  employeeName: 'Budi Pratama',
                  nik: 'EMP-001',
                  clockIn: '07:55',
                  clockOut: '17:00',
                  status: 'on_time',
                  lateMinutes: 0,
                  earlyLeaveMinutes: 0,
                ),
                AdminAttendanceRecapItem(
                  id: 2,
                  employeeName: 'Siti Rahma',
                  nik: 'EMP-002',
                  clockIn: '08:20',
                  clockOut: '--:--',
                  status: 'late',
                  lateMinutes: 5,
                  earlyLeaveMinutes: 0,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Absensi'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminAttendanceRecapView), findsOneWidget);
    expect(find.text('Absensi Karyawan'), findsOneWidget);
    expect(find.text('2/6'), findsOneWidget);
    expect(find.text('Budi Pratama'), findsOneWidget);
    expect(find.text('Siti Rahma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Absensi tab shows Absensi Saya (Clock In/Out) and Rekap Staf tabs for Super Admin with employee profile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) {
            final notifier = AuthNotifier(_FakeAdminAuthRepo(), ref);
            notifier.state = const AuthState(
              status: AuthStatus.authenticated,
              user: {
                'id_users': 1,
                'name': 'Ricky Satria',
                'email': 'rickysatria@hris.com',
                'role': 'superadmin',
                'company': {
                  'id_companies': 1,
                  'name': 'PT Steel Pipe Industry of Indonesia Tbk',
                },
                'employee': {
                  'id_employees': 1,
                  'nik': 'EMP-001',
                },
              },
            );
            return notifier;
          }),
          unreadNotificationCountProvider.overrideWith((ref) async => 0),
          todayAttendanceProvider.overrideWith(
            (ref) async => const TodayAttendanceData(
              date: '2026-11-25',
              shiftName: 'Shift Reguler Operasional',
              startTime: '08:00',
              endTime: '17:00',
              lateToleranceMinutes: 15,
              status: 'Belum Hadir',
            ),
          ),
          attendanceHistoryProvider.overrideWith(
            (ref) async => const <AttendanceRecord>[],
          ),
          adminDashboardSummaryProvider.overrideWith(
            (ref) async => const AdminDashboardSummary(
              employees: [],
              totalPresent: 0,
              totalLate: 0,
              pendingLeavesCount: 0,
              pendingOvertimeCount: 0,
              todayAttendances: [],
            ),
          ),
          adminAttendanceRecapProvider.overrideWith(
            (ref, dateIso) async => AdminAttendanceRecapData(
              period: dateIso,
              totalEmployees: 6,
              totalPresent: 1,
              onTimeCount: 1,
              lateCount: 0,
              earlyLeaveCount: 0,
              attendances: const [
                AdminAttendanceRecapItem(
                  id: 1,
                  employeeName: 'Budi Pratama',
                  nik: 'EMP-002',
                  clockIn: '07:55',
                  clockOut: '--:--',
                  status: 'on_time',
                  lateMinutes: 0,
                  earlyLeaveMinutes: 0,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Absensi'));
    await tester.pumpAndSettle();

    // Default sub-tab: Absensi Saya with single header toggle showing Rekap Staf
    expect(find.byKey(const Key('attendance_tab_recap')), findsOneWidget);
    expect(find.text('Rekap Staf'), findsOneWidget);
    expect(find.byKey(const Key('attendance_tab_personal')), findsNothing);
    expect(find.text('Clock In Sekarang'), findsOneWidget);

    // Switch to Rekap Staf sub-tab -> single toggle now shows Absensi Saya
    await tester.tap(find.byKey(const Key('attendance_tab_recap')));
    await tester.pumpAndSettle();
    expect(find.byType(AdminAttendanceRecapBody), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text('Budi Pratama'), findsOneWidget);
    expect(find.byKey(const Key('attendance_tab_personal')), findsOneWidget);
    expect(find.text('Absensi Saya'), findsOneWidget);

    // Switch back to Absensi Saya
    await tester.tap(find.byKey(const Key('attendance_tab_personal')));
    await tester.pumpAndSettle();
    expect(find.text('Clock In Sekarang'), findsOneWidget);
    expect(find.byKey(const Key('attendance_tab_recap')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
