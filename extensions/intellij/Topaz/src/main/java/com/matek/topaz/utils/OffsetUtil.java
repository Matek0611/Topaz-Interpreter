package com.matek.topaz.utils;

import com.intellij.openapi.editor.Document;

public class OffsetUtil {
    public static int toOffset(Document doc, long line, long column) {
        int l = (int)line - 1;
        int c = (int)column - 1;

        if (l < 0 || l >= doc.getLineCount())
            return 0;

        return doc.getLineStartOffset(l) + c;
    }
}
