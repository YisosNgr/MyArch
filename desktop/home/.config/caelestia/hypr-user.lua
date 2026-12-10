-- # steam-big-picture:begin
hl.bind("SUPER + G", hl.dsp.exec_cmd('"$HOME/.local/bin/steam-big-picture" open'))
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd('"$HOME/.local/bin/steam-big-picture" toggle'))
-- # steam-big-picture:end

-- Move the cursor by monitor identity, even when HDMI is shared.
do
    local function move_cursor_to_monitor(description)
        for _, monitor in ipairs(hl.get_monitors()) do
            if monitor.enabled and monitor.dpms_status and not monitor.is_mirror
                and monitor.description:lower():find(description, 1, true) then
                local mode = monitor.mode
                hl.dispatch(hl.dsp.cursor.move({
                    x = monitor.x + math.floor(mode.width / 2),
                    y = monitor.y + math.floor(mode.height / 2),
                }))
                return
            end
        end
    end

    hl.bind("SUPER + F1", function() move_cursor_to_monitor("34m2c3500l") end,
        { description = "Cursor al Philips de 34 pulgadas" })
    hl.bind("SUPER + F2", function() move_cursor_to_monitor("arzopa") end,
        { description = "Cursor al ARZOPA" })
    hl.bind("SUPER + F3", function() move_cursor_to_monitor("lg ultragear") end,
        { description = "Cursor al LG UltraGear" })
    hl.bind("SUPER + F4", function() move_cursor_to_monitor("hisense") end,
        { description = "Cursor al televisor Hisense" })
end

-- desktop-engine-version-guides:begin
do
    hl.window_rule({
        match = { initial_class = "^desktop-engine-guide-v[123]$" },
        float = true, center = true, size = "960 760", opacity = "1.0 override",
    })
    for number = 1, 3 do
        local version = tostring(number)
        hl.bind("F" .. tostring(number + 6), function()
            local window = hl.get_window("class:^desktop-engine-guide-v" .. version .. "$")
            if window then
                hl.dispatch(hl.dsp.window.close({ window = window }))
                return
            end
            local workspace = hl.get_active_workspace()
            local rules = workspace and { workspace = workspace.name } or nil
            hl.dispatch(hl.dsp.exec_cmd('python3 "$HOME/.config/hypr/utils/desktop-engine-guide.py" ' .. version, rules))
        end, { description = "Guía nativa de Desktop Engine V" .. version })
    end
end
-- desktop-engine-version-guides:end
