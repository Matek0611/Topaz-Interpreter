#!/bin/bash

modify_bundle() {
    local PROGRAM_NAME="$1"
    local NEW_BUNDLE_NAME="$2"
    shift 2
    local LPROJ_FOLDERS=("$@")

    local BUNDLE_PATH="./../bin/${PROGRAM_NAME}.app"
    local ICON_PATH="./../../resources/${PROGRAM_NAME}.icns"

    if [ ! -d "$BUNDLE_PATH" ]; then
        echo "Bundle not found: $BUNDLE_PATH"
        return 1
    fi

    local BUNDLES_OUT_DIR="./../bundles"

    if [ -d "$BUNDLES_OUT_DIR" ]; then
        rm -R "${BUNDLES_OUT_DIR}"
    fi

    mkdir -p "${BUNDLES_OUT_DIR}"

    local BUNDLE_COPY_PATH="${BUNDLES_OUT_DIR}/${NEW_BUNDLE_NAME}.app"
    cp -R "$BUNDLE_PATH" "$BUNDLE_COPY_PATH"
    echo "Copied: $BUNDLE_COPY_PATH"

    local PROGRAM_BIN_PATH="${BUNDLE_COPY_PATH}/Contents/MacOS"
    rm -R "${PROGRAM_BIN_PATH}"
    mkdir -p "${PROGRAM_BIN_PATH}"
    cp "./../bin/${PROGRAM_NAME}" "${PROGRAM_BIN_PATH}/${PROGRAM_NAME}"
    echo "Symbolic link replaced."

    local INFO_PLIST="$BUNDLE_COPY_PATH/Contents/Info.plist"
    local RESOURCES_PATH="$BUNDLE_COPY_PATH/Contents/Resources"

    if [ ! -d "$RESOURCES_PATH" ]; then
        mkdir -p "$RESOURCES_PATH"
    fi

    local ICON_NAME="${PROGRAM_NAME}.icns"
    cp "$ICON_PATH" "$RESOURCES_PATH/$ICON_NAME"

    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string $ICON_NAME" "$INFO_PLIST" 2>/dev/null || \
    /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile $ICON_NAME" "$INFO_PLIST"
    echo "Changed icon to: $ICON_NAME"

    for LPROJ in "${LPROJ_FOLDERS[@]}"; do
        local LPROJ_PATH="$RESOURCES_PATH/$LPROJ.lproj"
        if [ ! -d "$LPROJ_PATH" ]; then
            mkdir -p "$LPROJ_PATH"
            echo "Added localization folder: $LPROJ_PATH"
        fi
        echo "CFBundleName = \"${NEW_BUNDLE_NAME}\";" > "$LPROJ_PATH/InfoPlist.strings"
    done

    echo "Done."
}

LANGS=(en pl de)

modify_bundle "topazcide" "Topaz Compact IDE" ${LANGS}
