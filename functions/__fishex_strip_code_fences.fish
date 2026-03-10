function __fishex_strip_code_fences --description 'Normalize Codex output into a raw command'
    set -l text (string trim -- "$argv[1]")

    if string match -rq '^```' -- "$text"
        set text (string replace -r '^```[^\n]*\n' '' -- "$text")
        set text (string replace -r '\n```$' '' -- "$text")
        set text (string trim -- "$text")
    end

    if string match -rq '^`[^`].*`$' -- "$text"
        set text (string sub -s 2 -l (math (string length -- "$text") - 2) -- "$text")
    end

    printf '%s\n' "$text"
end
