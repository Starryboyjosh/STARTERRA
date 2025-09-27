// D:\Josue\Documents\STARTERRA\android\app\build.gradle.kts

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.starrterra"
    compileSdk = flutter.compileSdkVersion
    
    // CORRECCIÓN NDK: Usar la versión instalada 29.0.14033849
    ndkVersion = "29.0.14033849" 

    compileOptions {
        // CORRECCIÓN JVM TARGET: Forzar Java 17
        sourceCompatibility = JavaVersion.VERSION_17 
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        // CORRECCIÓN JVM TARGET: Forzar Target 17
        jvmTarget = JavaVersion.VERSION_17.toString() 
    }

    defaultConfig {
        applicationId = "com.example.starrterra"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    
    // *** CÓDIGO FINAL CLAVE: FORZAR TOOLCHAIN DE KOTLIN A JAVA 17 ***
    // Esto resuelve el error Inconsistent JVM-target (1.8 y 21).
    extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinJvmProjectExtension>("kotlin") {
        jvmToolchain(17)
    }
    // ***************************************************************
}

dependencies {
    // CORRECCIÓN DESUGARING: Actualizar a 2.1.4
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}