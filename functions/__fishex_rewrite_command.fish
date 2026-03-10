function __fishex_rewrite_command --description 'Ask Codex for a fish command rewrite'
    set -l current_command $argv[1]
    set -l instruction $argv[2]
    set -l codex_bin codex
    set -l selected_model ''
    set -l selected_effort ''
    set -q FISHEX_CODEX_BIN; and set codex_bin $FISHEX_CODEX_BIN

    if string match -rq '/' -- "$codex_bin"
        if not test -x "$codex_bin"
            printf '\n[fishex] Codex binary not found: %s\n' "$codex_bin" >&2
            return 127
        end
    else if not type -q -- "$codex_bin"
        printf '\n[fishex] Codex binary not found in PATH: %s\n' "$codex_bin" >&2
        return 127
    end

    set -l output_file (mktemp -t fishex)
    or begin
        printf '\n[fishex] Failed to allocate a temporary output file.\n' >&2
        return 1
    end

    set -l error_file (mktemp -t fishex)
    or begin
        rm -f -- "$output_file"
        printf '\n[fishex] Failed to allocate a temporary error file.\n' >&2
        return 1
    end

    set -l prompt (__fishex_build_prompt "$current_command" "$instruction")
    set -l codex_args exec --skip-git-repo-check --ephemeral --sandbox read-only --color never -C "$PWD" -o "$output_file"

    if set -q FISHEX_MODEL
        and test -n "$FISHEX_MODEL"
        set selected_model $FISHEX_MODEL
    else if not set -q FISHEX_PREFER_SPARK
        or test "$FISHEX_PREFER_SPARK" = 1
        if __fishex_spark_available
            set selected_model gpt-5.3-codex-spark
        end
    end

    if test -n "$selected_model"
        set codex_args $codex_args -m "$selected_model"
    end

    if set -q FISHEX_MODEL_REASONING_EFFORT
        and test -n "$FISHEX_MODEL_REASONING_EFFORT"
        set selected_effort $FISHEX_MODEL_REASONING_EFFORT
    else if test "$selected_model" = gpt-5.3-codex-spark
        set selected_effort low
    end

    if test -n "$selected_effort"
        set codex_args $codex_args -c "model_reasoning_effort=\"$selected_effort\""
    end

    if set -q FISHEX_CODEX_ARGS
        set codex_args $codex_args $FISHEX_CODEX_ARGS
    end

    command "$codex_bin" $codex_args "$prompt" >/dev/null 2>"$error_file"
    set -l exit_code $status

    if test $exit_code -ne 0
        set -l error_text (string trim -- (cat "$error_file"))
        if test -z "$error_text"
            set error_text "Codex exited with status $exit_code."
        end

        rm -f -- "$output_file" "$error_file"
        printf '\n[fishex] %s\n' "$error_text" >&2
        return $exit_code
    end

    set -l rewritten (string trim -- (cat "$output_file"))
    rm -f -- "$output_file" "$error_file"

    if test -z "$rewritten"
        printf '\n[fishex] Codex returned an empty response.\n' >&2
        return 1
    end

    __fishex_strip_code_fences "$rewritten"
end
