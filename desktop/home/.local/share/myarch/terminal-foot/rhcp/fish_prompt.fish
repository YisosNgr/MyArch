
function fish_prompt
    set -l last_status $status

    # Asterisco de Red Hot Chili Peppers
    set_color --bold ff456d
    printf '✳︎  '

    # Usuario
    set_color --bold cba6f7
    printf '%s ' "$USER"

    # Casa en HOME, carpeta fuera de HOME
    set_color --bold 89dceb
    if test "$PWD" = "$HOME"
        printf '  '
    else
        printf '  '
    end

    # Directorio actual
    set_color --bold f38ba8
    printf '%s ' (prompt_pwd)

    # Rama Git si estamos en un repositorio
    set -l branch (command git symbolic-ref --quiet --short HEAD 2>/dev/null)

    if test -n "$branch"
        set_color --bold f9e2af
        printf '[ %s] ' "$branch"
    end

    # Flechas: verde si todo fue bien, rojo si hubo error
    if test $last_status -eq 0
        set_color --bold a6e3a1
    else
        set_color --bold f38ba8
    end

    printf ' '
    set_color normal
end
