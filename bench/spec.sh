#!/usr/bin/env bash
# Captures the machine and toolchain into results/spec.txt.
# Generated, never hand-typed — these are the details a reader checks first.
set -euo pipefail
cd "$(dirname "$0")/.."
# rustup installs here and only a login shell picks it up
[ -d "$HOME/.cargo/bin" ] && PATH="$HOME/.cargo/bin:$PATH"
out=results/spec.txt

{
  echo "Captured: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
  echo
  echo "## Machine"
  echo "CPU:    $(sysctl -n machdep.cpu.brand_string 2>/dev/null || lscpu | sed -n 's/^Model name: *//p')"
  echo "Cores:  $(sysctl -n hw.physicalcpu 2>/dev/null || nproc) physical / $(sysctl -n hw.ncpu 2>/dev/null || nproc) logical"
  echo "RAM:    $(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1073741824 )) GB"
  echo "OS:     $(sw_vers -productName 2>/dev/null) $(sw_vers -productVersion 2>/dev/null) ($(uname -m))"
  echo
  echo "## Toolchain"
  for c in php composer cargo rustc oha sqlite3; do
    printf '%-10s %s\n' "$c" "$(command -v "$c" >/dev/null && "$c" --version 2>&1 | head -1 || echo 'not installed')"
  done
  # go is the odd one out: `go version`, not `go --version`
  printf '%-10s %s\n' go "$(command -v go >/dev/null && go version || echo 'not installed')"
  printf '%-10s %s\n' php-fpm "$(php-fpm -v 2>/dev/null | head -1 || /usr/local/opt/php/sbin/php-fpm -v 2>/dev/null | head -1 || echo 'not found')"
  echo
  echo "## PHP settings that change the result"
  php -i | grep -E '^(opcache\.(enable|enable_cli|jit|jit_buffer_size|validate_timestamps|memory_consumption)|memory_limit) =>' || true
} > "$out"

echo "wrote $out"
