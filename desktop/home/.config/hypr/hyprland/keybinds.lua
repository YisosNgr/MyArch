local vars = require("variables")
local fn   = require("utils.functions")


-- Flags
local locked           = { locked = true }
local mouse            = { mouse = true }
local release          = { release = true }
local repeating        = { repeating = true }
local locked_repeating = { locked = true, repeating = true }

local function normalise_keybind(key)
    return key:gsub("%s+", ""):lower()
end

local function valid_keybind(key)
    return type(key) == "string" and key:match("%S") ~= nil
end

local function repeating_unless_mouse(key)
    return not normalise_keybind(key):find("mouse", 1, true) and repeating or nil
end

local function flatten_keybinds(keybinds, keys)
    keys = keys or {}

    if type(keybinds) == "table" then
        for _, keybind in pairs(keybinds) do
            flatten_keybinds(keybind, keys)
        end
    elseif valid_keybind(keybinds) then
        keys[#keys + 1] = keybinds
    end

    return keys
end

local function create_bind(keybinds, action, flags)
    local get_flags = type(flags) == "function" and flags or function()
        return flags
    end

    for _, key in ipairs(flatten_keybinds(keybinds)) do
        hl.bind(key, action, get_flags(key))
    end
end

local function extend_keybind(base, suffix)
    return valid_keybind(base) and base .. " + " .. suffix or nil
end

-- Launcher
local launcher_default = normalise_keybind("SUPER + SUPER_L")
create_bind(
    vars.kbLauncher,
    hl.dsp.global("caelestia:launcher"),
    function(key)
        return normalise_keybind(key) == launcher_default and release or nil
    end
)

-- Misc
create_bind(vars.kbSession, hl.dsp.global("caelestia:session"))
create_bind(vars.kbShowSidebar, hl.dsp.global("caelestia:sidebar"))
create_bind(vars.kbClearNotifs, hl.dsp.global("caelestia:clearNotifs"), locked)
create_bind(vars.kbShowPanels, hl.dsp.global("caelestia:showall"))
create_bind(vars.kbLock, hl.dsp.global("caelestia:lock"))

-- Restore lock
create_bind(vars.kbRestoreLock, function()
    hl.dispatch(hl.dsp.exec_cmd("caelestia shell -d"))
    hl.dispatch(hl.dsp.global("caelestia:lock"))
end)

-- Kill/restart
create_bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd("qs -c caelestia kill"), release)
create_bind(
    "CTRL + SUPER + ALT + R",
    hl.dsp.exec_cmd("qs -c caelestia kill; sleep .1; caelestia shell -d"),
    release
)

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    create_bind(extend_keybind(vars.kbGoToWs, key), fn.wsaction("focus", "", i))
    create_bind(extend_keybind(vars.kbMoveWinToWs, key), fn.wsaction("move", "", i))
    create_bind(extend_keybind(vars.kbGoToWsGroup, key), fn.wsaction("focus", "group", i))
    create_bind(extend_keybind(vars.kbMoveWinToWsGroup, key), fn.wsaction("move", "group", i))
end

-- Go to workspace -1/+1
create_bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), repeating_unless_mouse)
create_bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), repeating_unless_mouse)

-- Match Caelestia's workspace scroll, including empty slots on this monitor.
local function focus_workspace_on_monitor(selector)
    local focus = hl.dsp.focus({ workspace = selector })
    return function()
        local special = hl.get_active_special_workspace()
        if special then
            local name = special.name:gsub("^special:", "")
            hl.dispatch(hl.dsp.workspace.toggle_special(name))
        end
        hl.dispatch(focus)
    end
end

create_bind(vars.kbPrevWsOnMonitor, focus_workspace_on_monitor("r-1"), repeating_unless_mouse)
create_bind(vars.kbNextWsOnMonitor, focus_workspace_on_monitor("r+1"), repeating_unless_mouse)

