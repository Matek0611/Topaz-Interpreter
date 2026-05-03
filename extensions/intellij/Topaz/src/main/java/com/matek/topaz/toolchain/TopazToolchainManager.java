package com.matek.topaz.toolchain;

import com.intellij.openapi.application.ApplicationManager;
import com.intellij.openapi.project.Project;
import com.matek.topaz.inspector.TopazInspectorRouter;
import com.matek.topaz.inspector.TopazInspectorService;
import com.matek.topaz.protocol.TIPPacket;
import com.matek.topaz.settings.TopazSettings;

public class TopazToolchainManager {
    private final Project project;
    private final TopazInspectorService inspectorService = TopazInspectorService.getInstance();

    public TopazToolchainManager(Project project) {
        this.project = project;
    }

    public static TopazSettings settings() {
        return ApplicationManager.getApplication().getService(TopazSettings.class);
    }

    public void start() throws Exception {
        String path = settings().getInspectorPath();
        inspectorService.start(path, this::handlePacket);
    }

    public void restart() throws Exception {
        stop();
        start();
    }

    public void send(TIPPacket p) throws Exception {
        inspectorService.send(p);
    }

    public void stop() {
        inspectorService.stop();
    }

    public TopazInspectorService getInspectorService() {
        return inspectorService;
    }

    private void handlePacket(TIPPacket p) {
        TopazInspectorRouter.handle(inspectorService, project, p);
    }
}
