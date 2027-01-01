/// (3.277.0, 02-01-2027 – his words: "approvals messges ani baki gkati hr che mechanical madhe disatat … ek modual madhle gkati dusre modual madhe nko") WHICH MODULE IS OPEN NOW – what the notifications go by: the pop-up cards, the
/// list, the counts, "Waiting for you" and Clear show only the open module's (core/notes.dart `skip`).
///   [ModuleHere.base]  – the site's own pages: 'hr' · 'mechanical' · '' (the site home, where no module is chosen yet: every module's) – screens/note_layer.dart gives it from the session;
///   [InModule]         – a module opened OVER them (Store, Purchase, Engineering, HR over Vehicle): its first page's State carries this mixin. **A NEW module's first page** carries it too.
library;

import 'package:flutter/widgets.dart';

class ModuleHere {
  static String Function()? base;
  static final List<(Object, String)> _over = [];

  /// told (after the frame) when a module was opened over the pages or closed again
  static final moved = ValueNotifier<int>(0);

  static String get now => _over.isNotEmpty ? _over.last.$2 : base?.call() ?? '';

  static void _tell() => WidgetsBinding.instance.addPostFrameCallback((_) => moved.value++);
}

mixin InModule<T extends StatefulWidget> on State<T> {
  /// the module of this page; null = not one opened over the others
  String? get moduleKey;

  @override
  void initState() {
    super.initState();
    final k = moduleKey;
    if (k == null) return;
    ModuleHere._over.add((this, k));
    ModuleHere._tell();
  }

  @override
  void dispose() {
    final n = ModuleHere._over.length;
    ModuleHere._over.removeWhere((x) => identical(x.$1, this));
    if (ModuleHere._over.length != n) ModuleHere._tell();
    super.dispose();
  }
}
