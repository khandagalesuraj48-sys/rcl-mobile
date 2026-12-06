/* (3.198.0 – his brief "HR APP – NEW UI IMPROVEMENTS": a paper's preview inside the app, a PDF too, with zoom) the pages of a PDF the app
 * keeps in its own cache, drawn by Android's PdfRenderer (android/…/PdfKit.kt, channel "sl/pdf"). null = this phone cannot draw it here
 * (an iPhone today, the tests): the viewer says so and offers the phone's own app for it. */
import 'package:flutter/services.dart';

class PdfPages {
  static const _ch = MethodChannel('sl/pdf');

  /// how many pages the file has (null: not drawn on this phone)
  static Future<int?> count(String path) async {
    try {
      return await _ch.invokeMethod<int>('pages', {'path': path});
    } catch (_) {
      return null;
    }
  }

  /// page [index] (from 0) as a PNG, [width] points wide (null: not drawn)
  static Future<Uint8List?> page(String path, int index, int width) async {
    try {
      return await _ch.invokeMethod<Uint8List>('page', {'path': path, 'index': index, 'width': width});
    } catch (_) {
      return null;
    }
  }
}
