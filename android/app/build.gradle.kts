import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Yayın imzası: anahtar repoda değildir. Sırayla YESIM_KEY_PROPERTIES ortam değişkeni,
// android/key.properties (git dışı) ve ~/.yesim-imza/key.properties aranır; hiçbiri yoksa
// derleme hata vermez, geliştirme (debug) anahtarıyla imzalanır.
val yayinImzasi = Properties().apply {
    val adaylar = listOfNotNull(
        System.getenv("YESIM_KEY_PROPERTIES"),
        rootProject.file("key.properties").path,
        System.getProperty("user.home") + "/.yesim-imza/key.properties",
    )
    adaylar.map { file(it) }.firstOrNull { it.exists() }?.let { load(FileInputStream(it)) }
}

android {
    namespace = "org.lifeos.yesim"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "org.lifeos.yesim"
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

    signingConfigs {
        if (yayinImzasi.containsKey("storeFile")) {
            create("yayin") {
                storeFile = file(yayinImzasi.getProperty("storeFile"))
                storePassword = yayinImzasi.getProperty("storePassword")
                keyAlias = yayinImzasi.getProperty("keyAlias")
                keyPassword = yayinImzasi.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (yayinImzasi.containsKey("storeFile")) {
                signingConfigs.getByName("yayin")
            } else {
                signingConfigs.getByName("debug")
            }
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
    // FileProvider: uygulama içi güncellemede APK'yı kurulum ekranına vermek için
    implementation("androidx.core:core-ktx:1.13.1")
}
