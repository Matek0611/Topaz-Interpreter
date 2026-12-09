package matek0611.builders;

import com.intellij.lang.ASTNode;
import com.intellij.lang.folding.FoldingBuilderEx;
import com.intellij.lang.folding.FoldingDescriptor;
import com.intellij.openapi.editor.Document;
import com.intellij.openapi.project.DumbAware;
import com.intellij.openapi.util.TextRange;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.psi.PsiElement;
import matek0611.lsp.TopazLsp;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.util.ArrayList;
import java.util.List;
import java.util.Stack;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TopazFoldingBuilder extends FoldingBuilderEx implements DumbAware {
    public static final Pattern BLOCK_PATTERN = Pattern.compile(
            "(?i)(?<open>\\b(begin|try|case|asm|function|method|operator|generator|constructor|destructor|feature|component)\\b|\\{)|(?<close>\\bEND\\b|})"
    );

    @Override
    public FoldingDescriptor @NotNull [] buildFoldRegions(@NotNull PsiElement psiElement, @NotNull Document document, boolean b) {
        VirtualFile file = psiElement.getContainingFile().getVirtualFile();
        if (file == null || (!file.getName().endsWith(".tpz") && !file.getName().endsWith(".tpk"))
                || TopazLsp.isActive(psiElement.getProject())) {
            return FoldingDescriptor.EMPTY_ARRAY;
        }

        List<FoldingDescriptor> descriptors = new ArrayList<>();
        String text = document.getText();
        Matcher matcher = BLOCK_PATTERN.matcher(text);
        Stack<Integer> stack = new Stack<>();

        while (matcher.find()) {
            if (matcher.group("open") != null)
                stack.push(matcher.start());
            else if (matcher.group("close") != null && !stack.isEmpty()) {
                int startOffset = stack.pop();
                int endOffset = matcher.end();

                if (document.getLineNumber(endOffset) > document.getLineNumber(startOffset)) {
                    descriptors.add(new FoldingDescriptor(
                            psiElement.getNode(),
                            new TextRange(startOffset, endOffset)
                    ));
                }
            }
        }

        return descriptors.toArray(new FoldingDescriptor[0]);
    }

    @Override
    public @Nullable String getPlaceholderText(@NotNull ASTNode astNode) {
        return "(...)";
    }

    @Override
    public boolean isCollapsedByDefault(@NotNull ASTNode astNode) {
        return false;
    }
}
