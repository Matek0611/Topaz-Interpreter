package com.matek.topaz.toolchain;

import com.intellij.openapi.Disposable;
import com.intellij.openapi.components.Service;
import com.intellij.openapi.editor.EditorFactory;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.ui.Messages;
import com.intellij.openapi.util.Disposer;
import com.intellij.openapi.diagnostic.Logger;
import com.matek.topaz.inspector.TopazDocumentListener;
import org.jetbrains.annotations.NotNull;

@Service(Service.Level.PROJECT)
public final class TopazToolchainService {
    private static final Logger LOG = Logger.getInstance(TopazToolchainService.class);

    private final TopazToolchainManager toolchainManager;
    private final Disposable disposable = Disposer.newDisposable();

    public TopazToolchainService(@NotNull Project project) {
        toolchainManager = new TopazToolchainManager(project);

        EditorFactory.getInstance()
                .getEventMulticaster()
                .addDocumentListener(new TopazDocumentListener(), disposable);
        try {
            toolchainManager.start();
        } catch (Exception e) {
            LOG.warn("Failed to start Topaz inspector", e);
            Messages.showErrorDialog(project,
                    "Failed to start Topaz inspector. Please check its path in settings and make sure the inspector is working correctly. Error: " + e.getMessage(),
                    "Topaz Inspector" );
        }
    }

    public TopazToolchainManager getToolchainManager() {
        return toolchainManager;
    }

    public Disposable getDisposable() {
        return disposable;
    }
}
