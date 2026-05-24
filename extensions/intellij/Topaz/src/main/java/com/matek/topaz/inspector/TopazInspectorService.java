package com.matek.topaz.inspector;

import com.intellij.execution.configurations.GeneralCommandLine;
import com.intellij.execution.process.OSProcessHandler;
import com.intellij.execution.process.ProcessEvent;
import com.intellij.execution.process.ProcessListener;
import com.intellij.openapi.application.Application;
import com.intellij.openapi.application.ApplicationManager;
import com.intellij.openapi.diagnostic.Logger;
import com.intellij.openapi.util.Key;
import com.matek.topaz.protocol.TIPPacket;
import com.matek.topaz.structure.TopazASTToken;

import org.jetbrains.annotations.NotNull;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.*;
import java.util.function.Consumer;

public class TopazInspectorService {
    private static final Logger LOG = Logger.getInstance(TopazInspectorService.class);
    private static final TopazInspectorService INSTANCE = new TopazInspectorService();

    public static TopazInspectorService getInstance() {
        return INSTANCE;
    }

    private OSProcessHandler processHandler;
    private OutputStream stdin;
    private InputStream stdout;

    private final ExecutorService reader = Executors.newSingleThreadExecutor();

    private Consumer<TIPPacket> handler;

    public final Map<String, List<TopazASTToken>> modulesTokens = new HashMap<>();

    public void start(String path, Consumer<TIPPacket> handler) throws Exception {
        this.handler = handler;
        restart(path);
    }

    public synchronized void restart(String path) throws Exception {
        stop();

        LOG.info("Starting Topaz inspector: " + path);
        GeneralCommandLine commandLine = new GeneralCommandLine(path)
                .withParentEnvironmentType(GeneralCommandLine.ParentEnvironmentType.CONSOLE)
                .withRedirectErrorStream(false);

        processHandler = new OSProcessHandler(commandLine);
        processHandler.addProcessListener(new ProcessListener() {
            @Override
            public void processTerminated(@NotNull ProcessEvent event) {
                LOG.warn("Topaz inspector process exited with code " + event.getExitCode());
            }
        });

        stdin = processHandler.getProcess().getOutputStream();
        stdout = processHandler.getProcess().getInputStream();

        Application application = ApplicationManager.getApplication();
        application.executeOnPooledThread(this::processLoop);

        processHandler.startNotify();
    }

    public void processLoop() {
        while (isRunning()) {
            try {
                TIPPacket packet = TopazStreamReader.read(stdout);

                if (handler != null)
                    handler.accept(packet);
            } catch (IOException e) {
                return;
            }
        }
    }

    public synchronized void send(TIPPacket packet) throws IOException {
        if (processHandler.isProcessTerminated() || processHandler.isProcessTerminating() || stdin == null) {
            throw new IOException("Topaz inspector is not running");
        }
        stdin.write(packet.toBytes());
        stdin.flush();
    }

    public synchronized void stop() {
        if (processHandler != null) {
            processHandler.destroyProcess();
            processHandler = null;
        }
    }

    public boolean isRunning() {
        return processHandler.getProcess().isAlive();
    }
}
