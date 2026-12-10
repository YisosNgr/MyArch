function fish_greeting
    # Espacio superior
    printf '\n\n'
    
    # Logo Arch + cuadro informativo
    if command -q fastfetch
        fastfetch --key-padding-left 5
    end
    
    # Espacio inferior
    printf '\n\n\n'
end
