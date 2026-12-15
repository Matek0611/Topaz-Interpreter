package matek0611.packages;

import com.intellij.execution.process.ProcessOutput;
import com.intellij.notification.NotificationGroupManager;
import com.intellij.notification.NotificationType;
import com.intellij.openapi.actionSystem.ActionUpdateThread;
import com.intellij.openapi.actionSystem.AnActionEvent;
import com.intellij.openapi.actionSystem.DefaultActionGroup;
import com.intellij.openapi.actionSystem.ActionManager;
import com.intellij.openapi.actionSystem.ActionToolbar;
import com.intellij.openapi.application.ApplicationManager;
import com.intellij.openapi.application.ModalityState;
import com.intellij.openapi.fileChooser.FileChooser;
import com.intellij.openapi.fileChooser.FileChooserDescriptor;
import com.intellij.openapi.fileChooser.FileChooserDescriptorFactory;
import com.intellij.openapi.project.DumbAwareAction;
import com.intellij.openapi.project.Project;
import com.intellij.openapi.ui.Messages;
import com.intellij.openapi.wm.ToolWindow;
import com.intellij.openapi.wm.ToolWindowFactory;
import com.intellij.icons.AllIcons;
import com.intellij.ui.components.JBList;
import com.intellij.ui.components.JBScrollPane;
import com.intellij.ui.content.Content;
import com.intellij.ui.content.ContentFactory;
import org.jetbrains.annotations.NotNull;

import javax.swing.*;
import java.awt.*;
import java.util.List;

public final class TopazPackagesToolWindowFactory implements ToolWindowFactory {
    @Override
    public void createToolWindowContent(@NotNull Project project, @NotNull ToolWindow toolWindow) {
        DefaultListModel<TopazPackageManager.Info> model = new DefaultListModel<>();
        JBList<TopazPackageManager.Info> list = new JBList<>(model);
        list.setCellRenderer(new DefaultListCellRenderer() {
            @Override
            public Component getListCellRendererComponent(JList<?> source, Object value, int index,
                                                          boolean selected, boolean focus) {
                TopazPackageManager.Info info = (TopazPackageManager.Info) value;
                String needs = info.requires().isEmpty() ? "" : "  requires " + String.join(", ", info.requires());
                JLabel label = (JLabel) super.getListCellRendererComponent(source,
                        info.name() + " " + info.version() + needs, index, selected, focus);
                label.setToolTipText(info.description() + " (" + info.path() + ")");
                label.setIcon(AllIcons.Nodes.PpLib);
                return label;
            }
        });
        list.getEmptyText().setText("No packages are installed");

        Runnable refresh = () -> ApplicationManager.getApplication().executeOnPooledThread(() -> {
            try {
                List<TopazPackageManager.Info> items = TopazPackageManager.installed(project);
                ApplicationManager.getApplication().invokeLater(() -> {
                    model.clear();
                    items.forEach(model::addElement);
                }, ModalityState.any());
            } catch (Exception e) {
                ApplicationManager.getApplication().invokeLater(() -> {
                    model.clear();
                    list.getEmptyText().setText(e.getMessage());
                }, ModalityState.any());
            }
        });

        DefaultActionGroup group = new DefaultActionGroup();
        group.add(new PackageAction("Refresh", AllIcons.Actions.Refresh, () -> refresh.run()));
        group.add(new PackageAction("Install Package", AllIcons.General.Add, () -> {
            String value = Messages.showInputDialog(project,
                    "Package name, .tpkg archive or package folder to install:", "Install Topaz Package", null);
            if (value != null && !value.isBlank()) {
                execute(project, "Installing " + value.trim(), refresh, "install", value.trim());
            }
        }));
        group.add(new PackageAction("Install From Archive", AllIcons.Actions.Install, () -> {
            FileChooserDescriptor descriptor = FileChooserDescriptorFactory.createSingleFileDescriptor("tpkg");
            FileChooser.chooseFile(descriptor, project, null, file ->
                    execute(project, "Installing package", refresh, "install", file.getPath()));
        }));
        group.add(new PackageAction("Uninstall Package", AllIcons.General.Remove, () -> {
            TopazPackageManager.Info selected = list.getSelectedValue();
            if (selected != null) {
                execute(project, "Removing " + selected.name(), refresh, "uninstall", selected.name());
            }
        }));
        group.add(new PackageAction("Add Package Source", AllIcons.Nodes.Folder, () -> {
            FileChooser.chooseFile(FileChooserDescriptorFactory.createSingleFolderDescriptor(), project, null,
                    folder -> execute(project, "Adding a package source", refresh, "source", "add", folder.getPath()));
        }));
        group.add(new PackageAction("Check Requirements", AllIcons.Actions.Checked, () ->
                execute(project, "Checking requirements", refresh, "check")));

        ActionToolbar toolbar = ActionManager.getInstance().createActionToolbar("TopazPackages", group, true);
        toolbar.setTargetComponent(list);

        JPanel panel = new JPanel(new BorderLayout());
        panel.add(toolbar.getComponent(), BorderLayout.NORTH);
        panel.add(new JBScrollPane(list), BorderLayout.CENTER);

        Content content = ContentFactory.getInstance().createContent(panel, "", false);
        toolWindow.getContentManager().addContent(content);
        refresh.run();
    }

    private static void execute(Project project, String title, Runnable refresh, String... arguments) {
        ApplicationManager.getApplication().executeOnPooledThread(() -> {
            String text;
            NotificationType type = NotificationType.INFORMATION;
            try {
                ProcessOutput output = TopazPackageManager.run(project, arguments);
                text = TopazPackageManager.describe(output);
                if (output.getExitCode() != 0) {
                    type = NotificationType.WARNING;
                }
            } catch (Exception e) {
                text = e.getMessage();
                type = NotificationType.ERROR;
            }

            String message = text;
            NotificationType kind = type;
            NotificationGroupManager.getInstance().getNotificationGroup("Topaz")
                    .createNotification(title, message, kind).notify(project);
            refresh.run();
        });
    }

    private static final class PackageAction extends DumbAwareAction {
        private final Runnable action;

        PackageAction(String text, Icon icon, Runnable action) {
            super(text, null, icon);
            this.action = action;
        }

        @Override
        public void actionPerformed(@NotNull AnActionEvent event) {
            action.run();
        }

        @Override
        public @NotNull ActionUpdateThread getActionUpdateThread() {
            return ActionUpdateThread.BGT;
        }
    }
}
