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

    property color background: "#161112"
    property color surface: "#161112"
    property color surfaceVariant: "#524344"
    property color surfaceContainerLowest: "#110d0e"
    property color surfaceContainerLow: "#1f191a"
    property color surfaceContainer: "#251e1f"
    property color surfaceContainerHigh: "#302829"
    property color surfaceContainerHighest: "#3b3233"
    property color inverseSurface: "#f0dedf"
    property color inverseOnSurface: "#362e2f"
    property color surfaceTint: "#ffb2b9"

    property color primary: "#ffb2b9"
    property color primaryContainer: "#72333b"
    property color secondary: "#e6bdc0"
    property color secondaryContainer: "#5c3f42"
    property color tertiary: "#e8be91"
    property color tertiaryContainer: "#5e411d"
    property color error: "#ffb4ab"
    property color errorContainer: "#93000a"
    property color outline: "#a08c8d"
    property color outlineVariant: "#524344"

    property color fgBackground: "#f2e5e6"
    property color fg: "#f2e5e6"
    property color fgMuted: "#d7c1c3"
    property color fgPrimary: "#561d25"
    property color fgPrimaryContainer: "#ffd9dc"
    property color fgSecondary: "#44292c"
    property color fgSecondaryContainer: "#ffd9dc"
    property color fgTertiary: "#442b08"
    property color fgTertiaryContainer: "#ffdcb8"
    property color fgError: "#690005"
    property color fgErrorContainer: "#ffdad6"

    readonly property color bg: root.surfaceContainerLowest
    readonly property color bgElevated: root.surfaceContainerLow
    readonly property color bgCard: root.surfaceContainer
    readonly property color bgHover: root.surfaceContainerHigh
    readonly property color accent: root.primary
    readonly property color accentText: root.fgPrimary
    readonly property color border: Qt.rgba(root.outlineVariant.r, root.outlineVariant.g, root.outlineVariant.b, 0.72)
    readonly property color borderStrong: Qt.rgba(root.outline.r, root.outline.g, root.outline.b, 0.85)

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
        root.fgBackground = readColor(colors.on_background, root.fgBackground);
        root.surface = readColor(colors.surface, root.surface);
        root.fg = readColor(colors.on_surface, root.fg);
        root.surfaceVariant = readColor(colors.surface_variant, root.surfaceVariant);
        root.fgMuted = readColor(colors.on_surface_variant, root.fgMuted);
        root.surfaceContainerLowest = readColor(colors.surface_container_lowest, root.surfaceContainerLowest);
        root.surfaceContainerLow = readColor(colors.surface_container_low, root.surfaceContainerLow);
        root.surfaceContainer = readColor(colors.surface_container, root.surfaceContainer);
        root.surfaceContainerHigh = readColor(colors.surface_container_high, root.surfaceContainerHigh);
        root.surfaceContainerHighest = readColor(colors.surface_container_highest, root.surfaceContainerHighest);
        root.inverseSurface = readColor(colors.inverse_surface, root.inverseSurface);
        root.inverseOnSurface = readColor(colors.inverse_on_surface, root.inverseOnSurface);
        root.surfaceTint = readColor(colors.surface_tint, root.surfaceTint);

        root.primary = readColor(colors.primary, root.primary);
        root.fgPrimary = readColor(colors.on_primary, root.fgPrimary);
        root.primaryContainer = readColor(colors.primary_container, root.primaryContainer);
        root.fgPrimaryContainer = readColor(colors.on_primary_container, root.fgPrimaryContainer);

        root.secondary = readColor(colors.secondary, root.secondary);
        root.fgSecondary = readColor(colors.on_secondary, root.fgSecondary);
        root.secondaryContainer = readColor(colors.secondary_container, root.secondaryContainer);
        root.fgSecondaryContainer = readColor(colors.on_secondary_container, root.fgSecondaryContainer);

        root.tertiary = readColor(colors.tertiary, root.tertiary);
        root.fgTertiary = readColor(colors.on_tertiary, root.fgTertiary);
        root.tertiaryContainer = readColor(colors.tertiary_container, root.tertiaryContainer);
        root.fgTertiaryContainer = readColor(colors.on_tertiary_container, root.fgTertiaryContainer);

        root.error = readColor(colors.error, root.error);
        root.fgError = readColor(colors.on_error, root.fgError);
        root.errorContainer = readColor(colors.error_container, root.errorContainer);
        root.fgErrorContainer = readColor(colors.on_error_container, root.fgErrorContainer);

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
        const c7 = readColor(base16.color7, root.fg);
        const c8 = readColor(base16.color8, root.outline);
        root.background = c0;
        root.surface = c0;
        root.surfaceContainerLowest = c0;
        root.surfaceContainerLow = Qt.lighter(c0, 1.15);
        root.surfaceContainer = Qt.lighter(c0, 1.3);
        root.surfaceContainerHigh = Qt.lighter(c0, 1.5);
        root.surfaceContainerHighest = Qt.lighter(c0, 1.75);
        root.fgBackground = c7;
        root.fg = c7;
        root.fgMuted = Qt.darker(c7, 1.2);
        root.primary = c4;
        root.secondary = c5;
        root.tertiary = c2;
        root.error = c1;
        root.outline = c8;
        root.outlineVariant = Qt.darker(c8, 1.35);
        root.paletteUpdated();
    }
}
