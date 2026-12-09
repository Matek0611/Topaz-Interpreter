package matek0611.run;

import com.intellij.execution.configuration.EnvironmentVariablesComponent;
import com.intellij.openapi.fileChooser.FileChooserDescriptorFactory;
import com.intellij.openapi.options.SettingsEditor;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.ui.ComboBox;
import com.intellij.openapi.ui.TextFieldWithBrowseButton;
import com.intellij.ui.RawCommandLineEditor;
import com.intellij.util.ui.FormBuilder;
import org.jetbrains.annotations.NotNull;

import javax.swing.*;

public class TopazRunSettingsEditor extends SettingsEditor<TopazRunConfiguration> {
    private static final String DEFAULT_LEVEL = "default";

    private final TextFieldWithBrowseButton script = new TextFieldWithBrowseButton();
    private final RawCommandLineEditor arguments = new RawCommandLineEditor();
    private final RawCommandLineEditor interpreterOptions = new RawCommandLineEditor();
    private final TextFieldWithBrowseButton directory = new TextFieldWithBrowseButton();
    private final ComboBox<String> optimization = new ComboBox<>(new String[]{DEFAULT_LEVEL, "0", "1", "2", "3", "4"});
    private final EnvironmentVariablesComponent environment = new EnvironmentVariablesComponent();
    private final JPanel panel;

    public TopazRunSettingsEditor(@NotNull Project project) {
        script.addBrowseFolderListener(project, FileChooserDescriptorFactory.createSingleFileDescriptor("tpz"));
        directory.addBrowseFolderListener(project, FileChooserDescriptorFactory.createSingleFolderDescriptor());
        panel = FormBuilder.createFormBuilder()
                .addLabeledComponent("Script:", script)
                .addLabeledComponent("Program arguments:", arguments)
                .addLabeledComponent("Working directory:", directory)
                .addLabeledComponent("Optimization level:", optimization)
                .addLabeledComponent("Interpreter options:", interpreterOptions)
                .addComponent(environment)
                .getPanel();
    }

    @Override
    protected void resetEditorFrom(@NotNull TopazRunConfiguration configuration) {
        TopazRunConfigurationOptions options = configuration.getOptions();
        script.setText(options.getScriptPath());
        arguments.setText(options.getProgramArguments());
        interpreterOptions.setText(options.getInterpreterOptions());
        directory.setText(options.getWorkingDirectory());
        optimization.setSelectedItem(options.getOptimizationLevel().isBlank() ? DEFAULT_LEVEL : options.getOptimizationLevel());
        environment.setEnvs(options.getEnvironment());
        environment.setPassParentEnvs(options.isPassParentEnvironment());
    }

    @Override
    protected void applyEditorTo(@NotNull TopazRunConfiguration configuration) {
        TopazRunConfigurationOptions options = configuration.getOptions();
        options.setScriptPath(script.getText().trim());
        options.setProgramArguments(arguments.getText());
        options.setInterpreterOptions(interpreterOptions.getText());
        options.setWorkingDirectory(directory.getText().trim());
        Object level = optimization.getSelectedItem();
        options.setOptimizationLevel(DEFAULT_LEVEL.equals(level) ? "" : String.valueOf(level));
        options.setEnvironment(environment.getEnvs());
        options.setPassParentEnvironment(environment.isPassParentEnvs());
    }

    @Override
    protected @NotNull JComponent createEditor() {
        return panel;
    }
}