local function focus_monitor(selector)
    local focus = hl.dsp.focus({ monitor = selector })
    return function()
        local previous = hl.get_active_monitor()
        local result = hl.dispatch(focus)
        if result.ok and hl.get_active_monitor() ~= previous then
            -- Refresh pointer focus after warping, including on an empty workspace.
            hl.dispatch(hl.dsp.cursor.move(hl.get_cursor_pos()))
        end
    end
end

create_bind(vars.kbPrevMonitor, focus_monitor("-1"))
create_bind(vars.kbNextMonitor, focus_monitor("+1"))

-- Go to workspace group -1/+1
create_bind(vars.kbPrevWsGroup, hl.dsp.focus({ workspace = "-10" }), repeating_unless_mouse)
create_bind(vars.kbNextWsGroup, hl.dsp.focus({ workspace = "+10" }), repeating_unless_mouse)

-- Move window to workspace -1/+1
create_bind(vars.kbMoveWinToWsNext, hl.dsp.window.move({ workspace = "+1" }), repeating_unless_mouse)
create_bind(vars.kbMoveWinToWsPrev, hl.dsp.window.move({ workspace = "-1" }), repeating_unless_mouse)

-- Move window to/from special workspace
create_bind(vars.kbMoveWinToWsSpecial, hl.dsp.window.move({ workspace = "special:special" }))
create_bind(vars.kbMoveWinFromWsSpecial, hl.dsp.window.move({ workspace = "e+0" }))

-- Window groups
create_bind(vars.kbWindowCycleNext, hl.dsp.window.cycle_next(), repeating)
create_bind(vars.kbWindowCyclePrev, hl.dsp.window.cycle_next({ next = false }), repeating)
create_bind(vars.kbWindowGroupCycleNext, hl.dsp.group.next(), repeating)
create_bind(vars.kbWindowGroupCyclePrev, hl.dsp.group.prev(), repeating)
create_bind(vars.kbToggleGroup, hl.dsp.group.toggle())
create_bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
create_bind(vars.kbGroupLockActive, hl.dsp.group.lock())

-- Window actions
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    create_bind("SUPER + ALT + " .. dir, hl.dsp.focus({ direction = dir }))
    create_bind("SUPER + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end

create_bind(vars.kbWindowDecreaseWidth, fn.resize_active_window("x", -10), repeating)
create_bind(vars.kbWindowIncreaseWidth, fn.resize_active_window("x", 10), repeating)
create_bind(vars.kbWindowDecreaseHeight, fn.resize_active_window("y", -10), repeating)
create_bind(vars.kbWindowIncreaseHeight, fn.resize_active_window("y", 10), repeating)

create_bind({ vars.kbMoveWindow, "SUPER + mouse:272" }, hl.dsp.window.drag(), mouse)

local minimized_workspace = "special:win-z-minimized"
local minimized_windows = {}
local minimize_order = 0

local function window_under_cursor()
    local monitor = hl.get_monitor_at_cursor()
    local workspace = monitor and (monitor.active_special_workspace or monitor.active_workspace)
    if not workspace then return end

    local cursor = hl.get_cursor_pos()
    local fullscreen = workspace.fullscreen_window
    local windows = hl.get_windows()
    local hovered, priority = nil, 0
    -- Hyprland returns windows in stacking order, from bottom to top.
    for i = #windows, 1, -1 do
        local window = windows[i]
        local pinned = window.pinned
        local above_fullscreen = not fullscreen or window == fullscreen
            or (window.floating and window.allowed_over_fullscreen)
        if window.accepts_input and not window.hidden and window.workspace
            and (pinned or (window.workspace == workspace and above_fullscreen)) then
            local at, size = window.at, window.size
            local rank = pinned and 3 or (window.floating and 2 or 1)
            if rank > priority and cursor.x >= at.x and cursor.x < at.x + size.x
                and cursor.y >= at.y and cursor.y < at.y + size.y then
                hovered, priority = window, rank
            end
        end
    end
    return hovered
end

local vertical_drag_settings
create_bind(vars.kbMoveWindowVertical, function()
    if vertical_drag_settings then
        -- The native drag ends before this release callback runs.
        if next(vertical_drag_settings) then hl.config({ dwindle = vertical_drag_settings }) end
        vertical_drag_settings = nil
        return
    end

    local window = window_under_cursor()
    local layout = window and window.layout
    vertical_drag_settings = {}
    if layout and layout.name == "dwindle" then
        vertical_drag_settings = {
            split_width_multiplier = hl.get_config("dwindle.split_width_multiplier"),
            smart_split = hl.get_config("dwindle.smart_split"),
            precise_mouse_move = hl.get_config("dwindle.precise_mouse_move"),
        }
        -- Make the split vertical and let the drop position choose top or bottom.
        hl.config({ dwindle = { split_width_multiplier = 3, smart_split = false, precise_mouse_move = false } })
    end
    return hl.dispatch(hl.dsp.window.drag())
end, mouse)

local function restore_window_state(window, saved)
    if saved.group and saved.group.size and not saved.group.denied then
        saved.group:add(window, math.min(saved.group_index, saved.group.size + 1))
    end
    if saved.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = window, action = "on" }))
    end
