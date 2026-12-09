package matek0611.lsp;

import com.intellij.notification.NotificationAction;
import com.intellij.notification.NotificationGroupManager;
import com.intellij.notification.NotificationType;
import com.intellij.openapi.options.ShowSettingsUtil;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.util.Key;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.platform.lsp.api.LspServer;
import com.intellij.platform.lsp.api.LspServerSupportProvider;
import com.intellij.platform.lsp.api.lsWidget.LspServerWidgetItem;
import matek0611.assets.TopazIcons;
import matek0611.settings.TopazConfigurable;
import matek0611.settings.TopazSettings;
import matek0611.toolchain.TopazToolchain;
import org.jetbrains.annotations.NotNull;

import java.nio.file.Path;

public class TopazLspServerSupportProvider implements LspServerSupportProvider {
    private static final Key<Boolean> NOTIFIED = Key.create("topaz.server.missing.notified");

    @Override
    public void fileOpened(@NotNull Project project, @NotNull VirtualFile file,
                           @NotNull LspServerSupportProvider.LspServerStarter serverStarter) {
        if (!TopazLspServerDescriptor.isTopazFile(file) || !TopazSettings.getInstance().getState().useLanguageServer) {
            return;
        }

        Path server = TopazToolchain.findServer(project);

        if (server == null) {
            notifyMissing(project);
            return;
        }

        serverStarter.ensureServerStarted(new TopazLspServerDescriptor(project, server));
    }

    @Override
    public LspServerWidgetItem createLspServerWidgetItem(@NotNull LspServer lspServer, VirtualFile currentFile) {
        return new LspServerWidgetItem(lspServer, currentFile, TopazIcons.MAIN, TopazConfigurable.class);
    }

    private static void notifyMissing(@NotNull Project project) {
        if (Boolean.TRUE.equals(project.getUserData(NOTIFIED))) {
            return;
        }

        project.putUserData(NOTIFIED, true);

        NotificationGroupManager.getInstance()
                .getNotificationGroup("Topaz")
                .createNotification("Topaz language server not found",
                        "Completion, diagnostics and navigation need the topaz-lsp executable.",
                        NotificationType.WARNING)
                .addAction(NotificationAction.createSimple("Configure",
                        () -> ShowSettingsUtil.getInstance().showSettingsDialog(project, TopazConfigurable.class)))
                .notify(project);
    }
}
