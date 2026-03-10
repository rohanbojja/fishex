# fishex

`fishex` is a small fish plugin that treats `# ...` comments as Codex rewrite instructions.

It lets you write intent in the command line, have Codex turn that intent into a shell command, and then either:

- leave the rewritten command in the buffer for review, or
- run it immediately if you opt into auto-execute.

Default behavior is conservative: rewrite only, no auto-run.

Model selection is opinionated too: if the local Codex model cache says `gpt-5.3-codex-spark` is available, `fishex` prefers it and uses `low` reasoning effort unless you override that explicitly.

## What it looks like

Type this in fish:

```fish
# remove node modules
```

Press Enter, and the buffer is rewritten to something like:

```fish
rm -rf node_modules
```

Type this:

```fish
echo "ping" # do pong instead
```

Press Enter, and the buffer becomes:

```fish
echo "pong"
```

Because `FISHEX_AUTO_EXECUTE=0` by default, that rewritten command stays in the prompt until you choose to run it.

## Behavior

`fishex` binds Enter in interactive fish sessions and intercepts the current command line.

It behaves like this:

- No trailing instruction comment: Enter behaves normally and fish executes the current command.
- `# instruction`: Codex generates a command from scratch.
- `existing command # instruction`: Codex minimally rewrites the existing command.
- `#` inside single or double quotes is ignored.
- Empty comments are ignored.

Examples:

```fish
# show the 10 largest files here
git status # only show staged files
docker ps # format as a table with just id image status
cat package.json # pretty print with jq
```

## Requirements

- `fish` 4.x
- `codex` CLI installed
- Codex CLI already authenticated

Quick check:

```fish
fish --version
codex --version
codex login status
```

## Installation

### Fisher

If you use Fisher, install directly from the local path:

```fish
fisher install /Users/rohan/repos/fishex
```

If this repo later lives on GitHub, you can install it from that repo instead.

### Manual install

Copy the plugin directories into your fish config:

```fish
cp -R /Users/rohan/repos/fishex/conf.d ~/.config/fish/
cp -R /Users/rohan/repos/fishex/functions ~/.config/fish/
```

Then start a new fish session, or source the files manually.

## Quick start

After installation, open a new fish shell and try:

```fish
# list the biggest files here
```

Press Enter.

You should see:

- a short `[fishex] rewriting...` status message
- the rewritten command placed into your prompt

Then press Enter again to run it.

If you prefer a one-shot flow, enable auto-run:

```fish
set -g FISHEX_AUTO_EXECUTE 1
```

## Manual rewrite command

The plugin also exposes a helper command:

```fish
fishex-rewrite '# remove node modules'
fishex-rewrite 'echo "ping" # do pong instead'
fishex-rewrite 'find all .ts files modified today'
```

Behavior:

- If the input contains a valid trailing `# ...` instruction, it uses that split.
- If the input does not contain `#`, the whole input is treated as a from-scratch instruction.
- The rewritten command is printed to stdout.

This is useful for testing, scripting, and debugging without rebinding Enter.

## Configuration

These variables control runtime behavior.

Shipped defaults:

```fish
set -g FISHEX_ENABLE 1
set -g FISHEX_BIND_ENTER 1
set -g FISHEX_AUTO_EXECUTE 0
set -g FISHEX_ECHO_REWRITE 1
set -g FISHEX_CODEX_BIN codex
set -g FISHEX_PREFER_SPARK 1
```

Optional overrides:

```fish
set -g FISHEX_MODEL gpt-5.4
set -g FISHEX_MODEL_REASONING_EFFORT medium
set -g FISHEX_CODEX_ARGS --profile my-profile
```

### `FISHEX_ENABLE`

- Default: `1`
- Turns the plugin on or off globally.

Set it off:

```fish
set -g FISHEX_ENABLE 0
```

### `FISHEX_BIND_ENTER`

- Default: `1`
- Controls whether the plugin binds Enter automatically.

Set this to `0` if you want the helper functions available but do not want Enter rebound:

```fish
set -g FISHEX_BIND_ENTER 0
```

### `FISHEX_AUTO_EXECUTE`

- Default: `0`
- When `0`, `fishex` rewrites the command and leaves it in the buffer.
- When `1`, `fishex` rewrites the command and immediately runs it.

Enable auto-run:

```fish
set -g FISHEX_AUTO_EXECUTE 1
```

### `FISHEX_ECHO_REWRITE`

- Default: `1`
- When enabled, prints the rewritten command to stderr before leaving it in the buffer or executing it.

Disable the extra echo:

```fish
set -g FISHEX_ECHO_REWRITE 0
```

### `FISHEX_CODEX_BIN`

- Default: `codex`
- Path or executable name for the Codex CLI.

Example:

```fish
set -g FISHEX_CODEX_BIN /opt/homebrew/bin/codex
```

### `FISHEX_PREFER_SPARK`

- Default: `1`
- When enabled, `fishex` checks `~/.codex/models_cache.json` and prefers `gpt-5.3-codex-spark` if it appears there.
- If spark is selected this way, `fishex` also defaults the reasoning effort to `low`.
- Explicit `FISHEX_MODEL` wins over this preference.

Disable the preference:

```fish
set -g FISHEX_PREFER_SPARK 0
```

### `FISHEX_MODEL`

