package com.matek.topaz.inspector;

import com.intellij.openapi.editor.Document;
import com.intellij.openapi.editor.event.DocumentEvent;
import com.intellij.openapi.editor.event.BulkAwareDocumentListener;
import com.intellij.openapi.fileEditor.FileDocumentManager;
import com.matek.topaz.protocol.TIPCommand;
import com.matek.topaz.protocol.TIPPacket;
import com.intellij.openapi.project.ProjectLocator;
import com.matek.topaz.toolchain.TopazToolchainService;

import java.nio.charset.StandardCharsets;

public class TopazDocumentListener implements BulkAwareDocumentListener {
    @Override
    public void documentChanged(DocumentEvent event) {
        Document document = event.getDocument();
        var file = FileDocumentManager.getInstance().getFile(document);

        if (file != null && ("tpz".equals(file.getExtension()) || "tpk".equals(file.getExtension()))) {
            try {
                var projects = ProjectLocator.getInstance().getProjectsForFile(file);
                if (!projects.isEmpty()) {
                    var service = projects.stream().findFirst().get().getService(TopazToolchainService.class).getToolchainManager();
                    var content = (file.getPath() + "\n" + document.getText()).getBytes(StandardCharsets.UTF_8);
                    var packet = new TIPPacket(TIPCommand.CMD_EDIT_DOCUMENT, (byte) 0, content);
                    service.send(packet);
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
    }
}
