package com.matek.topaz.settings;

import com.intellij.openapi.application.ApplicationManager;

public class TopazInspectorPathResolver {
    public static TopazSettings settings() {
        return ApplicationManager.getApplication().getService(TopazSettings.class);
    }

    public static String defaultInspectorPath() {
        String env = System.getenv("TOPAZ_INSPECTOR");
        if (env != null && !env.isBlank())
            return env;

        return "topaz-inspector";
    }

    public static String resolve() {
        String configured = settings().getInspectorPath();
        if (configured != null && !configured.isBlank())
            return configured;

       return defaultInspectorPath();
    }
}
