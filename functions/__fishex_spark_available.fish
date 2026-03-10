function __fishex_spark_available --description 'Check whether gpt-5.3-codex-spark appears in the local Codex model cache'
    set -l models_cache ~/.codex/models_cache.json
    test -f "$models_cache"; or return 1

    set -l cache_contents (string collect < "$models_cache")
    string match -rq '"slug"[[:space:]]*:[[:space:]]*"gpt-5\.3-codex-spark"' -- "$cache_contents"
end
