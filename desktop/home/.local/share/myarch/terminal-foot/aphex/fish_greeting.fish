function fish_greeting
    if command -q fastfetch
        fastfetch --pipe false --logo-type none --key-padding-left 0 |
            awk '{
                if (!started) {
                    plain = $0
                    gsub(/\033\[[0-?]*[ -\/]*[@-~]/, "", plain)
                    if (plain !~ /[^[:space:]]/) next
                    started = 1
                }
                print
            }'
    end
end
