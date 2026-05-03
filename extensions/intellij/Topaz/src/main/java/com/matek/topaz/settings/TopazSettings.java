package com.matek.topaz.settings;

import com.intellij.openapi.components.*;
import com.intellij.util.xmlb.XmlSerializerUtil;
import com.matek.topaz.protocol.TIPPacket;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

@Service(Service.Level.APP)
@State(name = "TopazSettings", storages = {@Storage("topaz-settings.xml")})
public final class TopazSettings implements PersistentStateComponent<TopazSettings> {
    private String inspectorPath;
    private int version;

    TopazSettings() {
        inspectorPath = TopazInspectorPathResolver.defaultInspectorPath();
        version = TIPPacket.VERSION;
    }

    public String getInspectorPath() {
        return inspectorPath;
    }

    public void setInspectorPath(String inspectorPath) {
        this.inspectorPath = inspectorPath;
    }

    public int getVersion() {
        return version;
    }

    public void setVersion(int version) {
        this.version = version;
        TIPPacket.VERSION = version;
    }

    @Nullable
    @Override
    public TopazSettings getState() {
        return this;
    }

    @Override
    public void loadState(@NotNull TopazSettings state) {
        XmlSerializerUtil.copyBean(state, this);
    }
}
