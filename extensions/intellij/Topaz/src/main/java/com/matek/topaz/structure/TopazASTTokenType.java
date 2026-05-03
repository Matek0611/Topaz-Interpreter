package com.matek.topaz.structure;

public enum TopazASTTokenType {
    NONE,
    KEYWORD,
    IDENTIFIER,
    SPECIAL,
    OPERATOR,
    SYMBOL,
    TYPE,
    CONST,
    COMMENT,
    DOCS,
    NUMBER,
    CHAR,
    STRING;

    public static TopazASTTokenType fromInt(int v) {
        return values()[v];
    }
}