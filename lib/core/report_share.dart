/* (3.230.0, Mechanical update-359 – his words: "share pdf kel ki te auto whats app war jayla haw mg text asla tri jas bad diley tas good ani
 * ajun kay asel tr te pn de") SHARE OF A REPORT – only what is shown, in its order (RShare of the report):
 *   – Share PDF: the PDF (report_pdf.dart) made in the app's cache and handed STRAIGHT to WhatsApp (Android – ShareKit.kt, channel "sl/share":
 *     WhatsApp, else WhatsApp Business, else the phone's own share sheet); WhatsApp opens its own list to choose the contact or group;
 *   – Share WhatsApp text: the message in its parts, straight to WhatsApp the same way;
 *   – Download PDF: the same PDF in the phone's Downloads with a notification that opens it (AttendKit.saveDownload, Android 10+); else the
 *     phone's share sheet.
 * iPhone / Windows / a test: the phone's share (share_plus). Nothing is sent by the app itself; the person chooses whom in WhatsApp. */
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../web/files.dart' show handOver;
import 'attend.dart' show AttendKit;

const _ch = MethodChannel('sl/share');

/// The file handed to WhatsApp – written in the app's cache (cache/share/<name>); replaceable in a test.
Future<String> Function(Uint8List bytes, String name) shareFileOut = (bytes, name) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/share');
  await dir.create(recursive: true);
  final f = File('${dir.path}/$name');
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
};

/// The file and / or the message to WhatsApp: 'whatsapp' · 'chooser' (no WhatsApp on the phone) · 'sheet' (not Android); replaceable in a test.
Future<String> Function(String? path, String text, String title) shareSend = (path, text, title) async {
  if (Platform.isAndroid) {
    try {
      return await _ch.invokeMethod<String>('send', {'path': path, 'text': text, 'title': title}) ?? 'chooser';
    } on MissingPluginException {
      // an app of before (no channel): the phone's share below
    }
  }
  await SharePlus.instance.share(path == null ? ShareParams(text: text, subject: title) : ShareParams(files: [XFile(path, mimeType: 'application/pdf')], text: text, subject: title));
  return 'sheet';
};

/// The PDF in the phone's Downloads (true), else the phone's share; replaceable in a test.
Future<bool> Function(Uint8List bytes, String name, String note) shareDownload = (bytes, name, note) async {
  if (await AttendKit.kit.saveDownload(bytes, name, 'application/pdf', note)) return true;
  await handOver(bytes, name, 'application/pdf');
  return false;
};
