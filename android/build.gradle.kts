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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
// home_widget 0.8.1 declares open ranges, which also select alpha SDKs.
// Keep its compile classpath and the app runtime on the same stable versions.
subprojects {
    if (name == "home_widget" || name == "app") {
        configurations.configureEach {
            resolutionStrategy.eachDependency {
                when ("${requested.group}:${requested.name}:${requested.version}") {
                    "androidx.glance:glance-appwidget:1.+" -> useVersion("1.1.1")
                    "androidx.work:work-runtime-ktx:2.+" -> useVersion("2.10.1")
                    "org.jetbrains.kotlinx:kotlinx-coroutines-android:1.+" -> useVersion("1.10.2")
                }
            }
        }
    }
}
