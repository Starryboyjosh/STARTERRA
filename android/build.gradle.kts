// D:\Josue\Documents\STARTERRA\android\build.gradle.kts

plugins {
    // CORRECCIÓN CLAVE: Usar la versión 8.7.0 que el sistema ya tiene en el classpath
    id("com.android.application") version "8.7.0" apply false 
    
    // Versión de Kotlin que ya establecimos (1.9.23)
    id("org.jetbrains.kotlin.android") version "1.9.23" apply false 
    
    // CORRECCIÓN CLAVE: Usar la versión 8.7.0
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