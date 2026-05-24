package com.matek.topaz.syntax;

import com.intellij.openapi.project.Project;

public class TopazAnnotatorInfoType {
    private final String path;
    private final String content;
    private final Project project;

    public TopazAnnotatorInfoType(String path, String content, Project project) {
        this.path = path;
        this.content = content;
        this.project = project;
    }

    public String getPath() {
        return path;
    }

    public String getContent() {
        return content;
    }

    public Project getProject() {
        return project;
    }
}
