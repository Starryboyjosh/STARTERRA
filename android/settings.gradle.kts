pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    
    // CORRECCIÓN 1: Versión de Android Gradle Plugin (AGP) a 8.7.0
    id("com.android.application") version "8.7.0" apply false
    
    // CORRECCIÓN 2 CLAVE: Versión de Kotlin actualizada a 1.9.23 (para eliminar el conflicto)
    id("org.jetbrains.kotlin.android") version "1.9.23" apply false 
}

include(":app")