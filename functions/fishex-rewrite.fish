function fishex-rewrite --description 'Rewrite a fish command or instruction with Codex'
    set -l line

    if test (count $argv) -gt 0
        set line (string join ' ' -- $argv)
    else if status is-interactive
        set line (commandline --current-buffer)
    else
        printf 'usage: fishex-rewrite "<command # instruction>"\n' >&2
        return 1
    end

    set -l current_command ''
    set -l instruction ''
    set -l parsed (__fishex_extract_directive "$line")

    if test $status -eq 0
        set -l parts (string split -m 1 \x1e -- "$parsed")
        set current_command $parts[1]
        set instruction $parts[2]
    else
        set instruction (string trim -- "$line")
        set instruction (string replace -r '^#\s*' '' -- "$instruction")
    end

    if test -z "$instruction"
        printf 'fishex-rewrite: no instruction found\n' >&2
        return 1
    end

    __fishex_rewrite_command "$current_command" "$instruction"
end
