package matek0611.providers;

import com.intellij.ide.FileIconProvider;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.vfs.VirtualFile;
import matek0611.assets.TopazIcons;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import javax.swing.*;

public class TopazFileIconProvider implements FileIconProvider {
    @Override
    public @Nullable Icon getIcon(@NotNull VirtualFile virtualFile, int i, @Nullable Project project) {
        String extension = virtualFile.getExtension();

        if ("tpz".equalsIgnoreCase(extension) || "tpk".equalsIgnoreCase(extension)) {
            return TopazIcons.MAIN;
        }

        return null;
    }
}