- Optional
- If set, passed through as `codex exec -m ...`.
- This overrides the automatic spark preference.

Example:

```fish
set -g FISHEX_MODEL gpt-5.4
```

Selection order:

- If `FISHEX_MODEL` is set, `fishex` uses it.
- Otherwise, if `FISHEX_PREFER_SPARK=1` and local Codex metadata says spark is available, `fishex` uses `gpt-5.3-codex-spark`.
- Otherwise, `fishex` lets the Codex CLI use its normal configured default model.

### `FISHEX_MODEL_REASONING_EFFORT`

- Optional
- If set, passed through as `-c model_reasoning_effort="..."`.
- If left unset and spark is selected, `fishex` defaults it to `low`.

Example:

```fish
set -g FISHEX_MODEL_REASONING_EFFORT medium
```

### `FISHEX_CODEX_ARGS`

- Optional
- Extra arguments appended to the `codex exec` invocation.

Example:

```fish
set -g FISHEX_CODEX_ARGS --profile fast
```

Use this sparingly. Bad flags here can break the rewrite flow.

## How Codex is called

`fishex` invokes Codex roughly like this:

```text
codex exec --skip-git-repo-check --ephemeral --sandbox read-only --color never -C "$PWD"
```

Important details:

- `--ephemeral` avoids persisting an ongoing session.
- `--sandbox read-only` is enough because the plugin only needs text output, not tool execution.
- The current working directory is passed through so Codex can tailor commands to where you are.
- If spark is available in the local Codex model cache, `fishex` prefers `gpt-5.3-codex-spark` with `model_reasoning_effort="low"`.
- `fishex` asks Codex to return exactly one fish command and strips common markdown wrappers if they appear anyway.

## Safety model

By default, `fishex` does not execute the rewritten command automatically.

That means the normal path is:

1. You type an instruction.
2. Codex rewrites it.
3. You inspect the result.
4. You decide whether to run it.

If you enable `FISHEX_AUTO_EXECUTE=1`, you are trusting Codex to generate a safe command for immediate execution. That is convenient, but it is a meaningfully higher-risk mode, especially for destructive file operations.

Practical advice:

- Keep auto-execute off unless you really want the faster workflow.
- Review commands that delete files, move directories, or invoke remote tools.
- Prefer explicit instructions over vague ones.

## Key binding notes

This plugin binds:

```fish
bind --user enter __fishex_accept_line
```

If your own `fish_user_key_bindings` or another plugin rebinds Enter after `fishex` loads, `fishex` may stop intercepting the command line.

If that happens, add this to your bindings:

```fish
bind enter __fishex_accept_line
```

Or disable automatic binding and wire it up yourself:

```fish
set -g FISHEX_BIND_ENTER 0
```

## Troubleshooting

### `fishex` does nothing on Enter

Check:

- you are in an interactive fish shell
- the plugin files are installed in the right place
- `FISHEX_ENABLE` is not `0`
- another plugin did not override the Enter binding later

Useful checks:

```fish
bind | grep __fishex_accept_line
functions __fishex_accept_line
```

### `Codex binary not found`

Either `codex` is not on your `PATH`, or `FISHEX_CODEX_BIN` points to a bad path.

Check:

```fish
which codex
set -S FISHEX_CODEX_BIN
```

### Codex runs but no rewrite appears

Try the manual helper first:

```fish
fishex-rewrite '# list files'
```

If that fails, the plugin will usually print the Codex error message directly.

Common causes:

- Codex CLI not logged in
- network restrictions
- bad extra flags in `FISHEX_CODEX_ARGS`

Check:

```fish
codex login status
```

### The rewritten command looks noisy or verbose

That is mostly prompt quality. Use more specific comments:

- Better: `# remove only node_modules in this directory`
- Worse: `# clean things up`

## Limitations

- This is line-oriented. It only looks for a trailing instruction comment in the current buffer.
- It does not parse full fish syntax perfectly; it handles the common case of quoted `#` correctly.
- It expects Codex to return one command, not an explanation.
- Multi-line shell programs are not a primary target for this workflow.

## Development

Repo layout:

```text
conf.d/fishex.fish
functions/__fishex_accept_line.fish
functions/__fishex_build_prompt.fish
functions/__fishex_extract_directive.fish
functions/__fishex_rewrite_command.fish
functions/__fishex_strip_code_fences.fish
functions/fishex-rewrite.fish
```

Sanity check the fish code:

```fish
fish -n conf.d/fishex.fish functions/*.fish
```

Manual smoke tests:

```fish
fishex-rewrite '# remove node modules'
fishex-rewrite 'echo "ping" # do pong instead'
fish -c 'set fish_function_path /Users/rohan/repos/fishex/functions $fish_function_path; __fishex_extract_directive "echo \"#\" # keep quoted hash"'
```

## Current defaults

The shipped defaults are:

```fish
set -g FISHEX_ENABLE 1
set -g FISHEX_BIND_ENTER 1
set -g FISHEX_AUTO_EXECUTE 0
set -g FISHEX_ECHO_REWRITE 1
set -g FISHEX_CODEX_BIN codex
set -g FISHEX_PREFER_SPARK 1
```

With those defaults, `fishex` will prefer `gpt-5.3-codex-spark` at `low` effort when it is present in `~/.codex/models_cache.json`. If not, it falls back to whatever model your Codex CLI would normally use.
