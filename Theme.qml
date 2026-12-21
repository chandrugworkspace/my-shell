pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property string fontFamily: "JetBrainsMono Nerd Font"
    property int fontSizeXs: 10
    property int fontSizeSm: 11
    property int fontSizeMd: 12
    property int fontSizeLg: 14
    property int fontSizeXl: 18
    property int fontSizeClock: 64

    property int barHeight: 36
    property int spacingXs: 4
    property int spacingSm: 6
    property int spacingMd: 10
    property int spacingLg: 16
    property int spacingXl: 24

    property int radiusSm: 8
    property int radiusMd: 12
    property int radiusLg: 16
    property int radiusXl: 22
    property int radiusPill: 999

    property bool dark: true
    property string schemeType: "scheme-tonal-spot"

    property color background: "#141213"
    property color surface: "#141213"
    property color surfaceVariant: "#524345"
    property color surfaceContainerLowest: "#0f0d0e"
    property color surfaceContainerLow: "#1d1b1c"
    property color surfaceContainer: "#211f20"
    property color surfaceContainerHigh: "#2c292a"
    property color surfaceContainerHighest: "#373435"
    property color inverseSurface: "#ebe0e1"
    property color inverseOnSurface: "#322f30"
    property color surfaceTint: "#ffb2bc"

    property color primary: "#ffb2bc"
    property color primaryContainer: "#72333c"
    property color secondary: "#e5bdc2"
    property color secondaryContainer: "#5c3f43"
    property color tertiary: "#eabc93"
    property color tertiaryContainer: "#5f401f"
    property color error: "#ffb4ab"
    property color errorContainer: "#93000a"
    property color outline: "#9e8c8e"
    property color outlineVariant: "#524345"

    property color _onBackground: "#ebe0e1"
    property color _onSurface: "#ebe0e1"
    property color _onSurfaceVariant: "#d7c1c3"
    property color _onPrimary: "#561d26"
    property color _onPrimaryContainer: "#ffd9dd"
    property color _onSecondary: "#43292d"
    property color _onSecondaryContainer: "#ffd9dd"
    property color _onTertiary: "#452a0b"
    property color _onTertiaryContainer: "#ffdcb8"
    property color _onError: "#690005"
    property color _onErrorContainer: "#ffdad6"

    readonly property color onBackground: root._onBackground
    readonly property color onSurface: root._onSurface
    readonly property color onSurfaceVariant: root._onSurfaceVariant
    readonly property color onPrimary: root._onPrimary
    readonly property color onPrimaryContainer: root._onPrimaryContainer
    readonly property color onSecondary: root._onSecondary
    readonly property color onSecondaryContainer: root._onSecondaryContainer
    readonly property color onTertiary: root._onTertiary
    readonly property color onTertiaryContainer: root._onTertiaryContainer
    readonly property color onError: root._onError
    readonly property color onErrorContainer: root._onErrorContainer

    readonly property color bg: root.surfaceContainerLowest
    readonly property color bgElevated: root.surfaceContainerLow
    readonly property color bgCard: root.surfaceContainer
    readonly property color bgHover: root.surfaceContainerHigh
    readonly property color fg: root._onSurface
    readonly property color fgMuted: root._onSurfaceVariant
    readonly property color accent: root.primary
    readonly property color accentText: root._onPrimary
    readonly property color border: Qt.rgba(root.outlineVariant.r, root.outlineVariant.g, root.outlineVariant.b, 0.55)
    readonly property color borderStrong: Qt.rgba(root.outline.r, root.outline.g, root.outline.b, 0.7)

    signal paletteUpdated()

    function readColor(entry, fallback) {
        if (!entry)
            return fallback;
        if (typeof entry === "string")
            return entry;
        if (typeof entry.color === "string")
            return entry.color;
        if (root.dark && entry.dark && typeof entry.dark.color === "string")
            return entry.dark.color;
        if (!root.dark && entry.light && typeof entry.light.color === "string")
            return entry.light.color;
        if (entry.default && typeof entry.default.color === "string")
            return entry.default.color;
        return fallback;
    }

    function applyPalette(colors) {
        if (!colors)
            return;
        root.background = readColor(colors.background, root.background);
        root._onBackground = readColor(colors.on_background, root._onBackground);
        root.surface = readColor(colors.surface, root.surface);
        root._onSurface = readColor(colors.on_surface, root._onSurface);
        root.surfaceVariant = readColor(colors.surface_variant, root.surfaceVariant);
        root._onSurfaceVariant = readColor(colors.on_surface_variant, root._onSurfaceVariant);
        root.surfaceContainerLowest = readColor(colors.surface_container_lowest, root.surfaceContainerLowest);
        root.surfaceContainerLow = readColor(colors.surface_container_low, root.surfaceContainerLow);
        root.surfaceContainer = readColor(colors.surface_container, root.surfaceContainer);
        root.surfaceContainerHigh = readColor(colors.surface_container_high, root.surfaceContainerHigh);
        root.surfaceContainerHighest = readColor(colors.surface_container_highest, root.surfaceContainerHighest);
        root.inverseSurface = readColor(colors.inverse_surface, root.inverseSurface);
        root.inverseOnSurface = readColor(colors.inverse_on_surface, root.inverseOnSurface);
        root.surfaceTint = readColor(colors.surface_tint, root.surfaceTint);

        root.primary = readColor(colors.primary, root.primary);
        root._onPrimary = readColor(colors.on_primary, root._onPrimary);
        root.primaryContainer = readColor(colors.primary_container, root.primaryContainer);
        root._onPrimaryContainer = readColor(colors.on_primary_container, root._onPrimaryContainer);

        root.secondary = readColor(colors.secondary, root.secondary);
        root._onSecondary = readColor(colors.on_secondary, root._onSecondary);
        root.secondaryContainer = readColor(colors.secondary_container, root.secondaryContainer);
        root._onSecondaryContainer = readColor(colors.on_secondary_container, root._onSecondaryContainer);

        root.tertiary = readColor(colors.tertiary, root.tertiary);
        root._onTertiary = readColor(colors.on_tertiary, root._onTertiary);
        root.tertiaryContainer = readColor(colors.tertiary_container, root.tertiaryContainer);
        root._onTertiaryContainer = readColor(colors.on_tertiary_container, root._onTertiaryContainer);

        root.error = readColor(colors.error, root.error);
        root._onError = readColor(colors.on_error, root._onError);
        root.errorContainer = readColor(colors.error_container, root.errorContainer);
        root._onErrorContainer = readColor(colors.on_error_container, root._onErrorContainer);

        root.outline = readColor(colors.outline, root.outline);
        root.outlineVariant = readColor(colors.outline_variant, root.outlineVariant);
        root.paletteUpdated();
    }

    function applyBase16(base16) {
        if (!base16)
            return;
        const c0 = readColor(base16.color0, root.surfaceContainerLowest);
        const c1 = readColor(base16.color1, root.error);
        const c2 = readColor(base16.color2, root.tertiary);
        const c4 = readColor(base16.color4, root.primary);
        const c5 = readColor(base16.color5, root.secondary);
        const c7 = readColor(base16.color7, root._onSurface);
        const c8 = readColor(base16.color8, root.outline);
        root.background = c0;
        root.surface = c0;
        root.surfaceContainerLowest = c0;
        root.surfaceContainerLow = Qt.lighter(c0, 1.15);
        root.surfaceContainer = Qt.lighter(c0, 1.3);
        root.surfaceContainerHigh = Qt.lighter(c0, 1.5);
        root.surfaceContainerHighest = Qt.lighter(c0, 1.75);
        root._onBackground = c7;
        root._onSurface = c7;
        root._onSurfaceVariant = Qt.darker(c7, 1.2);
        root.primary = c4;
        root.secondary = c5;
        root.tertiary = c2;
        root.error = c1;
        root.outline = c8;
        root.outlineVariant = Qt.darker(c8, 1.35);
        root.paletteUpdated();
    }
}
