package com.matek.topaz.settings;

import com.intellij.openapi.application.ApplicationManager;
import com.intellij.openapi.options.Configurable;
import com.intellij.openapi.options.ConfigurationException;
import com.intellij.openapi.util.NlsContexts;
import com.intellij.util.ui.JBUI;
import org.jetbrains.annotations.Nullable;

import javax.swing.*;
import javax.swing.text.AbstractDocument;
import javax.swing.text.AttributeSet;
import javax.swing.text.BadLocationException;
import javax.swing.text.DocumentFilter;
import java.awt.*;

public class TopazConfigurable implements Configurable {
    private JTextField versionNumberEditor;
    private JTextField inspectorTextField;

    public static TopazSettings settings() {
        return ApplicationManager.getApplication().getService(TopazSettings.class);
    }

    @Override
    public @NlsContexts.ConfigurableName String getDisplayName() {
        return "Topaz";
    }

    @Override
    public @Nullable JComponent createComponent() {
        JPanel panel = new JPanel(new GridBagLayout());
        GridBagConstraints c = new GridBagConstraints();

        c.insets = JBUI.insets(5);
        c.fill = GridBagConstraints.NONE;
        c.anchor = GridBagConstraints.LINE_START;
        c.weightx = 1.0;
        c.gridx = 0;
        c.gridy = 0;

        JLabel versionLabel = new JLabel("Version:");
        versionNumberEditor = new JTextField();
        versionNumberEditor.setText(settings().getVersion() / 10000 + "." + settings().getVersion() % 10000);
        ((AbstractDocument) versionNumberEditor.getDocument()).setDocumentFilter(new DocumentFilter() {
            @Override
            public void replace(FilterBypass fb, int offset, int length, String text, AttributeSet attrs)
                    throws BadLocationException {

                String currentText = fb.getDocument().getText(0, fb.getDocument().getLength());
                String nextText = currentText.substring(0, offset) + text + currentText.substring(offset + length);

                if (nextText.matches("\\d{4}\\.\\d{1,4}"))
                    super.replace(fb, offset, length, text, attrs);
            }
        });
        versionNumberEditor.setInputVerifier(new InputVerifier() {
            @Override
            public boolean verify(JComponent input) {
                String text = ((JTextField) input).getText();
                return text.matches("\\d{4}\\.\\d{1,4}");
            }
        });
        versionNumberEditor.setColumns(10);

        panel.add(versionLabel, c);
        c.gridy++;
        panel.add(versionNumberEditor, c);
        c.gridy++;

        JLabel inspectorLabel = new JLabel("Inspector Path:");
        inspectorTextField = new JTextField();
        inspectorTextField.setToolTipText("Path to analyzer executable. Leave blank to set the default value.");
        inspectorTextField.setText(settings().getInspectorPath());

        panel.add(inspectorLabel, c);
        c.gridy++;
        c.fill = GridBagConstraints.HORIZONTAL;
        panel.add(inspectorTextField, c);
        c.gridy++;

        c.weighty = 1;
        panel.add(new JPanel(), c);

        return panel;
    }

    private int getVersion() {
        String text = versionNumberEditor.getText().trim();

        if (text.isEmpty())
            throw new IllegalArgumentException("Version is empty");

        String[] parts = text.split("\\.");

        int major = 0;
        int minor = 0;

        try {
            major = Integer.parseInt(parts[0]);

            if (parts.length > 1) {
                minor = Integer.parseInt(parts[1]);
            }

        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("Invalid version format: " + text);
        }

        return major * 10000 + minor;
    }

    private boolean isVersionValid() {
        try {
            getVersion();
            return true;
        } catch (NumberFormatException e) {
            return false;
        }
    }

    private boolean isVersionChanged() {
        return getVersion() != settings().getVersion();
    }

    private boolean isInspectorPathChanged() {
        return !inspectorTextField.getText().equals(settings().getInspectorPath());
    }

    @Override
    public boolean isModified() {
        return isVersionChanged() || isInspectorPathChanged();
    }

    @Override
    public void apply() throws ConfigurationException {
        if (!isVersionValid())
            throw new ConfigurationException("Invalid version number");

        if (inspectorTextField.getText().isEmpty())
            settings().setInspectorPath(TopazInspectorPathResolver.resolve());
        else
            settings().setInspectorPath(inspectorTextField.getText());

        settings().setVersion(getVersion());
    }
}
