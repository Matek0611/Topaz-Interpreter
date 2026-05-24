package com.matek.topaz.filetypes;

import com.intellij.extapi.psi.PsiFileBase;
import com.intellij.openapi.fileTypes.FileType;
import com.intellij.psi.FileViewProvider;
import com.matek.topaz.TopazLanguage;
import org.jetbrains.annotations.NotNull;

public class TopazFile extends PsiFileBase {
    public TopazFile(@NotNull FileViewProvider viewProvider) {
        super(viewProvider, TopazLanguage.INSTANCE);
    }

    @Override
    public @NotNull FileType getFileType() {
        return getViewProvider().getFileType();
    }

    @Override
    public String toString() {
        return "Topaz File";
    }
}
