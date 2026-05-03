package com.matek.topaz.filetypes;

import com.intellij.openapi.fileTypes.LanguageFileType;
import com.matek.topaz.TopazLanguage;
import com.matek.topaz.assets.TopazIcons;
import org.jetbrains.annotations.Nls;
import org.jetbrains.annotations.NonNls;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import javax.swing.*;

public class TopazPackageFileType extends LanguageFileType {
    public static final TopazPackageFileType INSTANCE = new TopazPackageFileType();

    protected TopazPackageFileType() {
        super(TopazLanguage.INSTANCE);
    }

    @Override
    public @NonNls @NotNull String getName() {
        return "Topaz Package";
    }

    @Override
    public @NotNull String getDescription() {
        return "This file contains all important information about a package.";
    }

    @Override
    public @NotNull String getDefaultExtension() {
        return "tpk";
    }

    @Override
    public @Nullable Icon getIcon() {
        return TopazIcons.MAIN;
    }

    @Override
    public @Nls @NotNull String getDisplayName() {
        return getName();
    }
}
