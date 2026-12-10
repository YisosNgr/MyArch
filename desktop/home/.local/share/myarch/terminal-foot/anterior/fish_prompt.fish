
function fish_prompt
    printf '%s %s' "$USER" (prompt_pwd)
    set -l branch (command git symbolic-ref --quiet --short HEAD 2>/dev/null)
    if test -n "$branch"
        printf ' (%s)' "$branch"
    end
    printf ' $ '
end
