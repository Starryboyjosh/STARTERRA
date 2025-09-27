// D:\Josue\Documents\STARTERRA\android\build.gradle.kts

plugins {
    id("com.android.application") version "8.7.0" apply false 
    id("org.jetbrains.kotlin.android") version "1.9.23" apply false 
    id("com.android.library") version "8.7.0" apply false 
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// *** CÓDIGO FINAL Y ESTÁNDAR PARA FORZAR JAVA 17 GLOBALMENTE ***
// Esto sobrescribe la configuración de Java 8 de la librería.
subprojects {
    // Configuración para el compilador de Java
    project.tasks.withType<JavaCompile>().configureEach {
        sourceCompatibility = JavaVersion.VERSION_17.toString()
        targetCompatibility = JavaVersion.VERSION_17.toString()
    }

    // Configuración para el compilador de Kotlin
    project.tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        kotlinOptions {
            jvmTarget = JavaVersion.VERSION_17.toString()
        }
    }
}
// *************************************************************