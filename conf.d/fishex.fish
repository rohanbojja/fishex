status is-interactive; or return

set -q FISHEX_ENABLE; or set -g FISHEX_ENABLE 1
set -q FISHEX_BIND_ENTER; or set -g FISHEX_BIND_ENTER 1
set -q FISHEX_AUTO_EXECUTE; or set -g FISHEX_AUTO_EXECUTE 0
set -q FISHEX_ECHO_REWRITE; or set -g FISHEX_ECHO_REWRITE 1
set -q FISHEX_CODEX_BIN; or set -g FISHEX_CODEX_BIN codex
set -q FISHEX_PREFER_SPARK; or set -g FISHEX_PREFER_SPARK 1

if test "$FISHEX_ENABLE" = 1
    and test "$FISHEX_BIND_ENTER" = 1
    bind --user enter __fishex_accept_line
end
