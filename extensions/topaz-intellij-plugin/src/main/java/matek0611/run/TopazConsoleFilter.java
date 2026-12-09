package matek0611.run;

import com.intellij.execution.filters.Filter;
import com.intellij.execution.filters.OpenFileHyperlinkInfo;
import com.intellij.openapi.project.DumbAware;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.vfs.LocalFileSystem;
import com.intellij.openapi.vfs.VirtualFile;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.io.File;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TopazConsoleFilter implements Filter, DumbAware {
    public static final Pattern LOCATION = Pattern.compile("-->\\s+(.+?):(\\d+):(\\d+)\\s*$");

    private final Project project;
    private final String workingDirectory;

    public TopazConsoleFilter(@NotNull Project project, @NotNull String workingDirectory) {
        this.project = project;
        this.workingDirectory = workingDirectory;
    }

    @Override
    public @Nullable Result applyFilter(@NotNull String line, int entireLength) {
        Matcher matcher = LOCATION.matcher(line);
        if (!matcher.find()) {
            return null;
        }

        File file = new File(matcher.group(1));
        if (!file.isAbsolute()) {
            file = new File(workingDirectory, matcher.group(1));
        }

        VirtualFile target = LocalFileSystem.getInstance().findFileByIoFile(file);
        if (target == null) {
            return null;
        }

        int start = entireLength - line.length();
        return new Result(start + matcher.start(1), start + matcher.end(3),
                new OpenFileHyperlinkInfo(project, target,
                        Math.max(0, Integer.parseInt(matcher.group(2)) - 1),
                        Math.max(0, Integer.parseInt(matcher.group(3)) - 1)));
    }
}
