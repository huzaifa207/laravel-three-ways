# Laravel in three languages

Laravel Rust shipped on 1 December 2026, Laravel Go the day after. One framework design, three
languages, one author — and two performance claims that don't quite line up.

| Claim | Source |
|---|---|
| Laravel Rust is **~18× faster** than Laravel PHP (1,774 vs 97 req/s) | Laravel's Rust announcement |
| Laravel Go is **~10× faster** than Laravel PHP | Laravel's Go announcement |
| Go gives up **"barely"** any top-end speed against Rust | Taylor Otwell |

Ten and eighteen are not "barely" apart. The most likely explanation is that the two figures were
never meant to be compared — different apps, different days. This repo makes them comparable: one
machine, one afternoon, one set of routes.

There's a second question underneath. **97 req/s is very low for PHP.** Properly configured PHP-FPM
beats that on worse hardware, which suggests the PHP side was the dev server, or had OPcache off, or
skipped `artisan optimize`. So "Laravel PHP" is tested four ways, not one.

This is not an attempt to debunk anything. It's an attempt to find out what the numbers measure.

## The six targets

| # | Target | Why it's here |
|---|---|---|
| 1 | PHP, `artisan serve` | The naive setup. Should land near 97 if that's what was measured. |
| 2a | PHP, FPM, JIT off | A normal production deploy. |
| 2b | PHP, FPM, JIT tracing | PHP ships with `opcache.jit=disable`. Did that matter? |
| 3 | PHP, Octane + FrankenPHP | What a performance-conscious Laravel shop actually runs. |
| 4 | Laravel Rust, `--release` | |
| 5 | Laravel Go, `go build` | |

Targets 1–3 are **the same application** under different runtimes. If they were separate apps, any
difference between them could be the app rather than the runtime — and that comparison is the most
interesting thing here.

## The routes

Identical semantics in all three languages. Deliberately trivial: this isolates layers, it doesn't
build an app.

| Route | What it isolates |
|---|---|
| `GET /ping` | Raw framework and HTTP overhead. The most flattering case for the compiled languages. |
| `GET /json` | Serialisation. |
| `POST /validate` | The typed-validation path. |
| `GET /db/1` | One row from SQLite. **The one that matters** — most real apps are database-bound. |

Expect the gap to be widest on `/ping` and narrowest on `/db/1`. That spread is the point.

## Running it

```bash
./bench/spec.sh                  # capture machine + toolchain → results/spec.txt
# start ONE server, then:
./bench/run.sh php-fpm-nojit     # warmup + 3 × 30s per route → results/raw/
```

One target at a time, nothing else running. Ports are in `bench/targets.env`.

Concurrency is fixed at 20. The load generator shares four physical cores with the server, so
pushing higher measures contention rather than the thing being measured.

## Results

Not yet run. Raw output lands in `results/raw/`, unedited — including runs that look wrong. The
summary table goes in `results/summary.md`.

## Limitations

Stated up front rather than waiting to be told:

1. The load generator runs on the same machine as the server.
2. A 2015 quad-core i7. Absolute numbers will be low; **the ratios are the portable part**.
3. Laravel Rust and Laravel Go are both beta, days old, and will get faster.
4. SQLite, not a networked database — this compares frameworks, not database round-trips.
5. Minimal routes. That's the exact criticism being made of the original number, so it applies here too.
6. PHP 8.5, not 8.6. 8.6 shipped 19 November but has no Homebrew bottle for this OS, and its
   changes aren't hot-path.

## Licence

MIT.
