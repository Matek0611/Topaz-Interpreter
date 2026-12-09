package matek0611.actions;

import com.intellij.execution.ProgramRunnerUtil;
import com.intellij.execution.RunManager;
import com.intellij.execution.RunnerAndConfigurationSettings;
import com.intellij.execution.configurations.ConfigurationTypeUtil;
import com.intellij.execution.executors.DefaultRunExecutor;
import com.intellij.openapi.actionSystem.ActionUpdateThread;
import com.intellij.openapi.actionSystem.AnActionEvent;
import com.intellij.openapi.project.DumbAwareAction;
import com.intellij.openapi.project.Project;
import matek0611.run.TopazRunConfiguration;
import matek0611.run.TopazRunConfigurationType;
import org.jetbrains.annotations.NotNull;

public class TopazReplAction extends DumbAwareAction {
    @Override
    public void actionPerformed(@NotNull AnActionEvent event) {
        Project project = event.getProject();
        if (project == null) {
            return;
        }

        RunManager manager = RunManager.getInstance(project);
        TopazRunConfigurationType type = ConfigurationTypeUtil.findConfigurationType(TopazRunConfigurationType.class);
        RunnerAndConfigurationSettings settings = manager.createConfiguration("Topaz REPL", type);
        ((TopazRunConfiguration) settings.getConfiguration()).getOptions().setInterpreterOptions("--interactive");
        manager.setTemporaryConfiguration(settings);
        ProgramRunnerUtil.executeConfiguration(settings, DefaultRunExecutor.getRunExecutorInstance());
    }

    @Override
    public void update(@NotNull AnActionEvent event) {
        event.getPresentation().setEnabledAndVisible(event.getProject() != null);
    }

    @Override
    public @NotNull ActionUpdateThread getActionUpdateThread() {
        return ActionUpdateThread.BGT;
    }
}
