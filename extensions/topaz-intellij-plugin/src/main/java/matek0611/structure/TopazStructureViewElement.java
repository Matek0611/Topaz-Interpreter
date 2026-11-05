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
import matek0611.builders.TopazFoldingBuilder;
import org.jetbrains.annotations.NotNull;

import javax.swing.*;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class TopazStructureViewElement implements StructureViewTreeElement {
    public static final Pattern DECLARATION_PATTERN = Pattern.compile(
            "(?i)\\b(?<kind>function|method|constructor|destructor|operator|generator|feature|component|module)\\b\\s+(?<name>[a-zA-Z_]\\w*)"
    );
    public static final Pattern BLOCK_BOUNDS_PATTERN = TopazFoldingBuilder.BLOCK_PATTERN;
    public static final Pattern SANITIZE_PATTERN = Pattern.compile(
            "//.*$|\\|!.*$|\\{\\*.*?\\*}|\\{.*?}|\"([^\"\\\\]|\\\\.)*\"|'([^'\\\\]|\\\\.)*'",
            Pattern.DOTALL | Pattern.MULTILINE
    );

    private final PsiFile myFile;
    private final String myName;
    private final String myKind;
    private final int myStartOffset;
    private final int myEndOffset;
    private final boolean myIsRoot;
    private final List<TopazStructureViewElement> myChildren = new ArrayList<>();

    public TopazStructureViewElement(@NotNull PsiFile file) {
        this.myFile = file;
        this.myName = file.getName();
        this.myKind = "";
        this.myStartOffset = 0;
        this.myEndOffset = file.getTextLength();
        this.myIsRoot = true;

        buildTree();
    }

    public TopazStructureViewElement(@NotNull PsiFile file, String name, String kind, int startOffset, int endOffset) {
        this.myFile = file;
        this.myName = name;
        this.myKind = kind;
        this.myStartOffset = startOffset;
        this.myEndOffset = endOffset;
        this.myIsRoot = false;
    }

    private void buildTree() {
        String originalText = myFile.getText();
        String sanitizedText = sanitizeText(originalText);

        List<TopazStructureViewElement> allNodes = parseAllNodes(sanitizedText);

        for (TopazStructureViewElement node : allNodes) {
            TopazStructureViewElement parent = findSmallestEnclosingParent(allNodes, node);
            if (parent != null)
                parent.myChildren.add(node);
            else
                this.myChildren.add(node);
        }
    }

    private List<TopazStructureViewElement> parseAllNodes(String sanitizedText) {
        List<TopazStructureViewElement> nodes = new ArrayList<>();
        Matcher matcher = DECLARATION_PATTERN.matcher(sanitizedText);

        while (matcher.find()) {
            String kind = matcher.group("kind");
            String name = matcher.group("name");
            if (name == null || name.isEmpty())
                name = "<anonymous>";

            int startOffset = matcher.start();
            int endOffset = findBlockEndOffset(sanitizedText, matcher.end());

            nodes.add(new TopazStructureViewElement(myFile, name, kind, startOffset, endOffset));
        }

        return nodes;
    }

    private int findBlockEndOffset(String sanitizedText, int fromOffset) {
        Matcher matcher = BLOCK_BOUNDS_PATTERN.matcher(sanitizedText);
        matcher.region(fromOffset, sanitizedText.length());

        int depth = 1;
        while (matcher.find()) {
            if (matcher.group("open") != null) {
                depth++;
            } else if (matcher.group("close") != null) {
                depth--;
                if (depth == 0) {
                    return matcher.end();
                }
            }
        }
        return sanitizedText.length();
    }

    private TopazStructureViewElement findSmallestEnclosingParent(List<TopazStructureViewElement> nodes, TopazStructureViewElement target) {
        TopazStructureViewElement bestParent = null;

        for (TopazStructureViewElement candidate : nodes) {
            if (candidate == target) continue;

            if (target.myStartOffset >= candidate.myStartOffset && target.myEndOffset <= candidate.myEndOffset) {
                if (bestParent == null || (candidate.myEndOffset - candidate.myStartOffset < bestParent.myEndOffset - bestParent.myStartOffset)) {
                    bestParent = candidate;
                }
            }
        }
        return bestParent;
    }

    private String sanitizeText(String text) {
        char[] chars = text.toCharArray();
        Matcher matcher = SANITIZE_PATTERN.matcher(text);
        StringBuilder sb = new StringBuilder(text);

        while (matcher.find()) {
            for (int i = matcher.start(); i < matcher.end(); i++) {
                if (chars[i] != '\n' && chars[i] != '\r') {
                    sb.setCharAt(i, ' ');
                }
            }
        }
        return sb.toString();
    }

    @NotNull
    @Override
    public Object getValue() {
        return myIsRoot ? myFile : this;
    }

    @Override
    public TreeElement @NotNull [] getChildren() {
        return myChildren.toArray(new TreeElement[0]);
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
    public void navigate(boolean requestFocus) {
        VirtualFile file = myFile.getVirtualFile();
        if (file != null) {
            new OpenFileDescriptor(myFile.getProject(), file, myStartOffset).navigate(requestFocus);
        }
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
                if (myIsRoot)
                    return TopazIcons.MAIN;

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
}
