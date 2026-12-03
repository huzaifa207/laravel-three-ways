#!/usr/bin/env bash
# Benchmarks ONE running target. Start the server first, then:
#   ./bench/run.sh php-fpm-nojit
#
# Warms up, then three 30s runs per route, median taken at write-up time.
# Every run is saved raw — that is the evidence, so nothing is summarised away.
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:-}"
[ -n "$target" ] || { echo "usage: $0 <target>   (see bench/targets.env)"; exit 1; }

port="$(grep -E "^${target}=" bench/targets.env | head -1 | cut -d= -f2 | awk '{print $1}')"
[ -n "$port" ] || { echo "unknown target '$target'"; exit 1; }

base="http://127.0.0.1:${port}"
curl -sfo /dev/null --max-time 3 "${base}/ping" \
  || { echo "nothing answering on ${base}/ping — start the server first"; exit 1; }

# "METHOD PATH" — /validate is the only POST
routes=("GET /ping" "GET /json" "POST /validate" "GET /db/1")
conc=20   # 4 physical cores; higher measures oha competing with the server
dur=30s

mkdir -p results/raw
echo "target=$target port=$port concurrency=$conc duration=$dur"

for r in "${routes[@]}"; do
  method="${r%% *}"; path="${r#* }"
  slug="$(echo "$path" | sed 's|^/||; s|/|-|g')"
  args=(-z "$dur" -c "$conc" --no-tui)
  [ "$method" = POST ] && args+=(-m POST -H 'Content-Type: application/json' -d '{"name":"bench","email":"a@b.co"}')

  printf '  %-6s %-10s warmup' "$method" "$path"
  oha -z 10s -c "$conc" --no-tui "${args[@]: -0}" "${base}${path}" >/dev/null 2>&1 || true

  for n in 1 2 3; do
    f="results/raw/${target}__${slug}__run${n}.txt"
    oha "${args[@]}" "${base}${path}" > "$f" 2>&1
    printf ' run%s' "$n"
  done

  rps="$(grep -m1 'Requests/sec' "results/raw/${target}__${slug}__run3.txt" | awk '{print $2}')"
  printf '  → last run %s req/s\n' "${rps:-?}"
done

echo "raw output in results/raw/"
