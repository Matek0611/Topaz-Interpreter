package matek0611.run;

import com.intellij.execution.configurations.LocatableRunConfigurationOptions;
import com.intellij.openapi.components.StoredProperty;

import java.util.Map;

public class TopazRunConfigurationOptions extends LocatableRunConfigurationOptions {
    private final StoredProperty<String> scriptPath = string("").provideDelegate(this, "scriptPath");
    private final StoredProperty<String> programArguments = string("").provideDelegate(this, "programArguments");
    private final StoredProperty<String> interpreterOptions = string("").provideDelegate(this, "interpreterOptions");
    private final StoredProperty<String> workingDirectory = string("").provideDelegate(this, "workingDirectory");
    private final StoredProperty<String> optimizationLevel = string("").provideDelegate(this, "optimizationLevel");
    private final StoredProperty<Map<String, String>> environment =
            this.<String, String>map().provideDelegate(this, "environment");
    private final StoredProperty<Boolean> passParentEnvironment =
            property(true).provideDelegate(this, "passParentEnvironment");

    public String getScriptPath() {
        return text(scriptPath.getValue(this));
    }

    public void setScriptPath(String value) {
        scriptPath.setValue(this, value);
    }

    public String getProgramArguments() {
        return text(programArguments.getValue(this));
    }

    public void setProgramArguments(String value) {
        programArguments.setValue(this, value);
    }

    public String getInterpreterOptions() {
        return text(interpreterOptions.getValue(this));
    }

    public void setInterpreterOptions(String value) {
        interpreterOptions.setValue(this, value);
    }

    public String getWorkingDirectory() {
        return text(workingDirectory.getValue(this));
    }

    public void setWorkingDirectory(String value) {
        workingDirectory.setValue(this, value);
    }

    public String getOptimizationLevel() {
        return text(optimizationLevel.getValue(this));
    }

    public void setOptimizationLevel(String value) {
        optimizationLevel.setValue(this, value);
    }

    public Map<String, String> getEnvironment() {
        return environment.getValue(this);
    }

    public void setEnvironment(Map<String, String> value) {
        Map<String, String> target = environment.getValue(this);
        target.clear();
        target.putAll(value);
        incrementModificationCount();
    }

    public boolean isPassParentEnvironment() {
        return passParentEnvironment.getValue(this);
    }

    public void setPassParentEnvironment(boolean value) {
        passParentEnvironment.setValue(this, value);
    }

    private static String text(String value) {
        return value == null ? "" : value;
    }
}
