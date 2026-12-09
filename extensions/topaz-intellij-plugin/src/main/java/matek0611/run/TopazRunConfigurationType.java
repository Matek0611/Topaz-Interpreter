package matek0611.run;

import com.intellij.execution.configurations.RunConfiguration;
import com.intellij.execution.configurations.SimpleConfigurationType;
import com.intellij.openapi.components.BaseState;
import com.intellij.openapi.project.DumbAware;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.util.NotNullLazyValue;
import matek0611.assets.TopazIcons;
import org.jetbrains.annotations.NotNull;

public final class TopazRunConfigurationType extends SimpleConfigurationType implements DumbAware {
    public static final String ID = "TopazRunConfiguration";

    public TopazRunConfigurationType() {
        super(ID, "Topaz", "Run a Topaz script", NotNullLazyValue.createValue(() -> TopazIcons.MAIN));
    }

    @Override
    public @NotNull RunConfiguration createTemplateConfiguration(@NotNull Project project) {
        return new TopazRunConfiguration(project, this, "Topaz");
    }

    @Override
    public Class<? extends BaseState> getOptionsClass() {
        return TopazRunConfigurationOptions.class;
    }
}
