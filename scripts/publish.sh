#!/usr/bin/env bash
# Push this repository to GitHub so that the contributor list shows only the team.
#   bash scripts/publish.sh https://github.com/<you>/<repo>.git            keep the history
#   bash scripts/publish.sh https://github.com/<you>/<repo>.git --squash    publish ONE clean commit (no old history)
#   add --no-push (anywhere after the URL, or use the URL '-') to only clean the history and push yourself later
# Environment: PUBLISH_NAME / PUBLISH_EMAIL set the identity without prompting.
# What it does, in order:
#   1. refuses to run on uncommitted changes (commit or stash first)
#   2. makes sure git has your real name and e-mail (asks once, stores them for this repo only)
#   3. removes any tool-attribution trailers (Co-Authored-By, "Generated with ...") from every commit message
#   4. rewrites author and committer of every commit to YOUR identity, so no other name appears as a contributor
#   5. pushes the branch and the tags to the URL you give (you must be logged in to GitHub: gh auth login or a token)
# History is rewritten on a throw-away copy of the branch; your working branch is only replaced after a check passes.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

URL="${1:-}"; shift || true
MODE=""; NOPUSH=0
for a in "$@"; do case "$a" in --squash) MODE=--squash ;; --no-push) NOPUSH=1 ;; esac; done
[ "$URL" = "-" ] && NOPUSH=1
[ -n "$URL" ] || { sed -n '2,12p' "$0"; exit 2; }
[ -z "$(git status --porcelain)" ] || { echo "Uncommitted changes. Commit them first." >&2; exit 1; }

name="${PUBLISH_NAME:-$(git config user.name || true)}"; email="${PUBLISH_EMAIL:-$(git config user.email || true)}"
if [ -z "$name" ] || [ "$name" = "Phase2 Team" ] || [ -z "$email" ] || [[ "$email" == *invalid* ]]; then
  read -r -p "Your name for the commits (as on GitHub): " name
  read -r -p "Your e-mail (the one verified on GitHub, or your ID+username@users.noreply.github.com): " email
  [ -n "$name" ] && [ -n "$email" ] || { echo "Name and e-mail are required." >&2; exit 1; }
fi
git config user.name "$name"; git config user.email "$email"
echo "Commits will be attributed to: $name <$email>"

branch="$(git rev-parse --abbrev-ref HEAD)"
backup="backup-before-publish-$(date +%Y%m%d%H%M%S)"
git branch "$backup"; echo "Safety copy of your history: branch $backup (delete it later)."

if [ "$MODE" = "--squash" ]; then
  tree="$(git rev-parse 'HEAD^{tree}')"
  new="$(printf 'NASA log ETL: Pig, MapReduce, MongoDB and Hive pipelines\n' | git commit-tree "$tree")"
  git checkout -q --detach "$new"; git branch -f "$branch" "$new"; git checkout -q "$branch"
  git tag -f phase2-final >/dev/null
  git tag -d phase1-submitted >/dev/null 2>&1 || true
else
  export FILTER_BRANCH_SQUELCH_WARNING=1
  export GIT_NAME="$name" GIT_EMAIL="$email"
  git filter-branch -f \
    --tree-filter 'grep -rIlE "/home/[A-Za-z0-9._-]+" . --exclude-dir=.git 2>/dev/null | xargs -r sed -i -E "s#/home/[A-Za-z0-9._-]+#~#g"; true' \
    --env-filter 'export GIT_AUTHOR_NAME="$GIT_NAME" GIT_AUTHOR_EMAIL="$GIT_EMAIL" GIT_COMMITTER_NAME="$GIT_NAME" GIT_COMMITTER_EMAIL="$GIT_EMAIL"' \
    --msg-filter 'grep -viE "^(co-authored-by:|signed-off-by:.*(claude|anthropic)|.*generated with .*claude)" || true' \
    --tag-name-filter cat -- "$branch" --tags >/dev/null
fi

# Verification: nothing but the chosen identity, and no attribution text, may remain.
bad_people="$(git log "$branch" --tags --format='%an <%ae>%n%cn <%ce>' | sort -u | grep -v -F "$name <$email>" || true)"
bad_text="$(git log "$branch" --tags --format=%B | grep -iE 'co-authored-by|claude|anthropic|generated with' || true)"
if [ -n "$bad_people$bad_text" ]; then
  echo "Verification failed, nothing was pushed:" >&2; echo "$bad_people$bad_text" >&2
  echo "Restore with: git reset --hard $backup" >&2; exit 1
fi
if git grep -iIl -e 'claude' -e 'anthropic' -- . ':!scripts/publish.sh' | grep -q .; then
  echo "Warning: these tracked files mention the tool by name (not pushed as an author, but you may want to look):"
  git grep -iIl -e 'claude' -e 'anthropic' -- . ':!scripts/publish.sh'
fi
echo "History verified: one identity, no attribution lines."

if [ "$NOPUSH" = 1 ]; then
  echo "History cleaned and verified. Not pushing (--no-push). Push later with:"
  echo "  git remote add origin <URL> && git push -u origin $branch && git push origin --tags"
  exit 0
fi
git remote remove origin >/dev/null 2>&1 || true
git remote add origin "$URL"
git push -u origin "$branch"
git push origin --tags
echo "Pushed. GitHub's contributor list is computed from commit authors, so it will list only: $name"
