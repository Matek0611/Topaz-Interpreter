package com.matek.topaz.inspector;

import com.intellij.openapi.project.Project;
import com.matek.topaz.protocol.TIPPacket;
import com.matek.topaz.structure.TopazASTToken;
import com.matek.topaz.structure.TopazASTTokenType;

import java.io.ByteArrayInputStream;
import java.io.DataInputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.stream.IntStream;

public class TopazInspectorRouter {
    public static void handleInfo(TopazInspectorService inspectorService, Project project, TIPPacket packet) {
        DataInputStream in = new DataInputStream(new ByteArrayInputStream(packet.content));

        try {
            TIPPacket.VERSION = in.readInt();
        } catch (IOException e) {
            TIPPacket.VERSION = TIPPacket.DEFAULT_VERSION;
        }
    }

    public static void handleHighlighting(TopazInspectorService inspectorService, Project project, TIPPacket packet) {
        int separatorIndex = IntStream.range(0, packet.content.length).filter(i -> packet.content[i] == '\n').findFirst().orElse(0);
        String modulePath = new String(Arrays.copyOfRange(packet.content, 0, separatorIndex), StandardCharsets.UTF_8);
        ArrayList<TopazASTToken> tokens = new ArrayList<>();

        ByteArrayInputStream bytes = new ByteArrayInputStream(Arrays.copyOfRange(packet.content, separatorIndex + 1, packet.content.length));
        DataInputStream in = new DataInputStream(bytes);
        while (bytes.available() > 0) {
            TopazASTToken token = new TopazASTToken();
            try {
                token.line = in.readLong();
                token.column = in.readLong();

                int valueLength = in.readInt();
                token.value = new String(in.readNBytes(valueLength), StandardCharsets.UTF_8);

                token.size = in.readLong();
                token.type = TopazASTTokenType.fromInt(in.readByte());

                tokens.add(token);
            } catch (IOException e) {
                break;
            }
        }

        inspectorService.modulesTokens.put(modulePath, tokens);
    }

    public static void handle(TopazInspectorService inspectorService, Project project, TIPPacket packet) {
        switch (packet.command) {
            case CMD_INFO -> handleInfo(inspectorService, project, packet);
            case CMD_HIGHLIGHTING -> handleHighlighting(inspectorService, project, packet);
        }
    }
}
