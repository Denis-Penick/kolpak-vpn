plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "ru.colpak.vpn"
    compileSdk = flutter.compileSdkVersion
    // No ndkVersion here: nothing in this project compiles native code
    // (flutter_v2ray and mobile_scanner ship prebuilt .so/.aar), and
    // declaring one forces AGP to provision the full NDK toolchain even
    // for plain debug builds.

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "ru.colpak.vpn"
        // NOTE: this Flutter version's build tooling force-migrates a
        // hardcoded minSdk back to flutter.minSdkVersion (currently 24) on
        // every `flutter build`/`flutter run`, overriding any literal pin
        // placed here. flutter_v2ray itself only requires minSdk 21, so this
        // is still compatible; it just means the effective floor tracks
        // whatever this Flutter SDK defaults to, not a hard 21.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    // Required by flutter_v2ray: split native libs per ABI and avoid
    // stripping the ones the bundled xray-core .so files need.
    splits {
        abi {
            isEnable = true
            reset()
            include("armeabi-v7a", "arm64-v8a", "x86_64")
            isUniversalApk = true
        }
    }

    // Replaces the removed `android.bundle.enableUncompressedNativeLibs` Gradle
    // property: flutter_v2ray execs its native binary directly from the APK,
    // which requires it be stored uncompressed rather than extracted at install time.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    buildTypes {
        release {
            // TODO: add your own signing config before publishing to Google Play.
            signingConfig = signingConfigs.getByName("debug")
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
}
