import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../app/theme/app_colors.dart';
import 'constants/app_info.dart';

/// Preferred size on a large monitor. Smaller screens get a window that
/// still fits inside the work area so the title bar is not off-screen.
const _preferredSize = Size(1360, 860);
const _minimumSize = Size(1024, 720);

/// Prepares the desktop window and loads UI preferences.
///
/// Medical data is not touched here. The database file will live in the
/// per-user app-data directory once Drift is added.
Future<SharedPreferences> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_isDesktopHost) {
    await windowManager.ensureInitialized();
    final frame = await _fittedWindowSize();
    final options = WindowOptions(
      size: frame,
      minimumSize: Size(
        math.min(_minimumSize.width, frame.width),
        math.min(_minimumSize.height, frame.height),
      ),
      center: true,
      title: AppInfo.appName,
      backgroundColor: AppColors.canvas,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  return SharedPreferences.getInstance();
}

Future<Size> _fittedWindowSize() async {
  try {
    final display = await screenRetriever.getPrimaryDisplay();
    final work = display.visibleSize ?? display.size;
    return Size(
      _fit(work.width, _preferredSize.width),
      _fit(work.height, _preferredSize.height),
    );
  } catch (_) {
    return _preferredSize;
  }
}

/// Uses [preferred] on a large display, and stays inside the work area
/// on a smaller one.
double _fit(double available, double preferred) {
  final limit = math.max(640.0, available - 32);
  return math.min(preferred, limit);
}

bool get _isDesktopHost {
  if (kIsWeb) return false;
  return switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.linux ||
    TargetPlatform.macOS => true,
    _ => false,
  };
}
