/* (3.203.0 – his brief "Sketchline Lion – Android Compatibility आणि Skeleton Loading", part 1) THE STATUS BAR AND THE NAVIGATION BAR –
 * ONE PLACE. Every Android version is edge-to-edge now (MainActivity.kt → enableEdgeToEdge(); here SystemUiMode.edgeToEdge): the page is
 * drawn under both bars, which are transparent, and every screen keeps its header, its content and its buttons clear of them by the
 * insets Flutter gives (SafeArea, MediaQuery padding) – exactly as Android 15 and 16 already did for this app.
 *   - the status bar: its icons white over a dark / coloured top, dark over a light top;
 *   - the navigation bar: transparent (the gesture line or the three buttons over the page); with three buttons Android draws its own
 *     soft backing (contrast enforced); its icons by what is under it – the page of the screen (light or dark).
 * No colour is given to a bar any more (Window.setStatusBarColor / setNavigationBarColor are deprecated from Android 15 – Flutter
 * calls them only below Android 15, and only to make them transparent). */
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SysBars {
  SysBars._();

  /// what every screen starts from (main.dart): both bars transparent, white status icons (the start screen's navy at the top)
  static const start = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: true,
  );

  /// once, when the app starts (main.dart): edge-to-edge on every Android version, both bars transparent
  static Future<void> edgeToEdge() async {
    if (!Platform.isAndroid) return;
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {/* an engine without it: the window is edge-to-edge by MainActivity anyway */}
    SystemChrome.setSystemUIOverlayStyle(start);
  }

  /// [darkTop] – a dark / coloured top under the status bar (white icons); [darkBottom] – a dark page under the navigation bar
  static SystemUiOverlayStyle on({required bool darkTop, required bool darkBottom}) => start.copyWith(
        statusBarIconBrightness: darkTop ? Brightness.light : Brightness.dark,
        statusBarBrightness: darkTop ? Brightness.dark : Brightness.light, // (an iPhone's own words for the same)
        systemNavigationBarIconBrightness: darkBottom ? Brightness.light : Brightness.dark,
      );

  /// a dark / coloured top (a band, a navy header) over the page of this screen's theme
  static SystemUiOverlayStyle darkTop(BuildContext context) => on(darkTop: true, darkBottom: darkPage(context));

  /// the page itself at the top (light, or dark in the dark mode) over the page of this screen's theme
  static SystemUiOverlayStyle lightTop(BuildContext context) => on(darkTop: darkPage(context), darkBottom: darkPage(context));

  /// the page of this screen is dark (an HR look like Midnight Gold)
  static bool darkPage(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
}
