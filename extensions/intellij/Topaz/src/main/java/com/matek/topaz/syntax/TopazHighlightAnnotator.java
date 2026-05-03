package com.matek.topaz.syntax;

import com.intellij.lang.annotation.AnnotationHolder;
import com.intellij.lang.annotation.Annotator;
import com.intellij.lang.annotation.HighlightSeverity;
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors;
import com.intellij.openapi.editor.Document;
import com.intellij.openapi.editor.colors.TextAttributesKey;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.util.TextRange;
import com.intellij.psi.PsiDocumentManager;
import com.intellij.psi.PsiElement;
import com.intellij.psi.PsiFile;
import com.matek.topaz.structure.TopazASTToken;
import com.matek.topaz.structure.TopazASTTokenType;
import com.matek.topaz.toolchain.TopazToolchainService;
import java.util.List;
import com.matek.topaz.utils.OffsetUtil;
import org.jspecify.annotations.NonNull;

public class TopazHighlightAnnotator implements Annotator {
    public void annotate(PsiElement element, @NonNull AnnotationHolder holder) {
        PsiFile file = element.getContainingFile();
        Project project = file.getProject();
        Document doc = PsiDocumentManager.getInstance(project).getDocument(file);

        if (doc == null)
            return;

        List<TopazASTToken> tokens = project.getService(TopazToolchainService.class)
                .getToolchainManager().getInspectorService().modulesTokens.get(file.getVirtualFile().getPath());

        if (tokens == null)
            return;

        for (TopazASTToken t : tokens) {
            int start = OffsetUtil.toOffset(doc, t.line, t.column);
            int end = start + (int)t.size;

            if (end > doc.getTextLength()) continue;

            holder.newSilentAnnotation(HighlightSeverity.INFORMATION)
                    .range(new TextRange(start, end))
                    .textAttributes(map(t.type))
                    .create();
        }
    }

    private TextAttributesKey map(TopazASTTokenType t) {
        return switch (t) {
            case KEYWORD -> DefaultLanguageHighlighterColors.KEYWORD;
            case STRING, CHAR -> DefaultLanguageHighlighterColors.STRING;
            case NUMBER -> DefaultLanguageHighlighterColors.NUMBER;
            case COMMENT -> DefaultLanguageHighlighterColors.LINE_COMMENT;
            case DOCS -> DefaultLanguageHighlighterColors.DOC_COMMENT;
            case TYPE -> DefaultLanguageHighlighterColors.CLASS_NAME;
            case CONST -> DefaultLanguageHighlighterColors.CONSTANT;
            case OPERATOR -> DefaultLanguageHighlighterColors.OPERATION_SIGN;
            default -> DefaultLanguageHighlighterColors.IDENTIFIER;
        };
    }
}
