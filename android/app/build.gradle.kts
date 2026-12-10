import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val mapsLocalProperties = Properties()
rootProject.file("local.properties").takeIf { it.isFile }?.inputStream()?.use {
    mapsLocalProperties.load(it)
}

android {
    namespace = "com.example.treino_em_dia"
    compileSdk = maxOf(flutter.compileSdkVersion, 35)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

    defaultConfig {
        applicationId = "com.example.treino_em_dia"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        manifestPlaceholders["MAPS_API_KEY"] = mapsLocalProperties.getProperty("MAPS_API_KEY", "")
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
