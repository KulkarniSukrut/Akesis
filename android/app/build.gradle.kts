plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.github.kulkarnisukrut.akesis"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.github.kulkarnisukrut.akesis"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // CI builds a portable unsigned APK. Only local release builds use the
    // private signing identity, supplied explicitly by the owner.
    val signingPath = System.getenv("AKESIS_KEYSTORE")
    if (!signingPath.isNullOrBlank()) {
        val signingPassword = requireNotNull(System.getenv("AKESIS_SIGN_PASS")) {
            "Set AKESIS_SIGN_PASS for the release keystore"
        }
        val production = signingConfigs.create("production") {
            storeFile = file(signingPath)
            storeType = "PKCS12"
            storePassword = signingPassword
            keyAlias = "akesis"
            keyPassword = signingPassword
        }
        buildTypes.getByName("release").signingConfig = production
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
