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

    property int barHeight: 42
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

    property color background: "#080708"
    property color surface: "#090809"
    property color surfaceVariant: "#261e20"
    property color surfaceContainerLowest: "#080708"
    property color surfaceContainerLow: "#100d0f"
    property color surfaceContainer: "#161214"
    property color surfaceContainerHigh: "#1e191b"
    property color surfaceContainerHighest: "#282124"
    property color inverseSurface: "#f7f0f1"
    property color inverseOnSurface: "#141012"
    property color surfaceTint: "#ff9eaa"

    property color primary: "#ff9eaa"
    property color primaryContainer: "#5e2029"
    property color secondary: "#e6b8bc"
    property color secondaryContainer: "#44282b"
    property color tertiary: "#f0c28e"
    property color tertiaryContainer: "#4a3114"
    property color error: "#ff8f85"
    property color errorContainer: "#6b0e12"
    property color outline: "#6e5c5f"
    property color outlineVariant: "#3b2f31"

    property color fgBackground: "#f7f0f1"
    property color fg: "#f7f0f1"
    property color fgMuted: "#ccb6b8"
    property color fgPrimary: "#24070b"
    property color fgPrimaryContainer: "#ffe0e3"
    property color fgSecondary: "#241114"
    property color fgSecondaryContainer: "#ffe0e3"
    property color fgTertiary: "#241504"
    property color fgTertiaryContainer: "#ffebd4"
    property color fgError: "#2b0305"
    property color fgErrorContainer: "#ffe2df"

    readonly property color bg: root.surfaceContainerLowest
    readonly property color bgElevated: root.surfaceContainerLow
    readonly property color bgCard: root.surfaceContainer
    readonly property color bgHover: root.surfaceContainerHigh
    readonly property color accent: root.primary
    readonly property color accentText: root.fgPrimary
    readonly property color border: Qt.rgba(root.outlineVariant.r, root.outlineVariant.g, root.outlineVariant.b, 0.9)
    readonly property color borderStrong: Qt.rgba(root.outline.r, root.outline.g, root.outline.b, 0.78)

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

    function deepen(c, factor) {
        if (!root.dark)
            return c;
        return Qt.darker(c, factor);
    }

    function applyPalette(colors) {
        if (!colors)
            return;
        root.background = root.deepen(readColor(colors.background, root.background), 1.85);
        root.fgBackground = Qt.lighter(readColor(colors.on_background, root.fgBackground), 1.06);
        root.surface = root.deepen(readColor(colors.surface, root.surface), 1.75);
        root.fg = Qt.lighter(readColor(colors.on_surface, root.fg), 1.06);
        root.surfaceVariant = root.deepen(readColor(colors.surface_variant, root.surfaceVariant), 1.55);
        root.fgMuted = readColor(colors.on_surface_variant, root.fgMuted);
        root.surfaceContainerLowest = root.deepen(readColor(colors.surface_container_lowest, root.surfaceContainerLowest), 1.9);
        root.surfaceContainerLow = root.deepen(readColor(colors.surface_container_low, root.surfaceContainerLow), 1.65);
        root.surfaceContainer = root.deepen(readColor(colors.surface_container, root.surfaceContainer), 1.5);
        root.surfaceContainerHigh = root.deepen(readColor(colors.surface_container_high, root.surfaceContainerHigh), 1.38);
        root.surfaceContainerHighest = root.deepen(readColor(colors.surface_container_highest, root.surfaceContainerHighest), 1.28);
        root.inverseSurface = readColor(colors.inverse_surface, root.inverseSurface);
        root.inverseOnSurface = readColor(colors.inverse_on_surface, root.inverseOnSurface);
        root.surfaceTint = readColor(colors.surface_tint, root.surfaceTint);

        root.primary = readColor(colors.primary, root.primary);
        root.fgPrimary = root.deepen(readColor(colors.on_primary, root.fgPrimary), 1.35);
        root.primaryContainer = root.deepen(readColor(colors.primary_container, root.primaryContainer), 1.2);
        root.fgPrimaryContainer = Qt.lighter(readColor(colors.on_primary_container, root.fgPrimaryContainer), 1.05);

        root.secondary = readColor(colors.secondary, root.secondary);
        root.fgSecondary = root.deepen(readColor(colors.on_secondary, root.fgSecondary), 1.3);
        root.secondaryContainer = root.deepen(readColor(colors.secondary_container, root.secondaryContainer), 1.25);
        root.fgSecondaryContainer = readColor(colors.on_secondary_container, root.fgSecondaryContainer);

        root.tertiary = readColor(colors.tertiary, root.tertiary);
        root.fgTertiary = root.deepen(readColor(colors.on_tertiary, root.fgTertiary), 1.3);
        root.tertiaryContainer = root.deepen(readColor(colors.tertiary_container, root.tertiaryContainer), 1.25);
        root.fgTertiaryContainer = readColor(colors.on_tertiary_container, root.fgTertiaryContainer);

        root.error = readColor(colors.error, root.error);
        root.fgError = root.deepen(readColor(colors.on_error, root.fgError), 1.3);
        root.errorContainer = root.deepen(readColor(colors.error_container, root.errorContainer), 1.2);
        root.fgErrorContainer = readColor(colors.on_error_container, root.fgErrorContainer);

        root.outline = readColor(colors.outline, root.outline);
        root.outlineVariant = root.deepen(readColor(colors.outline_variant, root.outlineVariant), 1.2);
        root.paletteUpdated();
    }

    function applyBase16(base16) {
        if (!base16)
            return;
        const c0 = root.deepen(readColor(base16.color0, root.surfaceContainerLowest), 1.6);
        const c1 = readColor(base16.color1, root.error);
        const c2 = readColor(base16.color2, root.tertiary);
        const c4 = readColor(base16.color4, root.primary);
        const c5 = readColor(base16.color5, root.secondary);
        const c7 = Qt.lighter(readColor(base16.color7, root.fg), 1.06);
        const c8 = readColor(base16.color8, root.outline);
        root.background = c0;
        root.surface = c0;
        root.surfaceContainerLowest = c0;
        root.surfaceContainerLow = Qt.lighter(c0, 1.35);
        root.surfaceContainer = Qt.lighter(c0, 1.6);
        root.surfaceContainerHigh = Qt.lighter(c0, 1.9);
        root.surfaceContainerHighest = Qt.lighter(c0, 2.2);
        root.fgBackground = c7;
        root.fg = c7;
        root.fgMuted = Qt.darker(c7, 1.18);
        root.primary = c4;
        root.secondary = c5;
        root.tertiary = c2;
        root.error = c1;
        root.outline = c8;
        root.outlineVariant = Qt.darker(c8, 1.45);
        root.paletteUpdated();
    }
}
