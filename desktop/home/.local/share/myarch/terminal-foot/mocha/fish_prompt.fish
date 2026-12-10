function fish_prompt
    set -l last_status $status

    set_color --bold brblue
    printf '%s' (prompt_pwd)

    set -l branch (command git symbolic-ref --quiet --short HEAD 2>/dev/null)
    if test -n "$branch"
        set_color brmagenta
        printf '  [%s]' "$branch"
    end

    printf '\n'
    if test $last_status -eq 0
        set_color --bold brcyan
    else
        set_color --bold brred
        printf '%d ' $last_status
    end
    printf '> '
    set_color normal
end
