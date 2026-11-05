import org.jetbrains.intellij.platform.gradle.TestFrameworkType

plugins {
    id("org.jetbrains.kotlin.jvm")
    id("org.jetbrains.changelog")
    id("org.jetbrains.intellij.platform")
}

intellijPlatform {
    pluginConfiguration {
        name = "topaz-intellij-plugin"
    }
}

dependencies {
    testImplementation(libs.junit)

    intellijPlatform {
        intellijIdea("2025.3.5")
        testFramework(TestFrameworkType.Platform)
        bundledPlugin("org.jetbrains.plugins.textmate")
    }
}

tasks.named<Jar>("jar") {
    exclude("**/textmate/**")
}

tasks.prepareSandbox {
    outputs.upToDateWhen { false }

    val pluginName = intellijPlatform.pluginConfiguration.name.get()

    inputs.file("../shared/topaz.tmLanguage.json")

    from("src/main/resources/textmate") {
        into("$pluginName/textmate")
    }

    from("../shared/topaz.tmLanguage.json") {
        into("$pluginName/textmate/topaz.tmbundle/Syntaxes")
    }
}

tasks.processResources {
    duplicatesStrategy = DuplicatesStrategy.INCLUDE
}