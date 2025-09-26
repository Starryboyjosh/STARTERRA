plugins {
    // Versiones unificadas para evitar el conflicto de classpath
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

// *** CÓDIGO AÑADIDO PARA FORZAR CONSISTENCIA JVM EN LIBRERÍAS ***
subprojects {
    afterEvaluate {
        if (it.plugins.hasPlugin("kotlin-android")) {
            it.extensions.configure<org.jetbrains.kotlin.gradle.dsl.KotlinJvmProjectExtension>("kotlin") {
                jvmToolchain(17) 
            }
        }
        
        it.tasks.withType<JavaCompile>().configureEach {
            sourceCompatibility = JavaVersion.VERSION_17
            targetCompatibility = JavaVersion.VERSION_17
        }
    }
}
// ***************************************************************