local philips = { width = 3440, height = 1440 }
local ultragear = { width = 1920, height = 1080, vertical_offset = -120 }
local laptop_width = 1920

-- El ancho lógico del UltraGear en vertical es su altura nativa.
local physical_right_edge = philips.width + ultragear.height

-- Philips principal
hl.monitor({
    output   = "DP-2",
    mode     = ("%dx%d@180"):format(philips.width, philips.height),
    position = "0x0",
    scale    = 1,
})

-- ARZOPA inferior
hl.monitor({
    output   = "DP-3",
    mode     = "1920x1080@144",
    position = ("760x%d"):format(philips.height),
    scale    = 1,
})

-- TV Hisense, regla del puerto HDMI cuando se conecta la TV.
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "3840x2160@120",
    position = "auto",
    scale    = 1,
})

-- LG UltraGear vertical, a la derecha del Philips, con ajuste de altura desde el centro.
-- Esta regla específica debe ir después de la regla del puerto HDMI.
hl.monitor({
    output    = "desc:LG Electronics LG ULTRAGEAR",
    mode      = ("%dx%d@120"):format(ultragear.width, ultragear.height),
    position  = ("%dx%d"):format(philips.width, (philips.height - ultragear.width) // 2 + ultragear.vertical_offset),
    scale     = 1,
    transform = 3,
})

-- Las salidas virtuales empiezan a la derecha de las pantallas físicas.
-- Si añades otra pantalla a la derecha, actualiza physical_right_edge.

-- Portátil Windows
hl.monitor({
    output   = "HEADLESS-1",
    mode     = ("%dx1080@144"):format(laptop_width),
    position = ("%dx340"):format(physical_right_edge),
    scale    = 1,
})

-- Samsung Galaxy Tab S8+
hl.monitor({
    output   = "HEADLESS-2",
    mode     = "2800x1752@120",
    position = ("%dx0"):format(physical_right_edge + laptop_width),
    scale    = 1,
})
