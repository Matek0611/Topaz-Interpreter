package matek0611.lsp;

import com.intellij.execution.configurations.GeneralCommandLine;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.platform.lsp.api.ProjectWideLspServerDescriptor;
import matek0611.settings.TopazSettings;
import matek0611.toolchain.TopazToolchain;
import org.jetbrains.annotations.NotNull;

import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.Map;

final class TopazLspServerDescriptor extends ProjectWideLspServerDescriptor {
    private final Path server;

    TopazLspServerDescriptor(@NotNull Project project, @NotNull Path server) {
        super(project, "Topaz");
        this.server = server;
    }

    static boolean isTopazFile(@NotNull VirtualFile file) {
        String extension = file.getExtension();
        return "tpz".equalsIgnoreCase(extension) || "tpk".equalsIgnoreCase(extension);
    }

    @Override
    public boolean isSupportedFile(@NotNull VirtualFile file) {
        return isTopazFile(file);
    }

    @Override
    public @NotNull String getLanguageId(@NotNull VirtualFile file) {
        return "topaz";
    }

    @Override
    public @NotNull GeneralCommandLine createCommandLine() {
        GeneralCommandLine commandLine = new GeneralCommandLine(server.toString())
                .withCharset(StandardCharsets.UTF_8);

        Path packages = TopazToolchain.findPackages(server);
        if (packages != null) {
            commandLine.addParameter("--packages=" + packages);
        }

        commandLine.addParameter("--language=" + TopazSettings.getInstance().getState().messageLanguage);

        if (getProject().getBasePath() != null) {
            commandLine.setWorkDirectory(getProject().getBasePath());
        }

        return commandLine;
    }

    @Override
    public Object createInitializationOptions() {
        return Map.of("indentWidth", TopazSettings.getInstance().getState().indentWidth);
    }
}
