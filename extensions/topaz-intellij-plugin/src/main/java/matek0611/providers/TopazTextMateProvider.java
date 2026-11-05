package matek0611.providers;

import com.intellij.ide.plugins.IdeaPluginDescriptor;
import com.intellij.ide.plugins.PluginManager;
import com.intellij.ide.plugins.PluginManagerCore;
import com.intellij.openapi.extensions.PluginId;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.plugins.textmate.api.TextMateBundleProvider;

import java.nio.file.Path;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

public class TopazTextMateProvider implements TextMateBundleProvider {
    @Override
    public @NotNull List<PluginBundle> getBundles() {
        PluginId pluginId = Objects.requireNonNull(PluginManager.getPluginByClass(getClass())).getPluginId();

        IdeaPluginDescriptor plugin = PluginManagerCore.getPlugin(pluginId);

        if (plugin != null) {
            Path absoluteBundlePath = plugin.getPluginPath().resolve("textmate/topaz.tmbundle");
            return List.of(new PluginBundle("topaz", absoluteBundlePath));
        }

        return Collections.emptyList();
    }
}
