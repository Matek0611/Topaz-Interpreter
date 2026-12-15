package matek0611.packages;

import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import com.intellij.execution.ExecutionException;
import com.intellij.execution.configurations.GeneralCommandLine;
import com.intellij.execution.process.CapturingProcessHandler;
import com.intellij.execution.process.ProcessOutput;
import com.intellij.openapi.project.Project;
import matek0611.toolchain.TopazToolchain;
import org.jetbrains.annotations.NotNull;

import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public final class TopazPackageManager {
    public record Info(String name, String version, String description, List<String> requires, String path) {
    }

    private TopazPackageManager() {
    }

    public static @NotNull ProcessOutput run(@NotNull Project project, @NotNull String... arguments) throws ExecutionException {
        Path interpreter = TopazToolchain.findInterpreter(project);
        if (interpreter == null) {
            throw new ExecutionException("Topaz interpreter not found. Set it in Settings | Languages & Frameworks | Topaz.");
        }

        Path script = TopazToolchain.findTpm(project, interpreter);
        if (script == null) {
            throw new ExecutionException("The package manager tpm.tpz was not found. Set its path in the Topaz settings.");
        }

        Path packages = TopazToolchain.findPackages(interpreter);
        if (packages == null) {
            throw new ExecutionException("The Topaz packages folder was not found. Set it in the Topaz settings.");
        }

        GeneralCommandLine commandLine = new GeneralCommandLine(interpreter.toString())
                .withCharset(StandardCharsets.UTF_8);
        commandLine.addParameter("--packages=" + packages);
        commandLine.addParameter(script.toString());
        commandLine.addParameters(arguments);
        return new CapturingProcessHandler(commandLine).runProcess(120_000);
    }

    public static @NotNull List<Info> installed(@NotNull Project project) throws ExecutionException {
        ProcessOutput output = run(project, "--json", "list");
        String text = output.getStdout();
        int start = text.indexOf('[');
        if (output.getExitCode() != 0 || start < 0) {
            throw new ExecutionException(describe(output));
        }

        List<Info> result = new ArrayList<>();
        JsonArray items = JsonParser.parseString(text.substring(start)).getAsJsonArray();
        for (JsonElement element : items) {
            JsonObject item = element.getAsJsonObject();
            List<String> requires = new ArrayList<>();
            for (JsonElement need : item.getAsJsonArray("requires")) {
                requires.add(need.getAsString());
            }
            result.add(new Info(item.get("name").getAsString(), item.get("version").getAsString(),
                    item.get("description").getAsString(), requires, item.get("path").getAsString()));
        }
        return result;
    }

    public static @NotNull String describe(@NotNull ProcessOutput output) {
        String text = (output.getStdout() + output.getStderr()).trim();
        return text.isEmpty() ? "Exit code " + output.getExitCode() : text;
    }
}
