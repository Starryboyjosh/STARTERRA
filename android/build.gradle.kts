// D:\Josue\Documents\STARTERRA\android\build.gradle.kts

plugins {
    // La versión de Android puede variar (ej: 8.1.0)
    id("com.android.application") version "8.1.0" apply false 
    
    // CORRECCIÓN CLAVE: Actualizar Kotlin a 1.9.23
    id("org.jetbrains.kotlin.android") version "1.9.23" apply false 
    
    // La versión de Android puede variar (ej: 8.1.0)
    id("com.android.library") version "8.1.0" apply false 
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