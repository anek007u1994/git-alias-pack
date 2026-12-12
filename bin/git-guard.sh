#!/usr/bin/env bash
# Pre-push guard: refuse non fast-forward updates on protected branches.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="${GIT_ALIAS_SOURCE:-$ROOT/aliases.yml}"
ZERO="0000000000000000000000000000000000000000"

protected() {
	awk '
		/^  protected_branches:/ { inside = 1; next }
		/^  [a-z_]+:/ { inside = 0 }
		inside && /^    - / { pattern = $0; sub(/^    - /, "", pattern); print pattern }
	' "$SOURCE"
}

matches() {
	local branch="$1" pattern
	while IFS= read -r pattern; do
		[ -n "$pattern" ] || continue
		case "$branch" in
			$pattern) return 0 ;;
		esac
	done < <(protected)
	return 1
}

explain() {
	local policy
	policy="$(awk '/^  force_push:/ { print $2 }' "$SOURCE")"
	printf 'guard policy: %s\n' "$policy"
	printf 'protected: %s\n' "$(protected | paste -sd ' ' -)"
}

if [ "${1:-}" = "--explain" ]; then
	explain
	exit 0
fi

status=0
while read -r local_ref local_sha remote_ref remote_sha; do
	[ -n "${remote_ref:-}" ] || continue
	branch="${remote_ref#refs/heads/}"
	if [ "$remote_sha" = "$ZERO" ]; then
		continue
	fi
	if ! matches "$branch"; then
		continue
	fi
	if git merge-base --is-ancestor "$remote_sha" "$local_sha" 2>/dev/null; then
		continue
	fi
	printf 'blocked: %s would drop commits on %s\n' "$local_ref" "$branch" >&2
	printf 'rebase and retry, or set GIT_GUARD_FORCE=1 for this push\n' >&2
	status=1
done

if [ "$status" -ne 0 ] && [ "${GIT_GUARD_FORCE:-0}" = "1" ]; then
	printf 'override accepted via GIT_GUARD_FORCE\n' >&2
	exit 0
fi
exit "$status"
