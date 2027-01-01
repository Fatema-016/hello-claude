#!/bin/sh
# SessionStart reminder for task-observer, adapted from its references/environments.md.
winpath() { (cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; }); }  # not cygpath: Anaconda ships one that returns wrong paths
root=$(winpath "$CLAUDE_PROJECT_DIR")
d="$root/skill-observations"
# Newest installed version, so a plugin update does not break the path.
s=$(ls -d "$HOME"/.claude/plugins/cache/one-skill-to-rule-them-all/task-observer/*/skills/task-observer 2>/dev/null | sort -V | tail -n 1)
s=$(winpath "$s")
emit() {
  msg=$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\000-\037')
  printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$msg"
}
if [ ! -f "$s/SKILL.md" ] || [ ! -f "$s/scripts/new-observation.sh" ]; then
  emit "task-observer is NOT INSTALLED (SKILL.md or scripts/ missing): tell the user in your first reply and offer to install it. Do not invoke it."
  exit 0
fi
open=$(find "$d/observation-log" -maxdepth 1 -name '*.md' ! -empty -exec awk '
  function out() { print (st ~ /^(actioned|declined|superseded|parked)$/ ? "x" : "o") }
  FNR==1 { if (NR>1) out(); st=""; fm=0; sub(/^\357\273\277/, "") }
  { sub(/\r$/, "") }
  /^---[[:space:]]*$/ { fm++; next }
  fm==1 && /^status:/ { st=$2; gsub(/["\047]/, "", st) }
  END { if (NR>0) out() }' {} + 2>/dev/null | grep -c o)
last=$(tr -d '\r' 2>/dev/null < "$d/last-review-date.txt"); last=${last:-never}
msg="Make the first tool call of this session one batched call that lists the task-observer workspace ($root), invokes the task-observer skill and runs bash \"$s/scripts/skill-load.sh\" \"$root\" task-observer; then run its Session Start Protocol. Observation files are created only by scripts/new-observation.sh in the skill directory, never by copying a header. $open open observations in $d; last review: $last."
if [ "$open" -gt 0 ]; then
  cutoff=$(date -d '7 days ago' +%F)
  if [ "$last" = never ] || [ "$(printf '%s\n%s\n' "$last" "$cutoff" | sort | head -n 1)" = "$last" ]; then
    msg="$msg Offer the review."
  fi
fi
emit "$msg"
