package matek0611.templates;

import com.intellij.codeInsight.template.TemplateActionContext;
import com.intellij.codeInsight.template.TemplateContextType;
import org.jetbrains.annotations.NotNull;

import java.util.Locale;

public class TopazTemplateContext extends TemplateContextType {
    protected TopazTemplateContext() {
        super("Topaz");
    }

    @Override
    public boolean isInContext(@NotNull TemplateActionContext context) {
        return context.getFile().getName().toLowerCase(Locale.ROOT).endsWith(".tpz");
    }
}
