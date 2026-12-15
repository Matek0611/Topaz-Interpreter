package matek0611.run;

import com.intellij.execution.ExecutionException;
import com.intellij.execution.Executor;
import com.intellij.execution.configurations.*;
import com.intellij.execution.process.KillableColoredProcessHandler;
import com.intellij.execution.process.ProcessHandler;
import com.intellij.execution.process.ProcessTerminatedListener;
import com.intellij.execution.runners.ExecutionEnvironment;
import com.intellij.openapi.options.SettingsEditor;
import com.intellij.openapi.project.Project;
import com.intellij.util.execution.ParametersListUtil;
import matek0611.settings.TopazSettings;
import matek0611.toolchain.TopazToolchain;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

public class TopazRunConfiguration extends LocatableConfigurationBase<TopazRunConfigurationOptions> {
    protected TopazRunConfiguration(@NotNull Project project, @NotNull ConfigurationFactory factory, String name) {
        super(project, factory, name);
    }

    @Override
    public @NotNull TopazRunConfigurationOptions getOptions() {
        return (TopazRunConfigurationOptions) super.getOptions();
    }

    @Override
    public @NotNull SettingsEditor<? extends RunConfiguration> getConfigurationEditor() {
        return new TopazRunSettingsEditor(getProject());
    }

    public boolean isInteractive() {
        return ParametersListUtil.parse(getOptions().getInterpreterOptions()).stream()
                .anyMatch(option -> option.equals("-i") || option.equals("--interactive"));
    }

    @Override
    public void checkConfiguration() throws RuntimeConfigurationException {
        if (TopazToolchain.findInterpreter(getProject()) == null) {
            throw new RuntimeConfigurationError("Topaz interpreter not found. Set it in Settings | Languages & Frameworks | Topaz.");
        }

        String script = getOptions().getScriptPath();
        if (script.isBlank() && !isInteractive()) {
            throw new RuntimeConfigurationError("Script file is not specified.");
        }

        if (!script.isBlank() && !Files.isRegularFile(Path.of(script))) {
            throw new RuntimeConfigurationError("Script file does not exist: " + script);
        }
    }

    public @NotNull String resolveWorkingDirectory() {
        String directory = getOptions().getWorkingDirectory();
        if (!directory.isBlank()) {
            return directory;
        }

        String script = getOptions().getScriptPath();
        if (!script.isBlank() && Path.of(script).getParent() != null) {
            return Path.of(script).getParent().toString();
        }

        return getProject().getBasePath() == null ? "." : getProject().getBasePath();
    }

    private GeneralCommandLine createCommandLine() throws ExecutionException {
        Path interpreter = TopazToolchain.findInterpreter(getProject());
        if (interpreter == null) {
            throw new ExecutionException("Topaz interpreter not found.");
        }

        TopazRunConfigurationOptions options = getOptions();
        GeneralCommandLine commandLine = new GeneralCommandLine(interpreter.toString())
                .withCharset(StandardCharsets.UTF_8)
                .withWorkDirectory(resolveWorkingDirectory())
                .withEnvironment(options.getEnvironment())
                .withParentEnvironmentType(options.isPassParentEnvironment()
                        ? GeneralCommandLine.ParentEnvironmentType.CONSOLE
                        : GeneralCommandLine.ParentEnvironmentType.NONE);

        Path packages = TopazToolchain.findPackages(interpreter);
        if (packages != null) {
            commandLine.addParameter("--packages=" + packages);
        }

        String packageSet = TopazToolchain.packageSetArgument(getProject());
        if (packageSet != null) {
            commandLine.addParameter(packageSet);
        }

        commandLine.addParameter("--language=" + TopazSettings.getInstance().getState().messageLanguage);

        if (!options.getOptimizationLevel().isBlank()) {
            commandLine.addParameter("--optimization-level=" + options.getOptimizationLevel());
        }

        commandLine.addParameters(ParametersListUtil.parse(options.getInterpreterOptions()));

        if (!options.getScriptPath().isBlank()) {
            commandLine.addParameter(options.getScriptPath());
        }

        commandLine.addParameters(ParametersListUtil.parse(options.getProgramArguments()));
        return commandLine;
    }

    @Override
    public @Nullable RunProfileState getState(@NotNull Executor executor, @NotNull ExecutionEnvironment environment) {
        CommandLineState state = new CommandLineState(environment) {
            @Override
            protected @NotNull ProcessHandler startProcess() throws ExecutionException {
                KillableColoredProcessHandler handler = new KillableColoredProcessHandler(createCommandLine());
                ProcessTerminatedListener.attach(handler);
                return handler;
            }
        };
        state.addConsoleFilters(new TopazConsoleFilter(getProject(), resolveWorkingDirectory()));
        return state;
    }

    @Override
    public @Nullable String suggestedName() {
        String script = getOptions().getScriptPath();
        return script.isBlank() ? "Topaz" : Path.of(script).getFileName().toString();
    }
}
