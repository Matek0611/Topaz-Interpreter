package com.matek.topaz.filetypes;

import com.intellij.openapi.fileTypes.LanguageFileType;
import com.intellij.openapi.util.NlsSafe;
import com.matek.topaz.TopazLanguage;
import com.matek.topaz.assets.TopazIcons;
import org.jetbrains.annotations.Nls;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import javax.swing.*;

public class TopazModuleFileType extends LanguageFileType {
    public static final TopazModuleFileType INSTANCE = new TopazModuleFileType();

    protected TopazModuleFileType() {
        super(TopazLanguage.INSTANCE);
    }

    @NotNull
    @Override
    public String getName() {
        return "Topaz Module";
    }

    @Override
    public @NotNull String getDescription() {
        return "This file may contain declarations (types, functions, etc.) and script code.";
    }

    @Override
    public @NlsSafe @NotNull String getDefaultExtension() {
        return "tpz";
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
