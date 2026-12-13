# git-alias-pack

A small, auditable pack of git aliases plus a pre-push guard that refuses
non fast-forward updates on protected branches. The catalog lives in
`aliases.yml`; `bin/git-aliases.sh` renders it into a plain gitconfig
fragment, so nothing is installed behind your back.

## Quick start

```sh
git clone https://github.com/anek007u1994/git-alias-pack
cd git-alias-pack
./bin/git-aliases.sh --check
./bin/git-aliases.sh --install
```

Expected output:

```text
ok: 8 aliases
wrote /home/user/.config/git/aliases.gitconfig
```

Include the fragment from your main config:

```ini
[include]
	path = ~/.config/git/aliases.gitconfig
```

## How it works

The renderer walks `aliases.yml` with `awk`, pairs each `name` with its
`command`, and emits an `[alias]` section. The generated file is a cache:
deleting it and running `--install` again reproduces it byte for byte, so
the catalog stays the only source of truth.

The guard is a separate script. Git hands it ref updates on stdin as
`<local ref> <local sha> <remote ref> <remote sha>`; the guard drops new
branches, ignores unprotected branches, and asks `git merge-base` whether
the remote tip is an ancestor of the pushed tip.

## Configuration

| Key | Default | Meaning |
| --- | --- | --- |
| `GIT_ALIAS_SOURCE` | `./aliases.yml` | catalog read by both scripts |
| `GIT_ALIAS_TARGET` | `~/.config/git/aliases.gitconfig` | render destination |
| `GIT_GUARD_FORCE` | `0` | set to `1` to accept a blocked push |

## Project layout

```text
aliases.yml             catalog and guard policy
.gitconfig              include-based entry point
bin/git-aliases.sh      renderer, installer, checker
bin/git-guard.sh        pre-push decision script
tests/test_catalog.py   catalog and script validation
```

## Development

```sh
python3 -m unittest discover -s tests
shellcheck -S error bin/*.sh
```

## Limitations

The guard inspects refs, not command lines, so it cannot distinguish
`--force` from `--force-with-lease`; both are blocked on protected
branches. Protected patterns are shell globs, not regexes. MIT licensed.
