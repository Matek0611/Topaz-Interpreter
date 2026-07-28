package matek0611.structure;

import com.intellij.icons.AllIcons;
import com.intellij.ide.structureView.StructureViewTreeElement;
import com.intellij.ide.util.treeView.smartTree.TreeElement;
import com.intellij.openapi.fileEditor.OpenFileDescriptor;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.psi.PsiElement;
import com.intellij.psi.PsiFile;
import com.intellij.navigation.ItemPresentation;
import matek0611.assets.TopazIcons;
import org.jetbrains.annotations.NotNull;

import javax.swing.*;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TopazStructureViewElement implements StructureViewTreeElement {
    private static final Pattern DECLARATION_PATTERN = Pattern.compile(
            "(?i)\\b(?<kind>function|method|constructor|destructor|operator|generator|feature|component|module)\\b\\s+(?<name>[a-zA-Z_]\\w*)"
    );

    private final PsiElement myElement;
    private final String myName;
    private final String myKind;
    private final int myOffset;

    public TopazStructureViewElement(@NotNull PsiElement element) {
        this(element, element instanceof PsiFile ? ((PsiFile) element).getName() : "", "", 0);
    }

    public TopazStructureViewElement(@NotNull PsiElement element, String name, String kind, int offset) {
        this.myElement = element;
        this.myName = name;
        this.myKind = kind;
        this.myOffset = offset;
    }

    @NotNull
    @Override
    public Object getValue() {
        return myElement;
    }

    @Override
    public void navigate(boolean requestFocus) {
        VirtualFile file = myElement.getContainingFile().getVirtualFile();
        if (file != null)
            new OpenFileDescriptor(myElement.getProject(), file, myOffset).navigate(requestFocus);
    }

    @Override
    public boolean canNavigate() {
        return true;
    }

    @Override
    public boolean canNavigateToSource() {
        return true;
    }

    @Override
    public @NotNull ItemPresentation getPresentation() {
        return new ItemPresentation() {
            @Override
            public String getPresentableText() {
                return myName;
            }

            @Override
            public String getLocationString() {
                return myKind.isEmpty() ? null : "(" + myKind.toLowerCase() + ")";
            }

            @Override
            public Icon getIcon(boolean unused) {
                if (myElement instanceof PsiFile) {
                    return TopazIcons.MAIN;
                }

                return switch (myKind.toLowerCase()) {
                    case "function", "generator", "operator" -> AllIcons.Nodes.Function;
                    case "method", "constructor", "destructor" -> AllIcons.Nodes.Method;
                    case "feature" -> AllIcons.Nodes.Interface;
                    case "component" -> AllIcons.Nodes.Class;
                    case "module" -> AllIcons.Nodes.ModuleGroup;
                    default -> AllIcons.Nodes.EmptyNode;
                };
            }
        };
    }

    @Override
    public TreeElement @NotNull [] getChildren() {
        if (!(myElement instanceof PsiFile)) {
            return EMPTY_ARRAY;
        }

        PsiFile file = (PsiFile) myElement;
        List<TreeElement> children = new ArrayList<>();
        Matcher matcher = DECLARATION_PATTERN.matcher(file.getText());

        while (matcher.find()) {
            String kind = matcher.group("kind");
            String name = matcher.group("name");
            int offset = matcher.start();

            children.add(new TopazStructureViewElement(file, name, kind, offset));
        }

        return children.toArray(new TreeElement[0]);
    }
}
