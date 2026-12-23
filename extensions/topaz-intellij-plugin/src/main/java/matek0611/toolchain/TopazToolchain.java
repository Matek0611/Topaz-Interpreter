package matek0611.toolchain;

import com.intellij.ide.trustedProjects.TrustedProjects;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.util.SystemInfo;
import matek0611.settings.TopazSettings;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.io.File;
import java.nio.file.Files;
import java.nio.file.InvalidPathException;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

public final class TopazToolchain {
    private TopazToolchain() {
    }

    public static @Nullable Path findInterpreter(@Nullable Project project) {
        return find(project, TopazSettings.getInstance().getState().interpreterPath, "topaz");
    }

    public static @Nullable Path findServer(@Nullable Project project) {
        return find(project, TopazSettings.getInstance().getState().serverPath, "topaz-lsp");
    }

    public static @Nullable Path findPackages(@Nullable Path executable) {
        String configured = TopazSettings.getInstance().getState().packagesPath.trim();
        if (!configured.isEmpty()) {
            Path path = toPath(configured);
            return path != null && Files.isDirectory(path) ? path : null;
        }

        if (executable == null || executable.getParent() == null) {
            return null;
        }

        Path sibling = executable.getParent().resolveSibling("packages");
        return Files.isDirectory(sibling) ? sibling : null;
    }

    public static @Nullable Path findTpm(@Nullable Project project, @Nullable Path interpreter) {
        String configured = TopazSettings.getInstance().getState().tpmPath.trim();
        if (!configured.isEmpty()) {
            Path path = toPath(configured);
            return path != null && Files.isRegularFile(path) ? path : null;
        }

        List<Path> candidates = new ArrayList<>();
        String home = System.getenv("TOPAZ_HOME");
        if (home != null && !home.isBlank() && toPath(home) != null) {
            candidates.add(Path.of(home, "tools", "tpm", "main.tpz"));
        }
        if (interpreter != null && interpreter.getParent() != null && interpreter.getParent().getParent() != null) {
            candidates.add(interpreter.getParent().getParent().resolve("tools").resolve("tpm").resolve("main.tpz"));
        }
        if (project != null && project.getBasePath() != null && TrustedProjects.isProjectTrusted(project)) {
            candidates.add(Path.of(project.getBasePath(), "release", "tools", "tpm", "main.tpz"));
        }

        for (Path candidate : candidates) {
            if (Files.isRegularFile(candidate)) {
                return candidate;
            }
        }

        return null;
    }

    public static @Nullable String packageSetArgument(@Nullable Project project) {
        String configured = TopazSettings.getInstance().getState().packageSet.trim();
        if (configured.isEmpty() || (project != null && !TrustedProjects.isProjectTrusted(project))) {
            return null;
        }

        return "--package-set=" + configured;
    }

    private static @Nullable Path find(@Nullable Project project, @NotNull String configured, @NotNull String name) {
        if (!configured.trim().isEmpty()) {
            Path path = toPath(configured.trim());
            return path != null && Files.isRegularFile(path) ? path : null;
        }

        String file = SystemInfo.isWindows ? name + ".exe" : name;

        for (Path directory : candidateDirectories(project)) {
            Path path = directory.resolve(file);
            if (Files.isRegularFile(path)) {
                return path;
            }
        }

        return null;
    }

    private static @Nullable Path toPath(@NotNull String text) {
        try {
            return Path.of(text);
        } catch (InvalidPathException e) {
            return null;
        }
    }

    private static List<Path> candidateDirectories(@Nullable Project project) {
        List<Path> directories = new ArrayList<>();

        String home = System.getenv("TOPAZ_HOME");
        if (home != null && !home.isBlank() && toPath(home) != null) {
            directories.add(Path.of(home, "bin"));
            directories.add(Path.of(home));
        }

        if (project != null && project.getBasePath() != null && TrustedProjects.isProjectTrusted(project)) {
            Path current = Path.of(project.getBasePath());
            for (int level = 0; level < 4 && current != null; level++) {
                directories.add(current.resolve("release").resolve("bin"));
                current = current.getParent();
            }
        }

        String path = System.getenv("PATH");
        if (path != null) {
            for (String entry : path.split(Pattern.quote(File.pathSeparator))) {
                Path directory = entry.isBlank() ? null : toPath(entry);
                if (directory != null && directory.isAbsolute()) {
                    directories.add(directory);
                }
            }
        }

        return directories;
    }
}
