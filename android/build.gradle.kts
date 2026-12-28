import com.android.build.gradle.LibraryExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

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

// Compatibility bridge for legacy Flutter Android plugins (such as on_audio_query_android)
// under modern AGP (8+/9+) and Kotlin 2.x toolchains.
subprojects {
    plugins.withId("com.android.library") {
        afterEvaluate {
            val androidExt = extensions.findByType(LibraryExtension::class.java)
            if (androidExt != null) {
                if (androidExt.namespace.isNullOrEmpty()) {
                    val manifestFile = file("src/main/AndroidManifest.xml")
                    var resolvedNamespace = project.group.toString()
                    if (manifestFile.exists()) {
                        val content = manifestFile.readText()
                        val match = Regex("""package\s*=\s*"([^"]+)"""").find(content)
                        if (match != null) {
                            resolvedNamespace = match.groupValues[1]
                            val updated = content.replace(Regex("""\s*package\s*=\s*"[^"]+""""), "")
                            manifestFile.writeText(updated)
                        }
                    }
                    if (resolvedNamespace.isNotBlank()) {
                        androidExt.namespace = resolvedNamespace
                    }
                }
                if ((androidExt.defaultConfig.minSdk ?: 0) < 21) {
                    androidExt.defaultConfig.minSdk = 21
                }
                androidExt.compileOptions {
                    sourceCompatibility = JavaVersion.VERSION_17
                    targetCompatibility = JavaVersion.VERSION_17
                }
            }
        }
    }

    tasks.withType<KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(JvmTarget.JVM_17)
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
