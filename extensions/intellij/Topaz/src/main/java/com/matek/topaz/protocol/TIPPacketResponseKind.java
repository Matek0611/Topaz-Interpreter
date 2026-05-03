package com.matek.topaz.protocol;

public enum TIPPacketResponseKind {
    REQUEST,
    RESPONSE;

    public static TIPPacketResponseKind fromInt(int v) {
        return values()[v];
    }
}
