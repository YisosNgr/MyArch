local vars = require("variables")

-- Mantener transparencia de Foot incluso en pantalla completa
hl.window_rule({
    match = { class = "^foot$" },
    opaque = false,
    opacity = vars.windowOpacity .. " override "
           .. vars.windowOpacity .. " override "
           .. vars.windowOpacity .. " override"
})
