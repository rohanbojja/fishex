function __fishex_accept_line --description 'Rewrite trailing comment instructions with Codex'
    set -l line (commandline --current-buffer)
    set -l parsed (__fishex_extract_directive "$line")

    if test $status -ne 0
        commandline -f execute
        return
    end

    set -l parts (string split -m 1 \x1e -- "$parsed")
    set -l current_command $parts[1]
    set -l instruction $parts[2]

    printf '\n[fishex] rewriting...\n' >&2
    set -l rewritten (__fishex_rewrite_command "$current_command" "$instruction")
    if test $status -ne 0
        commandline -f repaint
        return 1
    end

    set rewritten (string trim -- "$rewritten")
    if test -z "$rewritten"
        printf '\n[fishex] Codex returned an empty command.\n' >&2
        commandline -f repaint
        return 1
    end

    if set -q FISHEX_ECHO_REWRITE
        and test "$FISHEX_ECHO_REWRITE" = 1
        printf '[fishex] %s\n' "$rewritten" >&2
    end

    commandline --replace -- "$rewritten"

    if set -q FISHEX_AUTO_EXECUTE
        and test "$FISHEX_AUTO_EXECUTE" = 1
        commandline -f execute
    else
        commandline -f repaint
    end
end
