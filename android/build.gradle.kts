import com.android.build.api.dsl.LibraryExtension
import com.android.build.api.dsl.ApplicationExtension
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile
import org.gradle.api.JavaVersion
import org.gradle.api.tasks.compile.JavaCompile
import org.gradle.jvm.toolchain.JavaLanguageVersion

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

// No global Java/Kotlin overrides; let each plugin/module manage its own targets to avoid mismatches

fun readManifestPackage(manifest: File): String? {
    return try {
        val dbFactory = DocumentBuilderFactory.newInstance()
        val dBuilder = dbFactory.newDocumentBuilder()
        val doc = dBuilder.parse(manifest)
        doc.documentElement.normalize()
        val pkg = doc.documentElement.getAttribute("package")
        if (pkg.isNullOrBlank()) null else pkg
    } catch (e: Exception) {
        null
    }
}

subprojects {
    plugins.withId("com.android.library") {
        val androidExt = extensions.findByName("android") as? LibraryExtension
        if (androidExt != null && androidExt.namespace.isNullOrEmpty()) {
            val manifestFile = file("src/main/AndroidManifest.xml")
            if (manifestFile.exists()) {
                val pkg = readManifestPackage(manifestFile)
                if (!pkg.isNullOrBlank()) {
                    androidExt.namespace = pkg
                    println("[namespace-fix] Set namespace for ${project.path} to ${pkg}")
                }
            }
        }
    }
}
