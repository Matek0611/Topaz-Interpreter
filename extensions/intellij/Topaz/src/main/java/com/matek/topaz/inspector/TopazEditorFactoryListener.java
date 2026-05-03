package com.matek.topaz.inspector;

import com.intellij.openapi.editor.event.EditorFactoryEvent;
import com.intellij.openapi.editor.event.EditorFactoryListener;
import com.matek.topaz.protocol.TIPCommand;
import com.matek.topaz.protocol.TIPPacket;
import com.matek.topaz.toolchain.TopazToolchainService;
import org.jetbrains.annotations.NotNull;

import java.nio.charset.StandardCharsets;
import java.util.Objects;

public class TopazEditorFactoryListener implements EditorFactoryListener {
    @Override
    public void editorCreated(@NotNull EditorFactoryEvent event) {
        var editor = event.getEditor();
        var project = editor.getProject();
        if (project == null) return;

        var file = editor.getVirtualFile();
        if (file == null) return;

        if (!"tpz".equals(file.getExtension()) &&
                !"tpk".equals(file.getExtension()))
            return;

        try {
            var service = project
                    .getService(TopazToolchainService.class)
                    .getToolchainManager();

            var packet = new TIPPacket(
                    TIPCommand.CMD_OPEN_DOCUMENT,
                    (byte) 0,
                    file.getPath().getBytes(StandardCharsets.UTF_8)
            );

            service.send(packet);
        } catch (Exception e) {
            e.printStackTrace();
        }

        EditorFactoryListener.super.editorCreated(event);
    }

    @Override
    public void editorReleased(@NotNull EditorFactoryEvent event) {
        var file = event.getEditor().getVirtualFile();

        if (file != null && ("tpz".equals(file.getExtension()) || "tpk".equals(file.getExtension()))) {
            try {
                var service = Objects.requireNonNull(event.getEditor().getProject()).getService(TopazToolchainService.class).getToolchainManager();
                var packet = new TIPPacket(TIPCommand.CMD_CLOSE, (byte) 0, file.getPath().getBytes(StandardCharsets.UTF_8));
                service.send(packet);
            } catch (Exception e) {
                e.printStackTrace();
            }
        }

        EditorFactoryListener.super.editorReleased(event);
    }
}
