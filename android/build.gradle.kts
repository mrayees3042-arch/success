allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    val configureAction = Action<Project> {
        if (plugins.hasPlugin("com.android.library")) {
            val androidExtension = extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)
            if (androidExtension != null) {
                if (androidExtension.namespace == null) {
                    if (name == "flutter_bluetooth_serial") {
                        androidExtension.namespace = "io.github.edufolly.flutterbluetoothserial"
                    } else {
                        androidExtension.namespace = "com.example." + name.replace("-", "_")
                    }
                }
                if ((androidExtension.compileSdk ?: 0) < 35) {
                    androidExtension.compileSdk = 35
                }
            }
        }
    }
    if (state.executed) {
        configureAction.execute(this)
    } else {
        afterEvaluate(configureAction)
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
