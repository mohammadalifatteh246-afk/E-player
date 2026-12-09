import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/ui/theme/e_design_tokens.dart';
import 'package:app/features/casting/domain/cast_service.dart';
import 'package:app/features/casting/ui/casting_screen.dart';
import 'package:app/features/enhancement/ui/enhance_screen.dart';
import 'package:app/features/export/domain/export_service.dart';
import 'package:app/features/home/domain/media_group_service.dart';
import 'package:app/features/home/ui/home_screen.dart';
import 'package:app/features/library/domain/library_provider.dart';
import 'package:app/features/library/ui/library_screen.dart';
import 'package:app/features/player/ui/jump_to_time_dialog.dart';
import 'package:app/features/settings/domain/settings_provider.dart';
import 'package:app/features/settings/ui/settings_screen.dart';
import 'package:app/features/skins/data/skin_theme_service.dart';
import 'package:app/features/trash/domain/trash_service.dart';
import 'package:app/features/vault/domain/vault_service.dart';
import 'package:app/features/vault/ui/vault_screen.dart';
import 'package:app/theme/e_player_theme.dart';

import '../helpers/eplayer_test_harness.dart';

void main() {
  late EPlayerTestHarness harness;

  setUpAll(() async {
    harness = EPlayerTestHarness();
    await harness.setUp();
  });

  tearDownAll(() async {
    await harness.tearDownAll();
  });

  Widget wrapScreen(Widget screen, {VaultService? vaultService}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider(),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider<CastService>(create: (_) => CastService()),
        ChangeNotifierProvider<MediaGroupService>(
          create: (_) => MediaGroupService(),
        ),
        ChangeNotifierProvider<VideoGroupingService>(
          create: (_) => VideoGroupingService(),
        ),
        ChangeNotifierProvider<ExportService>(create: (_) => ExportService()),
        ChangeNotifierProvider<VaultService>(
          create: (_) => vaultService ?? VaultService(),
        ),
        ChangeNotifierProvider<TrashService>(create: (_) => TrashService()),
        ChangeNotifierProvider<SkinThemeService>(
          create: (_) => SkinThemeService(),
        ),
      ],
      child: MaterialApp(
        theme: EPlayerTheme.darkTheme,
        debugShowCheckedModeBanner: false,
        home: screen,
      ),
    );
  }

  Future<void> pumpAtSize(
    WidgetTester tester,
    Size size,
    Widget screen, {
    EdgeInsets viewInsets = EdgeInsets.zero,
    VaultService? vaultService,
  }) async {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      errors.add(details);
    };

    try {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      if (viewInsets != EdgeInsets.zero) {
        tester.view.viewInsets = FakeViewPadding(
          bottom: viewInsets.bottom,
          left: viewInsets.left,
          right: viewInsets.right,
          top: viewInsets.top,
        );
      }

      await tester.pumpWidget(wrapScreen(screen, vaultService: vaultService));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final overflowErrors = errors
          .where(
            (e) =>
                e.exceptionAsString().contains('RenderFlex overflowed') ||
                e.exceptionAsString().contains('OVERFLOWING') ||
                !e.exceptionAsString().contains('eplayer_engine.dll'),
          )
          .toList();

      expect(
        overflowErrors.map((e) => e.toString()).toList(),
        isEmpty,
        reason:
            'Zero layout/overflow errors expected at ${size.width.toInt()}x${size.height.toInt()}',
      );
    } finally {
      FlutterError.onError = previousOnError;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    }
  }

  const breakpoints = <String, Size>{
    'narrow_mobile_320x640': Size(320, 640),
    'landscape_844x390': Size(844, 390),
    'desktop_1440x900': Size(1440, 900),
  };

  group('Wave 3 Atlas Responsive Breakpoint Matrix (0 Overflows)', () {
    for (final entry in breakpoints.entries) {
      testWidgets('HomeScreen renders cleanly at ${entry.key}', (tester) async {
        await pumpAtSize(tester, entry.value, const HomeScreen());
      });

      testWidgets('LibraryScreen renders cleanly at ${entry.key}', (
        tester,
      ) async {
        await pumpAtSize(tester, entry.value, const LibraryScreen());
      });

      testWidgets('EnhanceScreen renders cleanly at ${entry.key}', (
        tester,
      ) async {
        await pumpAtSize(tester, entry.value, const EnhanceScreen());
      });

      testWidgets('CastingScreen renders cleanly at ${entry.key}', (
        tester,
      ) async {
        await pumpAtSize(tester, entry.value, const CastingScreen());
      });

      testWidgets('SettingsScreen renders cleanly at ${entry.key}', (
        tester,
      ) async {
        await pumpAtSize(tester, entry.value, const SettingsScreen());
      });

      testWidgets('VaultScreen renders cleanly at ${entry.key}', (
        tester,
      ) async {
        final dir = Directory.systemTemp.createTempSync('w3_vault_');
        addTearDown(() => dir.delete(recursive: true));
        await pumpAtSize(tester, entry.value, const VaultScreen());
      });
    }

    testWidgets(
      'JumpToTimeDialog renders cleanly in compact landscape with keyboard open',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(844, 390),
          Scaffold(
            body: JumpToTimeDialog(
              currentPosition: const Duration(minutes: 2),
              totalDuration: const Duration(minutes: 20),
              onSeek: (_) {},
            ),
          ),
          viewInsets: const EdgeInsets.only(bottom: 180),
        );
      },
    );

    testWidgets('CastingScreen Cast to Device tab renders cleanly at 320x640', (
      tester,
    ) async {
      await pumpAtSize(tester, const Size(320, 640), const CastingScreen());
      await tester.tap(find.text('Cast to Device'));
      await tester.pumpAndSettle();
      expect(find.text('Open Radar Hub'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('VaultScreen unlocked view renders cleanly at 320x640', (
      tester,
    ) async {
      final dir = harness.createTempDirectory('w3_vault_unlocked_');
      final vaultService = VaultService(
        initialVaultDirOverride: dir.path,
        internalVaultDirProvider: () async => dir,
        externalDriveRootsProvider: () => const [],
      );
      await tester.runAsync(() async {
        await vaultService.setPin('1234');
        await vaultService.verifyPin('1234');
      });

      await pumpAtSize(
        tester,
        const Size(320, 640),
        const VaultScreen(),
        vaultService: vaultService,
      );
      expect(find.text('Master Vault Unlocked'), findsOneWidget);
      expect(find.text('AES-GCM'), findsOneWidget);
    });
  });

  group('Wave 3 Iris & Nova Tokens + Kai Ping Probe', () {
    test('EDesign.tabularFigures exposes FontFeature.tabularFigures()', () {
      expect(
        EDesign.tabularFigures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    test('EDesign.friendlyErrorMessage hides raw platform exceptions with clear guidance', () {
      expect(
        EDesign.friendlyErrorMessage(
          const SocketException('Connection refused (OS Error: 111)'),
          fallbackAction: 'Stream check',
        ),
        contains('Wi-Fi / LAN access'),
      );
      expect(
        EDesign.friendlyErrorMessage(
          TimeoutException('Timed out after 3000ms'),
          fallbackAction: 'Server ping',
        ),
        contains('timed out'),
      );
      expect(
        EDesign.friendlyErrorMessage(
          const FileSystemException('Permission denied', '/private/secret.mp4'),
          fallbackAction: 'Import media',
        ),
        contains('storage permissions'),
      );
      expect(
        EDesign.friendlyErrorMessage(
          Exception('AES-GCM MAC tamper detected'),
          fallbackAction: 'Decrypt media',
        ),
        contains('wrong PIN'),
      );
      expect(
        EDesign.friendlyErrorMessage(
          Exception('macOS machine firewall blocked port'),
          fallbackAction: 'Stream load failed.',
        ),
        equals('Stream load failed. Please try again.'),
      );
    });

    testWidgets(
      'CastingScreen Test Ping validates empty URL and reports real measured RTT or error',
      (tester) async {
        String? probedHost;
        int? probedPort;

        await pumpAtSize(
          tester,
          const Size(844, 640),
          CastingScreen(
            pingProbe: (host, port) async {
              probedHost = host;
              probedPort = port;
              return 42;
            },
          ),
        );

        // 1. Empty URL prompts user instead of reporting fake 15ms
        await tester.tap(find.text('Test Ping'));
        await tester.pump();
        expect(find.textContaining('Enter a stream URL above'), findsOneWidget);
        expect(probedHost, isNull);

        // 2. Valid URL measures actual probe RTT and preserves measured value
        await tester.enterText(
          find.byType(TextField).first,
          'rtsp://192.168.1.40:8554/live',
        );
        await tester.tap(find.text('Test Ping'));
        await tester.pumpAndSettle();
        expect(probedHost, equals('192.168.1.40'));
        expect(probedPort, equals(8554));
        expect(find.text('42 ms'), findsOneWidget);
      },
    );
  });
}
