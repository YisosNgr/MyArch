local scheme = require("scheme.current")
local launch_zen = 'python3 "$HOME/.config/hypr/utils/launch-zen.py"'

return {
    ------------------
    ---- HYPRLAND ----
    ------------------

    -- Apps
    terminal                   = "foot",
    browser                    = launch_zen .. " --keybind-new-window",
    obsidian                   = "obsidian",
    discord                    = "discord",
    spotify                    = "flatpak run com.spotify.Client",
    chatgpt                    = "chatgpt",
    lifeOS                     = launch_zen .. ' --blank-window "${MYARCH_LIFEOS_URL:-about:blank}"',
    editor                     = "codium",
    fileExplorer               = "thunar",
    audioSettings              = "pwvucontrol",

    -- Touchpad
    touchpadDisableTyping      = true,
    touchpadScrollFactor       = 0.3,
    gestureFingers             = 3,
    workspaceSwipeFingers      = 4,
    gestureFingersMore         = 4,

    -- Blur
    blurEnabled                = true,
    blurSpecialWs              = false,
    blurPopups                 = true,
    blurInputMethods           = true,
    blurSize                   = 8,
    blurPasses                 = 2,
    blurXray                   = false,

    -- Shadow
    shadowEnabled              = true,
    shadowRange                = 15,
    shadowRenderPower          = 4,
    shadowColour               = "rgba(" .. scheme.inversePrimary .. "10)",

    -- Gaps
    workspaceGaps              = 20,
    windowGapsIn               = 5,
    windowGapsOut              = 10,
    singleWindowGapsOut        = 20,

    -- Window styling
    windowOpacity              = 0.95,
    windowRounding             = 15,
    windowBorderSize           = 1,
    activeWindowBorderColour   = "rgba(" .. scheme.primary .. "e6)",
    inactiveWindowBorderColour = "rgba(" .. scheme.onSurfaceVariant .. "11)",

    -- Misc
    volumeStep                 = 10,
    volumeMax                  = 100,
    cursorTheme                = "catppuccin-mocha-lavender-cursors",
    cursorSize                 = 24,
    sleepGestureCmd = "notify-send 'Suspensión desactivada' 'El gesto de suspensión está deshabilitado'",

    ------------------
    ---- KEYBINDS ----
    ------------------

    kbGoToWs                   = "SUPER",
    kbGoToWsGroup              = "CTRL + SUPER",
    kbMoveWinToWs              = "SUPER + CTRL",
    kbMoveWinToWsGroup         = "CTRL + SUPER + ALT",

    -- Workspaces
    kbMoveWinToWsSpecial       = "SUPER + CTRL + S",
    kbMoveWinFromWsSpecial     = "SUPER + CTRL + SHIFT + S",
    kbMoveWinToWsNext          = "SUPER + CTRL + Right",
    kbMoveWinToWsPrev          = "SUPER + CTRL + Left",
    kbNextWs                   = "SUPER + CTRL + ALT + Right",
    kbPrevWs                   = "SUPER + CTRL + ALT + Left",
    kbNextWsOnMonitor          = "SUPER + Right",
    kbPrevWsOnMonitor          = "SUPER + Left",
    kbNextMonitor              = "CTRL + Right",
    kbPrevMonitor              = "CTRL + Left",
    kbNextWsGroup              = "CTRL + SUPER + Right",
    kbPrevWsGroup              = "CTRL + SUPER + Left",

    -- Window Group
    kbWindowCycleNext          = "ALT + TAB",
    kbWindowCyclePrev          = "SHIFT + Q",
    kbWindowGroupCycleNext     = "CTRL + ALT + TAB",
    kbWindowGroupCyclePrev     = "CTRL + SHIFT + ALT + TAB",
    kbUngroup                  = "SUPER + U",
    kbToggleGroup              = "SUPER + Comma",
    kbGroupLockActive          = "SUPER + SHIFT + Comma",

    -- Window Actions
    kbWindowDecreaseWidth      = "ALT + Right",
    kbWindowIncreaseWidth      = "ALT + Left",
    kbWindowDecreaseHeight     = "ALT + Down",
    kbWindowIncreaseHeight     = "ALT + Up",

    kbMoveWindow               = "",
    kbMoveWindowVertical       = "SUPER + V",
    kbMinimizeWindow           = "SUPER + Z",
    kbRestoreMinimizedWindow    = "ALT + Z",
    kbResizeWindow             = "",
    kbCenterWindow             = "CTRL + SUPER + 0",
    kbNormalizeWindow          = "CTRL + SUPER + ALT + 0",
    kbWindowPip                = "SUPER + ALT + Backslash",
    kbPinWindow                = "ALT + P",
    kbWindowFullscreen         = "ALT + F",
    kbWindowBorderedFullscreen = "SUPER + ALT + F",
    kbToggleWindowFloating     = "SUPER + F",
    kbCloseWindow              = "SUPER + X",

    -- Special workspaces
    kbSpecialWs                = "SUPER + W",
    kbSystemMonitorWs          = "CTRL + SHIFT + Escape",
    kbMusicWs                  = "SUPER + M",
    kbCommunicationWs          = "",
    kbTodoWs                   = "SUPER + R",

    -- Apps
    kbTerminal                 = "SUPER + Return",
    kbBrowser                  = "SUPER + B",
    kbObsidian                 = "SUPER + O",
    kbDiscord                  = "SUPER + D",
    kbSpotify                  = "SUPER + S",
    kbChatGPT                  = "SUPER + C",
    kbLifeOS                   = "SUPER + L",
    kbEditor                   = "SUPER + E",
    kbFileExplorer             = "SUPER + T",
    kbAudioSettings            = "SUPER + P",

    -- Utilities
    kbShowControls             = "F10",
    kbScreenshot               = "Prior",
    kbScreenshotFreeze         = "SUPER + SHIFT + S",
    kbScreenshotRegion         = "SUPER + ALT + S",
    kbRecord                   = "CTRL + ALT + R",
    kbRecordSound              = "SUPER + ALT + R",
    kbRecordRegion             = "SUPER + SHIFT + ALT + R",
    kbColorPicker              = "SUPER + SHIFT + C",

    -- Media
    kbMediaToggle              = "CTRL + SUPER + Space",
    kbMediaNext                = "CTRL + SUPER + Equal",
    kbMediaPrev                = "CTRL + SUPER + Minus",
    kbMediaStop                = "CTRL + SUPER + Backspace",
    kbVolumeMute               = "SUPER + SHIFT + M",

    -- Misc
    kbLauncher                 = "SUPER + Space",
    kbSession                  = "CTRL + ALT + Delete",
    kbShowSidebar              = "SUPER + N",
    kbClearNotifs              = "CTRL + ALT + C",
    kbShowPanels               = "SUPER + K",
    kbLock                     = "CTRL + SUPER + ALT + L",
    kbRestoreLock              = "SUPER + ALT + L",
    kbSleep                    = "SUPER + SHIFT + L",

    -- Clipboard and emoji picker
    kbClipboard                = "SUPER + ALT + C",
    kbClipboardDel             = "SUPER + CTRL + C",
    kbClipboardPasteLatest     = "CTRL + SHIFT + ALT + V",
    kbEmoji                    = "SUPER + Period",
}
