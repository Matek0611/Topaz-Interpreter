package com.matek.topaz;

import com.intellij.lang.Language;

public class TopazLanguage extends Language {
    public static final TopazLanguage INSTANCE = new TopazLanguage();

    private TopazLanguage() {
        super("Topaz", "topaz");
    }
}
