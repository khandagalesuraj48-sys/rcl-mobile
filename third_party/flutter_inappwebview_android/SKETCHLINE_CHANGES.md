# What Sketchline Lion changed in this copy

This folder is the published package **flutter_inappwebview_android 1.2.0-beta.3** (pub.dev, 04-02-2026; Apache License 2.0 –
see `LICENSE`), taken as it is, without its `example/` and `test/` folders. The app uses it through `dependency_overrides` in
`pubspec.yaml` instead of the copy from pub.dev.

## The one change (Sketchline Lion 3.203.0, 07-12-2026)

`android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/in_app_browser/InAppBrowserActivity.java`, `onCreate`:

```java
// before
if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
  getWindow().setStatusBarColor(Color.TRANSPARENT);
}
// now
if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP && Build.VERSION.SDK_INT < 35) {
  getWindow().setStatusBarColor(Color.TRANSPARENT);
}
```

**Why:** Google Play Console warns "Your app uses deprecated APIs or parameters for edge-to-edge – android.view.Window.setStatusBarColor –
com.pichillilorenzo.flutter_inappwebview_android.in_app_browser.InAppBrowserActivity.onCreate". `Window.setStatusBarColor` is deprecated
from Android 15 (API 35) and does nothing there (an app targeting API 35+ is edge-to-edge, its status bar is transparent). The scan of
the 3.202.0 bundle showed three places that call it: Flutter's own `FlutterFragmentActivity.onCreate` and `PlatformPlugin` call it only
below API 35; this activity called it on every version. Now it calls it only where it still works – the same on every phone as before.

No newer version fixes it: pub.dev's newest is 1.2.0-beta.3, and the plugin's own `master` still has the call (checked 07-12-2026).
The app never opens this in-app browser (it shows only `InAppWebView` for printing – `lib/web/print_view.dart`); the activity is in
the package's manifest, so its code is in every bundle.

**Going back:** remove `dependency_overrides` → `flutter_inappwebview_android` from `pubspec.yaml` (the pub.dev copy comes back).
When a newer published version guards the call itself, use it and remove this folder.
