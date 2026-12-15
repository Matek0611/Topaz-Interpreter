package matek0611.settings;

import com.intellij.openapi.application.ApplicationManager;
import com.intellij.openapi.components.PersistentStateComponent;
import com.intellij.openapi.components.Service;
import com.intellij.openapi.components.State;
import com.intellij.openapi.components.Storage;
import org.jetbrains.annotations.NotNull;

@Service(Service.Level.APP)
@State(name = "TopazSettings", storages = @Storage("topaz.xml"))
public final class TopazSettings implements PersistentStateComponent<TopazSettings.Data> {
    public static class Data {
        public String interpreterPath = "";
        public String serverPath = "";
        public String packagesPath = "";
        public String packageSet = "";
        public String tpmPath = "";
        public String messageLanguage = "en";
        public int indentWidth = 2;
        public boolean useLanguageServer = true;
    }

    private Data data = new Data();

    public static TopazSettings getInstance() {
        return ApplicationManager.getApplication().getService(TopazSettings.class);
    }

    @Override
    public @NotNull Data getState() {
        return data;
    }

    @Override
    public void loadState(@NotNull Data state) {
        data = state;
    }
}
