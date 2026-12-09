package matek0611.lsp;

import com.intellij.openapi.project.Project;
import com.intellij.openapi.project.ProjectManager;
import com.intellij.platform.lsp.api.LspServerManager;
import matek0611.settings.TopazSettings;
import matek0611.toolchain.TopazToolchain;
import org.jetbrains.annotations.NotNull;

public final class TopazLsp {
    private TopazLsp() {
    }

    public static boolean isSupported() {
        try {
            Class.forName("com.intellij.platform.lsp.api.LspServerSupportProvider", false, TopazLsp.class.getClassLoader());
            return true;
        } catch (ClassNotFoundException e) {
            return false;
        }
    }

    public static boolean isActive(@NotNull Project project) {
        return isSupported()
                && TopazSettings.getInstance().getState().useLanguageServer
                && TopazToolchain.findServer(project) != null;
    }

    public static void restartAll() {
        if (!isSupported()) {
            return;
        }

        for (Project project : ProjectManager.getInstance().getOpenProjects()) {
            LspServerManager.getInstance(project).stopAndRestartIfNeeded(TopazLspServerSupportProvider.class);
        }
    }
}