end

create_bind(vars.kbMinimizeWindow, function()
    local window = window_under_cursor()
    if not window or window.workspace.addressable_name == minimized_workspace then return end

    local id = window.stable_id
    local group = window.group
    local workspace = window.workspace
    local saved = {
        workspace = workspace.id or (workspace.special and workspace.addressable_name or "name:" .. workspace.addressable_name),
        pinned = window.pinned,
        group = group,
        group_index = group and group.current_index,
    }
    if group then
        group:remove(window)
    end
    if saved.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = window, action = "off" }))
    end
    hl.dispatch(hl.dsp.window.move({ window = window, workspace = minimized_workspace, follow = false }))
    if window.workspace.addressable_name == minimized_workspace then
        minimize_order = minimize_order + 1
        saved.order = minimize_order
        minimized_windows[id] = saved
    else
        restore_window_state(window, saved)
    end
end)

create_bind(vars.kbRestoreMinimizedWindow, function()
    local window, order = nil, -1
    for _, candidate in ipairs(hl.get_workspace_windows(minimized_workspace)) do
        local saved = minimized_windows[candidate.stable_id]
        local candidate_order = saved and saved.order or 0
        if candidate_order > order then
            window, order = candidate, candidate_order
        end
    end
    if not window then return end

    local id = window.stable_id
    local saved = minimized_windows[id]
    local workspace = saved and saved.workspace or hl.get_active_workspace()
    if not workspace then return end
    local result = hl.dispatch(hl.dsp.window.move({ window = window, workspace = workspace, follow = true }))
    if result.ok and window.workspace.addressable_name ~= minimized_workspace then
        minimized_windows[id] = nil
        if saved then restore_window_state(window, saved) end
    end
end)

hl.on("window.close", function(window)
    minimized_windows[window.stable_id] = nil
end)

create_bind({ vars.kbResizeWindow, "SUPER + mouse:273" }, hl.dsp.window.resize(), mouse)
create_bind(vars.kbCenterWindow, hl.dsp.window.center())
create_bind(vars.kbNormalizeWindow, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
    hl.dispatch(hl.dsp.window.center())
end)
create_bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end)
create_bind(vars.kbPinWindow, hl.dsp.window.pin())
create_bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
create_bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }))
create_bind(vars.kbToggleWindowFloating, hl.dsp.window.float())
create_bind(vars.kbCloseWindow, hl.dsp.window.close())

-- Special workspace toggles
create_bind(vars.kbSpecialWs, fn.toggle("specialws"))
create_bind(vars.kbSystemMonitorWs, fn.toggle("sysmon"))
create_bind(vars.kbMusicWs, fn.toggle("music"))
create_bind(vars.kbCommunicationWs, fn.toggle("communication"))
create_bind(vars.kbTodoWs, fn.toggle("todo"))

