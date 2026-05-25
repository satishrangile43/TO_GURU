allprojects {
    repositories {
        google()
        mavenCentral()
    }

    // ==== LSTAR ERROR FIX (Ultimate Fix) ====
    // Ye isar_flutter_libs aur baaki libraries ko lStar dhundne se rok dega
    configurations.all {
        resolutionStrategy {
            force("androidx.core:core:1.6.0")
            force("androidx.core:core-ktx:1.6.0")
        }
    }
    // ========================================
}

// ==== Standard Flutter Build Directory Setup ====
val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// ================================================

subprojects {
    project.evaluationDependsOn(":app")
}

// ==== FUTURE PROOF NAMESPACE FIX ====
subprojects {
    plugins.withId("com.android.library") {
        val androidExt = project.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
        if (androidExt != null && androidExt.namespace == null) {
            androidExt.namespace = project.group.toString().ifBlank { 
                "com.example.${project.name.replace("-", ".")}" 
            }
        }
    }
}
// ====================================

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}