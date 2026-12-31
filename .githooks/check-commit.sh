#!/bin/sh
# Checks before a commit: the author address is a GitHub noreply address, and no local home-folder path is staged.
# .githooks/allowed-names.txt lists folder names in third-party code and placeholders that are fine.
set -eu
cd "$(git rev-parse --show-toplevel)"
PAT='((/Users|/home)/|[Cc]:[\\/]+Users[\\/]+)[A-Za-z0-9._-]+'
ALLOW=.githooks/allowed-names.txt
[ -f "$ALLOW" ] || ALLOW=/dev/null
status=0

email=$(git config user.email || true)
case "$email" in
    *@users.noreply.github.com) ;;
    *) echo "ERROR: user.email '$email' is not a GitHub noreply address." >&2; status=1 ;;
esac

added=$(git diff --cached --text --no-color -U0 | grep -a '^+' || true)
found=$(printf '%s\n' "$added" | LC_ALL=C grep -a -o -E "$PAT" | LC_ALL=C sort -u | LC_ALL=C awk -v allow="$ALLOW" '
    BEGIN { split("user username name runner public yourname", d, " "); for (i in d) ok[d[i]] = 1
            while ((getline line < allow) > 0) { sub(/\r$/, "", line); if (line !~ /^#/) ok[tolower(line)] = 1 } }
    { n = tolower($0); sub(/.*[\/\\]/, "", n); sub(/\.+$/, "", n); if (n != "" && !(n in ok)) print }' || true)
if [ -n "${HOME:-}" ] && printf '%s\n' "$added" | grep -q -a -F "$HOME"; then
    found="$found $HOME"
fi
if [ -n "$found" ]; then
    printf '%s\n' "$found" | head -30
    echo "ERROR: local home-folder paths are staged. Use a relative path, \$HOME or %USERPROFILE%." >&2
    status=1
fi
[ "$status" -eq 0 ] && echo "OK: commit checks passed"
exit "$status"
