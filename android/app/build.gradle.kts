import java.util.Properties
import java.io.FileInputStream

val keyProps = Properties().apply { val f = rootProject.file("key.properties"); if (f.exists()) FileInputStream(f).use { load(it) } }

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// (3.42.0) Firebase (the notifications at once, also with the app closed): only when the build put its settings here (the GitHub
// secret GOOGLE_SERVICES_JSON – never in git, the repository is public). Without them the app is built as before.
if (file("google-services.json").exists()) apply(plugin = "com.google.gms.google-services")

// (3.165.0, asked 21-11-2026: "si.sketchline.lion he tu kr") THE PLAY STORE'S APP is built with RCL_STORE=play: its own package
// (a new app for Android), the name LION and no "install a file" permission (src/play/AndroidManifest.xml). The app given by its
// file keeps the id it was installed with (below) – with another id no phone of today could take its update. The code's own
// name (namespace, the Kotlin classes) is si.sketchline.lion for both (his word of 21-11-2026: the old name is not to be seen).
val playStore = System.getenv("RCL_STORE") == "play"
// (27-11-2026, his answers: each module its own app, like FALCON; HR first – ELEPHANT) HR's own app: built with RCL_STORE=elephant
// (and --dart-define=APP=elephant – lib/core/app_kind.dart). A Play Store app like LION's: its own package, its name, no "install a
// file" permission (src/elephant/AndroidManifest.xml); the same code as LION.
val elephant = System.getenv("RCL_STORE") == "elephant"

android {
    namespace = "si.sketchline.lion"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = if (elephant) "si.sketchline.elephant" else if (playStore) "si.sketchline.lion" else "in.rachana.rcl.rcl_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(24, flutter.minSdkVersion)      // (3.27.0) the app lock (local_auth) needs Android 7 or newer
        targetSdk = flutter.targetSdkVersion
        // (20-11-2026) the Google Maps key from the build's environment (the GitHub secret MAPS_API_KEY); empty = the OpenStreetMap map, no Google
        manifestPlaceholders["MAPS_API_KEY"] = System.getenv("MAPS_API_KEY") ?: ""
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // (3.19.1, asked 17-10-2026: "android warti app updet krtana khup slow hote te speed up kr") only the phones' processors are
    // packed: the emulators' parts (x86_64 – 18 MB of ML Kit) are left out. The release also makes one file per processor
    // (RCL_ABIS, the same version code): a phone's update downloads only its own (lib/core/update.dart). (ndk.abiFilters is not
    // used: the build check showed it left every processor in – the native libraries are left out when packed.)
    val keepAbis = (System.getenv("RCL_ABIS") ?: "armeabi-v7a,arm64-v8a").split(",").map { it.trim() }
    packaging {
        jniLibs {
            excludes += listOf("armeabi-v7a", "arm64-v8a", "x86", "x86_64").filter { it !in keepAbis }.map { "**/$it/**" }
        }
    }

    if (playStore) sourceSets.getByName("release").manifest.srcFile("src/play/AndroidManifest.xml")
    if (elephant) sourceSets.getByName("release").manifest.srcFile("src/elephant/AndroidManifest.xml")

    signingConfigs {
        create("release") {
            if (keyProps.isNotEmpty()) {
                keyAlias = keyProps["keyAlias"] as String
                keyPassword = keyProps["keyPassword"] as String
                storeFile = rootProject.file(keyProps["storeFile"] as String)
                storePassword = keyProps["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = if (keyProps.isNotEmpty()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")      // (3.1.8) ML Kit
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.appcompat:appcompat:1.7.1")      // (3.27.0) the AppCompat themes the fingerprint box needs
    implementation("androidx.activity:activity-ktx:1.10.1")      // (3.203.0) enableEdgeToEdge() (MainActivity.kt) – Google Play's edge-to-edge for every Android version
    implementation("com.google.android.play:integrity:1.4.0")      // (3.136.0, rcl-hr step 16) the phone's own proof for a punch
    // (3.146.0) the camera's readers from Google Play services (android/build.gradle.kts) – named here for MlReady.kt, which asks
    // Play services to fetch them when the app opens
    implementation("com.google.android.gms:play-services-location:21.2.0")      // (3.271.0) the location service (TrackKit.kt) – the version geolocator brings
    implementation("com.google.android.gms:play-services-base:18.5.0")
    implementation("com.google.android.gms:play-services-mlkit-text-recognition:19.0.1")
    implementation("com.google.android.gms:play-services-mlkit-face-detection:17.1.0")
    implementation("com.google.android.gms:play-services-mlkit-barcode-scanning:18.3.1")
    // (3.202.0) the sign-in code read from its SMS – SMS User Consent ("Allow", one tap) and SMS Retriever (no tap) – no SMS permission (SmsKit.kt)
    implementation("com.google.android.gms:play-services-auth-api-phone:18.1.0")
}
