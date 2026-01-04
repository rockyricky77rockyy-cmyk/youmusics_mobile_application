allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// 1. ROBUST PATH FIX: Use the parent folder explicitly
val newBuildDir = rootProject.projectDir.parentFile.resolve("build")
rootProject.layout.buildDirectory.value(rootProject.layout.dir(rootProject.provider { newBuildDir }))

subprojects {
    // 2. APPLY TO SUBPROJECTS
    val newSubprojectBuildDir = newBuildDir.resolve(project.name)
    project.layout.buildDirectory.value(project.layout.dir(project.provider { newSubprojectBuildDir }))
}

subprojects {
    // 3. THE MISSING LINK: This tells Flutter to wait for the app to finish building
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
