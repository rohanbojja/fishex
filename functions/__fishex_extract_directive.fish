function __fishex_extract_directive --description 'Split a buffer into command and trailing comment instruction'
    set -l line $argv[1]
    set -l in_single 0
    set -l in_double 0
    set -l escaped 0

    for idx in (seq (string length -- "$line"))
        set -l ch (string sub -s $idx -l 1 -- "$line")

        if test $escaped -eq 1
            set escaped 0
            continue
        end

        if test $in_single -eq 1
            if test "$ch" = "'"
                set in_single 0
            end
            continue
        end

        if test $in_double -eq 1
            switch $ch
                case '\\'
                    set escaped 1
                case '"'
                    set in_double 0
            end
            continue
        end

        switch $ch
            case '\\'
                set escaped 1
            case "'"
                set in_single 1
            case '"'
                set in_double 1
            case '#'
                set -l prev_char ''
                if test $idx -gt 1
                    set prev_char (string sub -s (math $idx - 1) -l 1 -- "$line")
                end

                if test $idx -eq 1
                    or string match -rq '[[:space:]]' -- "$prev_char"
                    set -l current_command ''
                    if test $idx -gt 1
                        set current_command (string trim --right -- (string sub -s 1 -l (math $idx - 1) -- "$line"))
                    end

                    set -l instruction (string trim -- (string sub -s (math $idx + 1) -- "$line"))
                    if test -n "$instruction"
                        string join \x1e -- "$current_command" "$instruction"
                        return 0
                    end
                    return 1
                end
        end
    end

    return 1
end
