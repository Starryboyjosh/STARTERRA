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

    // *** CÓDIGO FINAL DE JVM TARGET MOVIDO A allprojects ***
    // Esto fuerza la consistencia de Java 17 antes de la evaluación, resolviendo el error.
    
    if (project.plugins.hasPlugin("kotlin-android")) {
        project.extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinJvmProjectExtension>("kotlin") {
            jvmToolchain(17) 
        }
    }
    
    project.tasks.withType<JavaCompile>().configureEach {
        // La sintaxis corregida con .toString()
        sourceCompatibility = JavaVersion.VERSION_17.toString()
        targetCompatibility = JavaVersion.VERSION_17.toString()
    }
    // ******************************************************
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

// *** ¡ELIMINAR EL BLOQUE subprojects QUE ESTABA AQUÍ ABAJO! ***
// (No debe haber más código aquí)