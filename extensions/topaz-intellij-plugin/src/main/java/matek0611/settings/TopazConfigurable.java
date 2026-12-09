package matek0611.settings;

import com.intellij.openapi.fileChooser.FileChooserDescriptorFactory;
import com.intellij.openapi.options.Configurable;
import com.intellij.openapi.ui.ComboBox;
import com.intellij.openapi.ui.TextFieldWithBrowseButton;
import com.intellij.ui.components.JBCheckBox;
import com.intellij.ui.components.JBLabel;
import com.intellij.util.ui.FormBuilder;
import matek0611.lsp.TopazLsp;
import org.jetbrains.annotations.Nls;
import org.jetbrains.annotations.Nullable;

import javax.swing.*;

public class TopazConfigurable implements Configurable {
    private TextFieldWithBrowseButton interpreter;
    private TextFieldWithBrowseButton server;
    private TextFieldWithBrowseButton packages;
    private ComboBox<String> language;
    private JSpinner indent;
    private JBCheckBox useServer;

    @Override
    public @Nls String getDisplayName() {
        return "Topaz";
    }

    @Override
    public @Nullable JComponent createComponent() {
        interpreter = new TextFieldWithBrowseButton();
        interpreter.addBrowseFolderListener(null, FileChooserDescriptorFactory.createSingleFileDescriptor());
        server = new TextFieldWithBrowseButton();
        server.addBrowseFolderListener(null, FileChooserDescriptorFactory.createSingleFileDescriptor());
        packages = new TextFieldWithBrowseButton();
        packages.addBrowseFolderListener(null, FileChooserDescriptorFactory.createSingleFolderDescriptor());
        language = new ComboBox<>(new String[]{"en", "pl", "auto"});
        indent = new JSpinner(new SpinnerNumberModel(2, 1, 8, 1));
        useServer = new JBCheckBox("Use the Topaz language server");

        JBLabel hint = new JBLabel("<html>Empty paths are searched in TOPAZ_HOME, in a trusted project's "
                + "<code>release/bin</code> and on PATH.</html>");
        hint.setEnabled(false);

        return FormBuilder.createFormBuilder()
                .addLabeledComponent("Interpreter (topaz):", interpreter)
                .addLabeledComponent("Language server (topaz-lsp):", server)
                .addLabeledComponent("Packages directory:", packages)
                .addComponent(hint)
                .addLabeledComponent("Message language:", language)
                .addLabeledComponent("Indent width for formatting:", indent)
                .addComponent(useServer)
                .addComponentFillVertically(new JPanel(), 0)
                .getPanel();
    }

    @Override
    public boolean isModified() {
        TopazSettings.Data data = TopazSettings.getInstance().getState();
        return !interpreter.getText().equals(data.interpreterPath)
                || !server.getText().equals(data.serverPath)
                || !packages.getText().equals(data.packagesPath)
                || !data.messageLanguage.equals(language.getSelectedItem())
                || data.indentWidth != (Integer) indent.getValue()
                || data.useLanguageServer != useServer.isSelected();
    }

    @Override
    public void apply() {
        TopazSettings.Data data = TopazSettings.getInstance().getState();
        data.interpreterPath = interpreter.getText().trim();
        data.serverPath = server.getText().trim();
        data.packagesPath = packages.getText().trim();
        data.messageLanguage = String.valueOf(language.getSelectedItem());
        data.indentWidth = (Integer) indent.getValue();
        data.useLanguageServer = useServer.isSelected();
        TopazLsp.restartAll();
    }

    @Override
    public void reset() {
        TopazSettings.Data data = TopazSettings.getInstance().getState();
        interpreter.setText(data.interpreterPath);
        server.setText(data.serverPath);
        packages.setText(data.packagesPath);
        language.setSelectedItem(data.messageLanguage);
        indent.setValue(data.indentWidth);
        useServer.setSelected(data.useLanguageServer);
    }
}
