// Generic Consumer App Factory Headless UI Audit Harness.
// Emits build/ui_audit/audit_report.json compatible with tool/score_ux_audit.py.
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class UiAuditProfile {
  const UiAuditProfile({
    required this.id,
    required this.locale,
    required this.brightness,
    required this.size,
    required this.textScale,
    this.textDirection = TextDirection.ltr,
  });

  final String id;
  final Locale locale;
  final Brightness brightness;
  final Size size;
  final double textScale;
  final TextDirection textDirection;
}

class UiAuditFinding {
  const UiAuditFinding({
    required this.category,
    required this.screen,
    required this.profile,
    required this.message,
  });

  final String category;
  final String screen;
  final String profile;
  final String message;

  Map<String, dynamic> toJson() => {
        'category': category,
        'screen': screen,
        'profile': profile,
        'message': message,
      };
}

class UiAuditRecorder {
  final List<String> profiles = [];
  final List<UiAuditFinding> findings = [];

  Future<void> auditScreen(
    WidgetTester tester, {
    required UiAuditProfile profile,
    required String screenName,
    required Widget child,
    double minTouchTargetDp = 44.0,
  }) async {
    if (!profiles.contains(profile.id)) {
      profiles.add(profile.id);
    }

    tester.view.physicalSize = profile.size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final previousHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };

    try {
      await tester.pumpWidget(
        MaterialApp(
          locale: profile.locale,
          theme: ThemeData(brightness: profile.brightness, useMaterial3: true),
          home: Directionality(
            textDirection: profile.textDirection,
            child: MediaQuery(
              data: MediaQueryData(
                size: profile.size,
                textScaler: TextScaler.linear(profile.textScale),
              ),
              child: child,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = previousHandler;
    }

    for (final err in errors) {
      final text = err.exceptionAsString();
      final category = text.contains('overflowed') ? 'overflow' : 'crash';
      findings.add(
        UiAuditFinding(
          category: category,
          screen: screenName,
          profile: profile.id,
          message: text.split('\n').first,
        ),
      );
    }

    // Check minimum thumb-friendly touch targets (>= 44 dp) on buttons.
    for (final finder in [find.byType(ElevatedButton), find.byType(FilledButton), find.byType(IconButton)]) {
      for (final element in finder.evaluate()) {
        final box = element.renderObject;
        if (box is RenderBox && box.hasSize) {
          if (box.size.width < minTouchTargetDp || box.size.height < minTouchTargetDp) {
            findings.add(
              UiAuditFinding(
                category: 'touch_target',
                screen: screenName,
                profile: profile.id,
                message: 'Control ${element.widget.runtimeType} is ${box.size.width.toStringAsFixed(0)}x${box.size.height.toStringAsFixed(0)}dp (< ${minTouchTargetDp.toStringAsFixed(0)}dp)',
              ),
            );
          }
        }
      }
    }
  }

  void writeReport([String path = 'build/ui_audit/audit_report.json']) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'profiles': profiles,
        'findings': findings.map((f) => f.toJson()).toList(),
      }),
    );
  }
}
