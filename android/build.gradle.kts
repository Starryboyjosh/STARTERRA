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

// *** CORRECCIÓN DE SINTAXIS KTS PARA FORZAR JVM TARGET 17 ***
subprojects {
    afterEvaluate {
        // Usa `project` en lugar de `it` para referenciar el submódulo
        if (project.plugins.hasPlugin("kotlin-android")) {
            // Sintaxis correcta para configurar JVM Toolchain 17
            project.extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinJvmProjectExtension>("kotlin") {
                jvmToolchain(17) 
            }
        }
        
        project.tasks.withType<JavaCompile>().configureEach {
            // Sintaxis correcta para configurar Source y Target Compatibility 17
            sourceCompatibility = JavaVersion.VERSION_17.toString()
            targetCompatibility = JavaVersion.VERSION_17.toString()
        }
    }
}
// ************************************************************