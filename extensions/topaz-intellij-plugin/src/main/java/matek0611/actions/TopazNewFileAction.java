package matek0611.actions;

import com.intellij.ide.actions.CreateFileFromTemplateAction;
import com.intellij.ide.actions.CreateFileFromTemplateDialog;
import com.intellij.openapi.project.DumbAware;
import com.intellij.openapi.project.Project;
import com.intellij.psi.PsiDirectory;
import matek0611.assets.TopazIcons;
import org.jetbrains.annotations.NotNull;

public class TopazNewFileAction extends CreateFileFromTemplateAction implements DumbAware {
    public TopazNewFileAction() {
        super("Topaz File", "Create a new Topaz file", TopazIcons.MAIN);
    }

    @Override
    protected void buildDialog(@NotNull Project project, @NotNull PsiDirectory directory,
                               @NotNull CreateFileFromTemplateDialog.Builder builder) {
        builder.setTitle("New Topaz File")
                .addKind("Script", TopazIcons.MAIN, "Topaz Script")
                .addKind("Module", TopazIcons.MAIN, "Topaz Module")
                .addKind("GUI application", TopazIcons.MAIN, "Topaz Application")
                .addKind("Package manifest", TopazIcons.MAIN, "Topaz Package");
    }

    @Override
    protected String getActionName(PsiDirectory directory, @NotNull String newName, String templateName) {
        return "Create Topaz File " + newName;
    }
}
