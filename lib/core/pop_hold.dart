/// (3.268.0) A page over which nothing opens by itself: marking IN / OUT, a photo being taken, the policy's acceptance, a call. Its State carries this mixin; the pop-up cards (screens/note_layer.dart) wait until it is closed.
library;

import 'package:flutter/widgets.dart';

mixin PopHold<T extends StatefulWidget> on State<T> {
  static int held = 0;

  @override
  void initState() {
    super.initState();
    held++;
  }

  @override
  void dispose() {
    held--;
    super.dispose();
  }
}