-- Apps
local function focus_or_launch(key, command, class)
    create_bind(key, function()
        local window = hl.get_window("class:" .. class)
        if window and window.workspace and window.workspace.name ~= minimized_workspace then
            hl.dispatch(hl.dsp.focus({ window = window }))
            return
        end

        local workspace = hl.get_active_workspace()
        local rules = workspace and { workspace = workspace.name } or nil
        hl.dispatch(hl.dsp.exec_cmd(command, rules))
    end)
end

create_bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
create_bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
focus_or_launch(vars.kbObsidian, vars.obsidian, "^(md[.]obsidian[.]Obsidian|obsidian)$")
focus_or_launch(vars.kbDiscord, vars.discord, "^(discord|Discord)$")
focus_or_launch(vars.kbSpotify, vars.spotify, "^(spotify|Spotify|Spotify Free|com[.]spotify[.]Client)$")
focus_or_launch(vars.kbChatGPT, vars.chatgpt, "^Chatgpt$")
create_bind(vars.kbLifeOS, hl.dsp.exec_cmd(vars.lifeOS))
create_bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor))
create_bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
create_bind(vars.kbAudioSettings, hl.dsp.exec_cmd(vars.audioSettings))

-- Utilities
-- desktop-engine-guide:begin
create_bind(vars.kbShowControls, function()
    local window = hl.get_window("class:^hyprland-controls$")
    if window then
        hl.dispatch(hl.dsp.window.close({ window = window }))
        return
    end

    local workspace = hl.get_active_workspace()
    local rules = workspace and { workspace = workspace.name } or nil
    hl.dispatch(hl.dsp.exec_cmd('python3 "$HOME/.config/hypr/utils/show-controls.py"', rules))
end)
-- desktop-engine-guide:end
create_bind(vars.kbScreenshot, hl.dsp.exec_cmd("flameshot gui"), locked)
create_bind(vars.kbScreenshotFreeze, hl.dsp.global("caelestia:screenshotFreeze"))
create_bind(vars.kbScreenshotRegion, hl.dsp.global("caelestia:screenshot"))
create_bind(vars.kbRecord, hl.dsp.exec_cmd("caelestia record"))
create_bind(vars.kbRecordSound, hl.dsp.exec_cmd("caelestia record -s"))
create_bind(vars.kbRecordRegion, hl.dsp.exec_cmd("caelestia record -r"))
create_bind(vars.kbColorPicker, hl.dsp.exec_cmd("hyprpicker -a"))

-- Brightness
create_bind("XF86MonBrightnessUp", hl.dsp.global("caelestia:brightnessUp"), locked)
create_bind("XF86MonBrightnessDown", hl.dsp.global("caelestia:brightnessDown"), locked)

-- Media
create_bind({ vars.kbMediaToggle, "XF86AudioPlay", "XF86AudioPause" }, hl.dsp.global("caelestia:mediaToggle"), locked)
create_bind({ vars.kbMediaNext, "XF86AudioNext" }, hl.dsp.global("caelestia:mediaNext"), locked)
create_bind({ vars.kbMediaPrev, "XF86AudioPrev" }, hl.dsp.global("caelestia:mediaPrev"), locked)
create_bind({ vars.kbMediaStop, "XF86AudioStop" }, hl.dsp.global("caelestia:mediaStop"), locked)

-- Volume
create_bind({ vars.kbVolumeMute, "XF86AudioMute" }, hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked)
create_bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked)
create_bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l " ..
        (vars.volumeMax / 100) .. " @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
    ),
    locked_repeating
)
create_bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    locked_repeating
)

-- Sleep
create_bind(vars.kbSleep, hl.dsp.exec_cmd(vars.sleepGestureCmd), locked)

-- Clipboard and emoji picker
create_bind(vars.kbClipboard, hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard"))
create_bind(vars.kbClipboardDel, hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard -d"))
create_bind(vars.kbEmoji, hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"))
create_bind(
    vars.kbClipboardPasteLatest,
    hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"'),
    locked
)

-- Testing
create_bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    )
)
