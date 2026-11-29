import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val admobAndroidAppId = providers.gradleProperty("ADMOB_ANDROID_APP_ID").orNull
val buildingRelease = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true) ||
        it.substringAfterLast(":") in listOf("assemble", "build", "bundle")
}
if (buildingRelease && (
    admobAndroidAppId == null ||
    !Regex("^ca-app-pub-[0-9]+~[0-9]+$").matches(admobAndroidAppId) ||
    admobAndroidAppId.startsWith("ca-app-pub-3940256099942544~")
)) {
    throw GradleException(
        "Release requires -PADMOB_ANDROID_APP_ID with a production AdMob app ID",
    )
}

val releaseSigning = Properties()
val releaseSigningFile = rootProject.file("key.properties")
if (releaseSigningFile.isFile) {
    releaseSigningFile.inputStream().use { releaseSigning.load(it) }
}
val releaseSigningReady = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !releaseSigning.getProperty(it).isNullOrBlank() }
if (buildingRelease && (!releaseSigningReady ||
    !rootProject.file(releaseSigning.getProperty("storeFile", "")).isFile)) {
    throw GradleException("Release requires a valid local android/key.properties and production keystore; debug signing is forbidden")
}

android {
    namespace = "com.duyhtp.ailakegiamao"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.duyhtp.ailakegiamao"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAndroidAppId
            ?: "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        create("production") {
            if (releaseSigningReady) {
                storeFile = rootProject.file(releaseSigning.getProperty("storeFile"))
                storePassword = releaseSigning.getProperty("storePassword")
                keyAlias = releaseSigning.getProperty("keyAlias")
                keyPassword = releaseSigning.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("production")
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
