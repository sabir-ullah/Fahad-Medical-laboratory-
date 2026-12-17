import 'package:material_ui/material_ui.dart';

/// Brand colors taken from the Fahad Medical Laboratory logo.
///
/// Teal is the only interactive accent. Blue and purple stay in the logo
/// and in rare status badges so the interface does not become a rainbow.
abstract final class AppColors {
  static const Color teal = Color(0xFF0F766E);
  static const Color tealBright = Color(0xFF14B8A6);
  static const Color blue = Color(0xFF0369A1);
  static const Color purple = Color(0xFF7C3AED);

  static const Color canvas = Color(0xFFF4F7F7);
  static const Color canvasDark = Color(0xFF101617);
  static const Color sidebar = Color(0xFF0C2F2C);
  static const Color sidebarDark = Color(0xFF071716);
  static const Color ink = Color(0xFF0F172A);
}
