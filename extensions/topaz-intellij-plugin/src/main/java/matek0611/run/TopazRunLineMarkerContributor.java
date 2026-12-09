package matek0611.run;

import com.intellij.execution.lineMarker.ExecutorAction;
import com.intellij.execution.lineMarker.RunLineMarkerContributor;
import com.intellij.icons.AllIcons;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.psi.PsiElement;
import com.intellij.psi.PsiFile;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.util.regex.Pattern;

public class TopazRunLineMarkerContributor extends RunLineMarkerContributor {
    private static final Pattern DECLARATION_ONLY =
            Pattern.compile("(?i)\\A(?>\\s+|//[^\\n]*+|\\{[^}]*+})*+(?:module|package)\\b");

    @Override
    public @Nullable Info getInfo(@NotNull PsiElement element) {
        if (element.getFirstChild() != null || element.getTextRange().getStartOffset() != 0) {
            return null;
        }

        PsiFile psiFile = element.getContainingFile();
        VirtualFile file = psiFile == null ? null : psiFile.getVirtualFile();
        if (file == null || !"tpz".equalsIgnoreCase(file.getExtension())
                || DECLARATION_ONLY.matcher(psiFile.getViewProvider().getContents()).find()) {
            return null;
        }

        return new Info(AllIcons.RunConfigurations.TestState.Run, ExecutorAction.getActions(0), psi -> "Run Topaz script");
    }
}
