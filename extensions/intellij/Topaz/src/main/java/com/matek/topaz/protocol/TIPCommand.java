package com.matek.topaz.protocol;

public enum TIPCommand {
    CMD_EMPTY,
    CMD_CLOSE,
    CMD_INFO,
    CMD_OPEN_DOCUMENT,
    CMD_EDIT_DOCUMENT,
    CMD_HIGHLIGHTING,
    CMD_FOLDING,
    CMD_TOOLTIP,
    CMD_COMPLETION,
    CMD_DIAGNOSTICS;

    public static TIPCommand fromInt(int v) {
        return values()[v];
    }
}
