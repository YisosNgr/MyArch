function fish_greeting
    # Espacio superior
    printf '\n\n'
    
    # Logo de Red Hot Chili Peppers y cuadro informativo
    if command -q fastfetch
        fastfetch --logo-type file --logo "$HOME/.local/state/terminal-foot.7XkfDC4G/rhcp/logo.txt" --key-padding-left 5
    end
    
    # Espacio inferior
    printf '\n\n\n'
end
