#!/bin/bash
# SessionStart-хук для облачных сессий Claude Code: ставит Flutter из .fvmrc,
# шим `fvm` и зависимости workspace, чтобы работали `melos run analyze` и тесты.
# Локально ничего не делает — там FVM ставится по docs/install.md.
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

FLUTTER_VERSION="$(sed -n 's/.*"flutter"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .fvmrc)"
SDK_DIR="$HOME/fvm/versions/$FLUTTER_VERSION"
RELEASES_URL="https://storage.googleapis.com/flutter_infra_release/releases"

# 1. Flutter SDK. fvm.app и GitHub API закрыты прокси облака, поэтому `fvm install`
#    не работает — берём официальный архив релиза и сверяем sha256 из индекса.
if [ ! -x "$SDK_DIR/bin/flutter" ]; then
  echo "Installing Flutter $FLUTTER_VERSION..." >&2
  tmp="$(mktemp -d)"
  curl -fsSL "$RELEASES_URL/releases_linux.json" -o "$tmp/releases.json"
  read -r archive sha256 < <(python3 - "$tmp/releases.json" "$FLUTTER_VERSION" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
for r in data["releases"]:
    if r["version"] == sys.argv[2] and r["channel"] == "stable":
        print(r["archive"], r["sha256"])
        break
else:
    sys.exit(f"Flutter {sys.argv[2]} not found in releases index")
PY
)
  curl -fsSL "$RELEASES_URL/$archive" -o "$tmp/flutter.tar.xz"
  echo "$sha256  $tmp/flutter.tar.xz" | sha256sum -c - >&2
  mkdir -p "$SDK_DIR"
  tar -xJf "$tmp/flutter.tar.xz" -C "$SDK_DIR" --strip-components=1
  rm -rf "$tmp"
fi

# Архив распакован от root, а git в SDK смотрит на владельца каталога.
git config --global --get-all safe.directory | grep -qx "$SDK_DIR" \
  || git config --global --add safe.directory "$SDK_DIR"

# 2. .fvm/flutter_sdk — его ждёт melos (sdkPath) и IDE; каталог в .gitignore.
mkdir -p .fvm
ln -sfn "$SDK_DIR" .fvm/flutter_sdk

# 3. Шим `fvm`: все скрипты melos и доки зовут `fvm flutter|dart ...`.
#    Проксирует в SDK из .fvm/flutter_sdk ближайшего проекта вверх по дереву.
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/fvm" <<'SH'
#!/bin/bash
set -euo pipefail
dir="$PWD"
while [ "$dir" != "/" ] && [ ! -e "$dir/.fvm/flutter_sdk" ]; do dir="$(dirname "$dir")"; done
sdk="$dir/.fvm/flutter_sdk"
[ -e "$sdk" ] || { echo "fvm shim: .fvm/flutter_sdk not found" >&2; exit 1; }
case "${1:-}" in
  flutter|dart) cmd="$1"; shift; exec "$sdk/bin/$cmd" "$@" ;;
  install|use) exit 0 ;;
  --version|version) exec "$sdk/bin/flutter" --version ;;
  *) echo "fvm shim: supports only 'fvm flutter|dart ...'" >&2; exit 1 ;;
esac
SH
chmod +x "$HOME/.local/bin/fvm"

if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"\$HOME/.local/bin:$SDK_DIR/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
  echo 'export FLUTTER_SUPPRESS_ANALYTICS=true' >> "$CLAUDE_ENV_FILE"
fi
export PATH="$HOME/.local/bin:$SDK_DIR/bin:$PATH"

# 4. Прогрев SDK и зависимости всего pub workspace (один pubspec.lock).
flutter config --no-analytics >/dev/null 2>&1 || true
dart --disable-analytics >/dev/null 2>&1 || true
flutter --version >&2
flutter pub get >&2
