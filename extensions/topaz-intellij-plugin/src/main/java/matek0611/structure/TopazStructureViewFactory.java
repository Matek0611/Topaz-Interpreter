package matek0611.structure;

import com.intellij.ide.structureView.StructureViewBuilder;
import com.intellij.ide.structureView.TreeBasedStructureViewBuilder;
import com.intellij.lang.Language;
import com.intellij.lang.LanguageStructureViewBuilder;
import com.intellij.lang.PsiStructureViewFactory;
import com.intellij.openapi.editor.Editor;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.psi.PsiFile;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

public class TopazStructureViewFactory implements PsiStructureViewFactory {
    @Override
    public @Nullable StructureViewBuilder getStructureViewBuilder(@NotNull PsiFile psiFile) {
        VirtualFile file = psiFile.getVirtualFile();
        if (file == null || !file.getName().endsWith(".tpz")) {
            return null;
        }

        for (PsiStructureViewFactory factory : LanguageStructureViewBuilder.getInstance().allForLanguage(Language.ANY)) {
            StructureViewBuilder builder = factory == this ? null : factory.getStructureViewBuilder(psiFile);
            if (builder != null) {
                return builder;
            }
        }

        return new TreeBasedStructureViewBuilder() {
            @Override
            public @NotNull com.intellij.ide.structureView.StructureViewModel createStructureViewModel(@Nullable Editor editor) {
                return new TopazStructureViewModel(psiFile, editor);
            }
        };
    }
}
