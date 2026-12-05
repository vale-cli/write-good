#!/bin/sh
#
# Two checks. The fixtures named below are linted and compared to golden
# files, which needs nothing but Vale. Then, when the scripts' dependencies
# are installed, the original write-good is run over the fixtures it agrees
# with and has to match the style finding for finding.
#
# `./test.sh -u` rewrites the golden files instead of comparing.
set -eu

# One sort order on every machine.
export LC_ALL=C

update=0
[ "${1:-}" = "-u" ] && update=1
status=0

root=$(cd "$(dirname "$0")" && pwd)
vale=${VALE:-vale}
mkdir -p "$root/testdata"

# Alerts that share a line and column come back in whatever order the checks
# ran. Sorting compares the set.
for name in edges.md wrapped.md; do
	golden=$root/testdata/$name.txt
	got=$(cd "$root/fixtures/golden" && "$vale" --output=line --no-global "../$name" 2>&1 | sort -t: -k2,2n -k3,3n -k4,4 || true)

	if [ "$update" -eq 1 ]; then
		printf '%s\n' "$got" > "$golden"
		echo "$name.txt rewritten"
	elif [ "$got" != "$(cat "$golden" 2>/dev/null)" ]; then
		echo "FAIL $name"
		printf '%s\n' "$got" | diff -u "$golden" - || true
		status=1
	else
		echo "ok   $name ($(printf '%s' "$got" | grep -c . || true) alerts)"
	fi
done

if [ -d "$root/script/node_modules" ]; then
	(cd "$root/script" && VALE="$vale" node compare.mjs ../fixtures/edges.md ../fixtures/phrases.md) || status=1
else
	echo "skip comparison with write-good: run 'npm install' in script/"
fi

exit $status
