#!/usr/bin/env bash
# Safety hook: runs before Claude edits a file or runs a shell command.
# Blocks (exit 2) anything that touches secrets, and hand-edits of lock files.
# Whatever is printed to stderr is shown to Claude as the reason it was blocked.

input="$(cat)"

# Pull the fields we care about out of the JSON Claude Code sends on stdin.
read_field() {
  printf '%s' "$input" | /usr/bin/python3 -c "import json,sys
d=json.load(sys.stdin).get('tool_input',{})
print(d.get('$1',''))" 2>/dev/null
}

tool="$(printf '%s' "$input" | /usr/bin/python3 -c "import json,sys; print(json.load(sys.stdin).get('tool_name',''))" 2>/dev/null)"

block() { echo "Blocked by safety hook: $1" >&2; exit 2; }

# Secrets: .env files (but not .env.example / .env.sample / .env.template), keys, credentials.
SECRET_RE='(^|[/[:space:]"'"'"'=])(\.env(\.[A-Za-z0-9_-]+)?|[^/[:space:]]*\.pem|[^/[:space:]]*\.key|id_rsa[^/[:space:]]*|id_ed25519[^/[:space:]]*|credentials(\.[a-z]+)?)([[:space:]"'"'"';|&)]|$)'
SAFE_RE='\.env\.(example|sample|template|dist)'

case "$tool" in
  Edit|Write|MultiEdit)
    path="$(read_field file_path)"
    name="$(basename "$path")"
    if printf '%s' "$name" | grep -Eq "$SAFE_RE"; then exit 0; fi
    if printf '%s' "/$name " | grep -Eq "$SECRET_RE"; then
      block "'$name' looks like a secrets file. Ask the user to edit it themselves."
    fi
    case "$name" in
      package-lock.json|yarn.lock|pnpm-lock.yaml|poetry.lock|uv.lock|Gemfile.lock|go.sum|Cargo.lock|composer.lock)
        block "don't hand-edit '$name'. Run the package manager instead." ;;
    esac
    ;;
  Bash)
    cmd="$(read_field command)"
    # Allowed: creating a .env from the project's template (used by /project-setup).
    if printf '%s' "$cmd" | grep -Eq '^[[:space:]]*cp[[:space:]]+(-n[[:space:]]+)?[^[:space:];|&]*\.env\.(example|sample|template|dist)[[:space:]]+[^[:space:];|&]*\.env[[:space:]]*$'; then
      exit 0
    fi
    stripped="$(printf '%s' "$cmd" | sed -E "s/$SAFE_RE//g")"
    if printf ' %s ' "$stripped" | grep -Eq "$SECRET_RE"; then
      block "this command touches a secrets file (.env, keys, credentials). Ask the user to do it themselves."
    fi
    ;;
esac
exit 0
