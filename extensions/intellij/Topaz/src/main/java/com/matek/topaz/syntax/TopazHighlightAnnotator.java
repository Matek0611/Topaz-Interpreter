package com.matek.topaz.syntax;

import com.intellij.lang.annotation.AnnotationHolder;
import com.intellij.lang.annotation.ExternalAnnotator;
import com.intellij.lang.annotation.HighlightSeverity;
import com.intellij.openapi.editor.DefaultLanguageHighlighterColors;
import com.intellij.openapi.editor.colors.TextAttributesKey;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.util.TextRange;
import com.intellij.psi.PsiFile;
import com.matek.topaz.protocol.TIPCommand;
import com.matek.topaz.protocol.TIPPacket;
import com.matek.topaz.structure.TopazASTToken;
import com.matek.topaz.structure.TopazASTTokenType;
import com.matek.topaz.toolchain.TopazToolchainManager;
import com.matek.topaz.toolchain.TopazToolchainService;

import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.List;

import org.jetbrains.annotations.NotNull;
import org.jspecify.annotations.Nullable;

public class TopazHighlightAnnotator extends ExternalAnnotator<TopazAnnotatorInfoType, List<TopazASTToken>> {
    public TopazToolchainManager getManager(@NotNull Project project) {
        return project.getService(TopazToolchainService.class).getToolchainManager();
    }

    @Override
    public @Nullable TopazAnnotatorInfoType collectInformation(@NotNull PsiFile psiFile) {
        var manager = getManager(psiFile.getProject());
        var info = new TopazAnnotatorInfoType(
                psiFile.getVirtualFile().getCanonicalPath(),
                psiFile.getText(),
                psiFile.getProject()
        );

        String body = info.getPath() + '\10' + info.getContent();
        try {
            manager.send(new TIPPacket(TIPCommand.CMD_EDIT_DOCUMENT, (byte) 0, body.getBytes(StandardCharsets.UTF_8)));
            manager.send(new TIPPacket(TIPCommand.CMD_HIGHLIGHTING, (byte) 0, info.getPath().getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            return null;
        }

        return info;
    }

    @Override
    public @Nullable List<TopazASTToken> doAnnotate(TopazAnnotatorInfoType collectedInfo) {
        if (collectedInfo == null || collectedInfo.getPath().isEmpty())
            return Collections.emptyList();

        try {
            var manager = getManager(collectedInfo.getProject());
            return manager.getInspectorService().modulesTokens.getOrDefault(collectedInfo.getPath(), Collections.emptyList());
        } catch (Exception e){
            return Collections.emptyList();
        }
    }

    @Override
    public void apply(@NotNull PsiFile psiFile, List<TopazASTToken> annotationResult, @NotNull AnnotationHolder holder) {
        if (annotationResult == null || annotationResult.isEmpty())
            return;

        var document = psiFile.getViewProvider().getDocument();
        int totalLength = document.getTextLength();

        for (TopazASTToken token : annotationResult) {
            try {
                int lineIndex = (int) token.line - 1;
                int columnIndex = (int) token.column - 1;

                if (lineIndex < 0 || lineIndex >= document.getLineCount())
                    continue;

                int startOffset = document.getLineStartOffset(lineIndex) + columnIndex;
                int endOffset = startOffset + (int) token.size;

                if (startOffset < 0 || endOffset > totalLength || startOffset > endOffset)
                    continue;

                TextRange range = new TextRange(startOffset, endOffset);
                TextAttributesKey attributes = getAttributesForType(token.type);

                holder.newAnnotation(HighlightSeverity.INFORMATION, "")
                        .range(range)
                        .textAttributes(attributes)
                        .create();
            } catch (Exception ignored) {}
        }
    }

    private TextAttributesKey getAttributesForType(TopazASTTokenType t) {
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
