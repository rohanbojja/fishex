function __fishex_build_prompt --description 'Build the Codex prompt for a rewrite request'
    set -l current_command $argv[1]
    set -l instruction $argv[2]

    if test -n "$current_command"
        printf '%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n' \
            'Return exactly one fish shell command.' \
            'Do not include markdown, code fences, backticks, labels, or explanations.' \
            'Prefer the smallest command that satisfies the instruction in the current working directory.' \
            'If a current command is provided, edit it minimally unless the instruction clearly requires a different command.' \
            "Working directory: $PWD" \
            'Current command:' \
            "$current_command" \
            'Instruction:' \
            "$instruction"
        return
    end

    printf '%s\n%s\n%s\n%s\n%s\n%s\n%s\n' \
        'Return exactly one fish shell command.' \
        'Do not include markdown, code fences, backticks, labels, or explanations.' \
        'Prefer the smallest command that satisfies the instruction in the current working directory.' \
        "Working directory: $PWD" \
        'Generate a command from scratch.' \
        'Instruction:' \
        "$instruction"
end
