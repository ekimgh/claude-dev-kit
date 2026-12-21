#!/usr/bin/env bash
# Polls one GitLab MR until something needs attention, then prints ONE line and exits.
# Run from inside the MR's repo (glab fills in :fullpath from the git remote).
#   watch.sh <MR IID> [poll seconds, default 600]
# Output (one of):
#   MERGED | CLOSED | THREADS <n> | REARM | ERROR <message>
set -uo pipefail

iid="${1:?usage: watch.sh <MR IID> [poll seconds]}"
interval="${2:-600}"
settle=300          # wait until the newest unresolved comment is at least this old
max_runtime=6600    # exit with REARM before the 2h background-command limit
start=$(date +%s)
fails=0

fail() {
  fails=$((fails + 1))
  if [ "$fails" -ge 3 ]; then echo "ERROR $1 (3 times in a row)"; exit 1; fi
}

while true; do
  wait_for="$interval"
  state=$(glab mr view "$iid" --output json 2>/dev/null | jq -r '.state // empty' 2>/dev/null)

  if [ -z "$state" ]; then
    fail "could not read !$iid with glab (auth or network?)"
  else
    case "$state" in
      merged) echo "MERGED"; exit 0 ;;
      closed) echo "CLOSED"; exit 0 ;;
    esac

    # count of unresolved threads, and age in seconds of their newest non-system note
    summary=$(glab api --paginate "projects/:fullpath/merge_requests/$iid/discussions" 2>/dev/null \
      | jq -rs '
          [ add[]? | select(any(.notes[]; .resolvable == true and .resolved == false)) ] as $open
          | ([ $open[].notes[] | select(.system | not) | .created_at
               | sub("\\.[0-9]+"; "") | sub("\\+00:00$"; "Z") | fromdateiso8601 ] | max) as $newest
          | "\($open | length) \(if $newest then (now - $newest | floor) else 0 end)"
        ' 2>/dev/null)

    if [ -z "$summary" ]; then
      fail "could not read the threads on !$iid"
    else
      fails=0
      read -r count age <<<"$summary"
      if [ "$count" -gt 0 ]; then
        if [ "$age" -ge "$settle" ]; then echo "THREADS $count"; exit 0; fi
        wait_for=$((settle - age + 5))   # comments still coming in; check again soon
      fi
    fi
  fi

  if [ $(( $(date +%s) - start + wait_for )) -gt "$max_runtime" ]; then echo "REARM"; exit 0; fi
  sleep "$wait_for"
done
