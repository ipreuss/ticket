# Changelog

## [Unreleased]

### Fixed
- `update`, `status`, `start`, `close`, `reopen`, `dep`, `undep`, `link` and `unlink` write only the frontmatter. Previously they replaced the first matching line anywhere in the file, so a line such as `reason: …` in the body could swallow the value while the command reported success. They also read the current `deps`/`links` only from the frontmatter, even when the body contains a `---` line.
- `dep`, `undep` and `link` treat a missing or empty `deps:`/`links:` line as an empty list. `dep` on such a ticket used to end without a message or to report success without writing.
- `ready`, `blocked`, `closed`, `show`, `dep tree` and `dep cycle` stop at the end of the frontmatter. Previously a `---` line in the body reopened it, so a body line such as `status: closed` could hide an open ticket.
- `closed` no longer ends with exit code 141 when there are many tickets (then without output) or many matches. A `--limit` that is not a number is an error with exit code 1.
- `dep`, `undep`, `link` and `unlink` compare whole list entries. Previously an ID that is part of another one counted as present: `undep a x-1` turned `[x-12]` into `[2]`, and `dep a x-1` reported that the dependency already exists.
- `update` refuses a value with more than one JSON document (`["a"] ["b"]`). Previously it wrote two lines.
- No temporary file stays behind after a refusal, an error or an interrupted command.
- `update_yaml_field` now works on macOS/BSD (awk instead of GNU-specific sed for field insertion)
- `update` command for non-iterated freeform array fields (e.g. `release_notes`) no longer rejects values whose items contain commas. Storage uses structural quoting via `jq @json`, which roundtrips losslessly as valid YAML 1.2 flow sequences (also valid JSON arrays). `tk query` returns the values verbatim.
- `update_yaml_field` now uses `ENVIRON` instead of `awk -v` for the value, preserving JSON escape sequences (`\"`, `\\`, `\n`) byte-exact. Previously, `awk -v` would unescape those sequences and corrupt stored YAML when arrays contained quoted strings.

### Changed
- `update` reads every field back from disk and reports success only if the values match. It validates all arguments before it writes and changes the file in one step, so a failed call no longer leaves some of the fields set.
- `update <id> --field=` removes the field. Previously it left an empty line.
- `update` refuses values that start with a space or contain a line break.
- All commands that write the frontmatter refuse a ticket, without changing any file, if it has no valid frontmatter or is a symlink, or if the field is duplicated, multi-line (below it a line that is neither blank, nor a new `key:`, nor a `#` comment at the start of the line) or written with a space before the colon. `dep`, `undep`, `link` and `unlink` also refuse a current value that is not a list in brackets.
- Files with CRLF line endings are converted to LF when their frontmatter is written, with a note on stderr.
- `link` adds new IDs in argument order.
- `ready` and `blocked` sort faster (same order).
- `update` command now emits valid YAML flow sequences with JSON-escaped values (via `jq @json`). Previously the output was bare CSV with no quoting, which lost value boundaries when items contained commas.
- `update` command now requires `jq` for JSON-array values (`--field='[…]'`). Previously, `jq` absence triggered a regex-based fallback that accepted commas-in-items inconsistently. The fail-fast error directs users to install `jq`. Scalar updates are unaffected.
- `ticket-query` now detects the new quoted form (`["bug", "urgent"]`) and emits it verbatim as already-valid JSON. Legacy unquoted `tickets/*.md` (`[bug, urgent]`) keep working via the existing comma-split branch — no migration required.
- Tag/deps/links readers in `cmd_ready`, `cmd_closed`, `cmd_blocked`, `cmd_show`, `cmd_dep_tree`, `cmd_dep_cycle`, and `plugins/ticket-ls` now widen the gsub character class from `[\[\] ]` to `[\[\] "]`, accepting both quoted and unquoted inline arrays.
- `update` command continues to reject comma-in-item for `tags` specifically (reader limitation: `tk ls -T`, `cmd_ready`, `cmd_blocked`, `cmd_show` split tag values on comma). The new error message names the reader limitation explicitly. Other freeform array fields are unaffected.
- Extracted `edit`, `ls`, `query`, and `migrate-beads` commands to plugins (ticket-extras)

### Added
- `update` command for non-interactive YAML field updates (`tk update <id> --field=value`)
- JSON array syntax support in update command (requires jq): `--tags='["a", "b"]'`
- Plugin system: executables named `tk-<cmd>` or `ticket-<cmd>` in PATH are invoked automatically
- `super` command to bypass plugins and run built-in commands directly
- `TICKETS_DIR` and `TK_SCRIPT` environment variables exported for plugins
- `help` command lists installed plugins with descriptions
- Plugin metadata: `# tk-plugin:` comment for scripts, `--tk-describe` flag for binaries
- Multi-package distribution: `ticket-core`, `ticket-extras`, and individual plugin packages
- CI scripts for publishing to Homebrew tap and AUR

### Plugins
- ticket-ls 1.0.1: Fixed reading of field-like lines after a `---` line in the body
- ticket-query 1.0.1: Fixed reading of field-like lines after a `---` line in the body
- ticket-edit 1.0.0: Open ticket in $EDITOR (extracted from core)
- ticket-ls 1.0.0: List tickets with optional filters (extracted from core); `ticket-list` symlink for alias
- ticket-query 1.0.0: Output tickets as JSON, optionally filtered with jq (extracted from core)
- ticket-migrate-beads 1.0.0: Import tickets from .beads/issues.jsonl (extracted from core)

## [0.3.2] - 2026-02-03

### Fixed
- Ticket ID lookup now trims leading/trailing whitespace (fixes issue with AI agents passing extra spaces)

## [0.3.1] - 2026-01-28

### Added
- `list` command alias for `ls`
- `TICKET_PAGER` environment variable for `show` command (only when stdout is a TTY; falls back to `PAGER`)

### Changed
- Walk parent directories to find `.tickets/` directory, enabling commands from any subdirectory
- Ticket ID suffix now uses full alphanumeric (a-z0-9) instead of hex for increased entropy

### Fixed
- `dep` command now resolves partial IDs for the dependency argument
- `undep` command now resolves partial IDs and validates dependency exists
- `unlink` command now resolves partial IDs for both arguments
- `create --parent` now validates and resolves parent ticket ID
- `generate_id` now uses 3-char prefix for single-segment directory names (e.g., "plan" → "pla" instead of "p")

## [0.3.0] - 2026-01-18

### Added
- Support `TICKETS_DIR` environment variable for custom tickets directory location
- `dep cycle` command to detect dependency cycles in open tickets
- `add-note` command for appending timestamped notes to tickets
- `-a, --assignee` filter flag for `ls`, `ready`, `blocked`, and `closed` commands
- `--tags` flag for `create` command to add comma-separated tags
- `-T, --tag` filter flag for `ls`, `ready`, `blocked`, and `closed` commands

## [0.2.0] - 2026-01-04

### Added
- `--parent` flag for `create` command to set parent ticket
- `link`/`unlink` commands for symmetric ticket relationships
- `show` command displays parent title and linked tickets
- `migrate-beads` now imports parent-child and related dependencies

## [0.1.1] - 2026-01-02

### Fixed
- `edit` command no longer hangs when run in non-TTY environments

## [0.1.0] - 2026-01-02

Initial release.
