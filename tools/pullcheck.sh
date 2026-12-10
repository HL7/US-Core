#!/bin/bash
# exit when any command fails
set -e

# This script lives in tools/ but the paths below are relative to the IG root,
# so run from there whatever directory it was invoked from.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 1

echo ""
echo "=========================================================================="
echo "=== check which files changes and the status code in remote master before pulling ============"
echo ""
echo "======== Status Codes =============="
echo "====  modify="M"      # Modified  ===="
echo "====  add="A"         # Added     ===="
echo "====  delete="D"      # Deleted   ===="
echo "====  rename="R"      # Renamed   ===="
echo "====  copy="C"        # Copied   ===="
echo "====  unmerged="U"    # Unmerged (conflict)  ===="
echo "====  typechange="T"  # Type changed (file ↔ symlink)  ===="
echo ""
echo " === Alert when an input/resources/*.json file was edited directly ======="
echo " =========== and the corresponding YAML source file not updated ========= "
echo "=========================================================================="
echo ""

git fetch
# Compare against THIS branch's upstream, not origin/HEAD. A bare "origin"
# resolves to refs/remotes/origin/HEAD (normally origin/master), so on any
# other branch the old form diffed the branch against master and listed every
# commit made on master since the fork point.
upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)
if [ -z "$upstream" ]; then
  echo "!!  no upstream configured for $(git rev-parse --abbrev-ref HEAD) - nothing to compare"
  exit 1
fi
echo "=== branch $(git rev-parse --abbrev-ref HEAD)  vs  upstream $upstream ==="
echo ""
changed_files=$(git diff --name-status "...$upstream")
# changed_files=$(git diff-tree -r --name-only --no-commit-id ORIG_HEAD HEAD)
# Git status codes
statuses="M A D R C U T"
for file in $changed_files; do  #The unquoted $changed_files triggers word splitting,
  if [[ " $statuses " =~ " $file " ]]; then
    status_code=$file
  elif [[ $file == input/resources/*.json ]]; then
      # YAML sources live in a sibling dir with a .yml extension, e.g.
      # input/resources/foo.json <-> input/resources-yaml/foo.yml. The old
      # pattern looked for input/resources/foo.yaml and anchored at "^", which
      # can never match a "M<TAB>path" --name-status line, so this always fired.
      yaml_file="input/resources-yaml/$(basename "${file%.json}").yml"
      if ! echo "$changed_files" | grep -qF "$yaml_file"; then
          echo ""
          echo "⚠️  $file was edited directly! (status code = $status_code)"
          echo "    ℹ️  to reconcile with the YAML file pull and overwrite the YAML in resources-yaml"
          echo ""
      fi
  else echo "ℹ️  changed file = $file (status code = $status_code)"
  fi
done


echo "================================================================="
echo "=== hit 'y' to pull ===="
echo "=== else any other key to abort ==="
echo "================================================================="

read var1

echo "================================================================="
echo "==================== you typed '$var1' ============================"
echo "================================================================="

if [ $var1 == "y" ]; then
  git pull
fi



