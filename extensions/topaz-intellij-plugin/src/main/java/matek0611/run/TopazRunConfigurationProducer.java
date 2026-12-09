package matek0611.run;

import com.intellij.execution.actions.ConfigurationContext;
import com.intellij.execution.actions.LazyRunConfigurationProducer;
import com.intellij.execution.configurations.ConfigurationFactory;
import com.intellij.execution.configurations.ConfigurationTypeUtil;
import com.intellij.openapi.util.Ref;
import com.intellij.openapi.vfs.VirtualFile;
import com.intellij.psi.PsiElement;
import com.intellij.psi.PsiFile;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.nio.file.Path;

public class TopazRunConfigurationProducer extends LazyRunConfigurationProducer<TopazRunConfiguration> {
    @Override
    public @NotNull ConfigurationFactory getConfigurationFactory() {
        return ConfigurationTypeUtil.findConfigurationType(TopazRunConfigurationType.class);
    }

    @Override
    protected boolean setupConfigurationFromContext(@NotNull TopazRunConfiguration configuration,
                                                    @NotNull ConfigurationContext context,
                                                    @NotNull Ref<PsiElement> sourceElement) {
        VirtualFile file = scriptOf(context);
        if (file == null) {
            return false;
        }

        configuration.getOptions().setScriptPath(Path.of(file.getPath()).toString());
        configuration.setName(file.getName());
        return true;
    }

    @Override
    public boolean isConfigurationFromContext(@NotNull TopazRunConfiguration configuration,
                                              @NotNull ConfigurationContext context) {
        VirtualFile file = scriptOf(context);
        return file != null && !configuration.getOptions().getScriptPath().isBlank()
                && Path.of(file.getPath()).equals(Path.of(configuration.getOptions().getScriptPath()));
    }

    private static @Nullable VirtualFile scriptOf(@NotNull ConfigurationContext context) {
        PsiElement element = context.getPsiLocation();
        if (element == null) {
            return null;
        }

        PsiFile psiFile = element.getContainingFile();
        VirtualFile file = psiFile == null ? null : psiFile.getVirtualFile();
        return file != null && file.isInLocalFileSystem() && "tpz".equalsIgnoreCase(file.getExtension()) ? file : null;
    }
}
