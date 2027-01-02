set shell := ["bash", "-uc"]
set positional-arguments
default:
    just --list

# папки для собранных инструментов: компилятор с полки пишет только в готовую папку
_dirs:
    mkdir -p .cache/build/workbench

native file="soul/canonical/main.saltic" output="/tmp/saltic-native" *args: _dirs
    bootstrap/saltic "$1" "$2" 536870912 x86_64
    "$2" "${@:3}"

bootstrap-refresh source="soul/toolchains/saltic/main.saltic": _dirs
    bootstrap/saltic bootstrap/refresh.saltic .cache/build/workbench/refresh 536870912 x86_64
    .cache/build/workbench/refresh "$1"
    just bench

# Вся проверка родного хоста (решение автора 08.12.2026); чужие под QEMU (тесты rv32i, rv64, arm64,
# платформы, самосборка RV64 и ARM64) — в CI на каждый пуш, локально — SALTIC_FOREIGN=1 just global-check. В nix develop — один раз на
# всю проверку: девять входов разом портили .git/index на незакоммиченном дереве.
global-check: _dirs
    bootstrap/saltic workbench/check/global/main.saltic .cache/build/workbench/global-check 536870912 x86_64
    nix --extra-experimental-features "nix-command flakes" develop --command .cache/build/workbench/global-check

# Сервер MCP saltic_* для агента (.mcp.json): собирает lens и mcp с полки, потом
# говорит по stdio. Вывод сборки — в stderr: stdout принадлежит протоколу. Сборка —
# в .part и переименование: работающий сервер свой файл перезаписать не даст.
lens-serve: _dirs
    @bootstrap/saltic workbench/agent/lens/main.saltic .cache/build/workbench/lens.part 1073741824 x86_64 >&2 && mv .cache/build/workbench/lens.part .cache/build/workbench/lens
    @bootstrap/saltic workbench/agent/mcp/main.saltic .cache/build/workbench/mcp.part 268435456 x86_64 >&2 && mv .cache/build/workbench/mcp.part .cache/build/workbench/mcp
    @exec .cache/build/workbench/mcp "{{justfile_directory()}}" "{{invocation_directory()}}"

# Хук Claude Code PostToolUse (~/.claude/settings.json, ZEP-467): правка *.saltic — saltic_check, ошибки
# агенту (stderr, код 2); чисто или файл уже правят снова — молчит
[no-exit-message]
lens-hook:
    #!/usr/bin/env bash
    path=$(jq -r '.tool_input.file_path // ""')
    [[ "$path" == *.saltic ]] || exit 0
    edited=$(stat -c %y "$path")
    request=$(jq -cn --arg file "$path" '{jsonrpc: "2.0", id: 1, method: "tools/call", params: {name: "saltic_check", arguments: {file: $file}}}')
    reply=$(.cache/build/workbench/mcp "$PWD" "{{invocation_directory()}}" <<< "$request")
    said=$(jq -r '.result.content[0].text // empty' <<< "$reply")
    [[ "$said" == ok || "$(stat -c %y "$path")" != "$edited" ]] && exit 0
    echo "saltic_check, $path: ${said:-проверка не ответила}" >&2
    exit 2

# Профиль программы x86-64: сборка с SALTIC_PROFILE=1, запуск, метки по тикам (тик — 1 мс
# процессорного времени), отчёт целиком — .cache/build/workbench/profile.txt
profile file *args: _dirs
    SALTIC_PROFILE=1 bootstrap/saltic "$1" .cache/build/workbench/profiled 1073741824 x86_64
    .cache/build/workbench/profiled "${@:2}" 2> .cache/build/workbench/profile.txt
    sort -rn .cache/build/workbench/profile.txt | head -30

# Оси языка: замер Saltic рядом с C, строка в docs/numbers/history.csv и картинки README.
# Хуже прошлого замера больше чем на 10 % — ошибка Slowed. folder — старая копия языка.
bench folder="": _dirs
    bootstrap/saltic workbench/check/speed/axes/main.saltic .cache/build/workbench/axes-run 536870912 x86_64
    .cache/build/workbench/axes-run "$1"

# Таблица лидеров по скорости: Saltic против языков, что есть на машине
# (docs/numbers/benchmarks), итог — .cache/build/workbench/bench.md.
leaders: _dirs
    bootstrap/saltic workbench/check/speed/bench.saltic .cache/build/workbench/bench-run 268435456 x86_64
    .cache/build/workbench/bench-run

# Реестр адаптеров (registry/adapters/adapters.txt): паспорт, код через lens,
# эффекты и идентификаторы против кода; индекс — registry/adapters/index.json.
# Реестр — свой репозиторий (git@github.com:zephyr-m/saltic-registry.git):
# сверяется его рабочая копия, по умолчанию ../saltic-registry.
registry folder="../saltic-registry": _dirs
    bootstrap/saltic workbench/agent/lens/main.saltic .cache/build/workbench/lens.part 1073741824 x86_64  && mv .cache/build/workbench/lens.part .cache/build/workbench/lens
    bootstrap/saltic workbench/check/registry/main.saltic .cache/build/workbench/registry 268435456 x86_64
    cd "$1" && SALTIC_HOME="{{justfile_directory()}}" "{{justfile_directory()}}/.cache/build/workbench/registry"

# Храповик законов (known/laws.txt, known/steps.txt, known/adapter.txt в корне проекта и в каждой
# папке со своим tarantul.json): списки пишет baseline.saltic — тем же архитектором, что и сборка,
# четырьмя процессами. Списка нет — пишется весь, есть — только убывает; code — код нового
# закона, чьи нынешние места допускаются один раз: `just baseline ../saltic-soft skill_wall`.
baseline folder=".." code="": _dirs
    bootstrap/saltic workbench/check/limits/baseline.saltic .cache/build/workbench/baseline 1073741824 x86_64
    cd "$1" && export SALTIC_HOME="{{justfile_directory()}}" && mkdir -p .cache/build/baseline && seq 0 3 | xargs -P 4 -I{} "{{justfile_directory()}}/.cache/build/workbench/baseline" {} 4 ""
    cd "$1" && SALTIC_HOME="{{justfile_directory()}}" "{{justfile_directory()}}/.cache/build/workbench/baseline" write 4 "${2:-}"

pace: _dirs
    bootstrap/saltic workbench/check/speed/pace.saltic .cache/build/workbench/pace 536870912 x86_64
    .cache/build/workbench/pace

limits: _dirs
    bootstrap/saltic workbench/check/limits/main.saltic .cache/build/workbench/limits 536870912 x86_64
    .cache/build/workbench/limits

# Быстрая проверка на родном x86-64 (global-check — редко): лимиты канона, случаи
# языка без машинных эталонов и чужих процессоров (links, rva23, rv64, arm64 —
# в just global-check; machine — без запуска под qemu), весь набор ОС и лёгкие пытки памяти (forever, rooms,
# fragment — только в global-check, ~17 с). Тестовые программы — x86-64 на этом ноутбуке,
# без Nix shell: qemu и riscv-утилиты нужны только чужим хостам.
# Сначала собирается lens: на нём стоят just entries и saltic_check, а весь компилятор в
# одной сборке с ним ловит имена навыков с разной арностью (method_arity).
# Зелёная быстрая сама пушит (решение автора 08.12.2026): на GitHub CI гоняет
# глобальную целиком; пуш — только если дерево закоммичено (проверено то, что уходит).
quick: lens
    bootstrap/saltic workbench/check/limits/main.saltic .cache/build/workbench/limits 536870912 x86_64
    .cache/build/workbench/limits
    bootstrap/saltic tests/run/main.saltic .cache/build/workbench/tests 536870912 x86_64
    SALTIC_TEST_HOST=x86_64 .cache/build/workbench/tests "checker fixed-types fraction wide modules json-rpc diagnostics laws groups bytes edges always x86-encoder arm64-encoder xtensa-encoder dict crypto apk seed-contract abi memory platform process mantis native mrpc memory-depth memory-width memory-tangle memory-breaks memory-quota memory-impostor memory-cycles memory-floors memory-owner memory-edges memory-stack memory-reads"
    SALTIC_WITHOUT="rv32i" SALTIC_TEST_HOST=x86_64 .cache/build/workbench/tests machine
    @if [ -z "$(git status --porcelain)" ]; then echo "quick: зелёная — пушу на GitHub, там CI гоняет глобальную"; git push; else echo "quick: зелёная, но в дереве незакоммиченные правки — пуш не делаю (проверено не то, что в коммите)"; fi

rv64: _dirs
    bootstrap/saltic bootstrap/refresh-qemu.saltic .cache/build/workbench/refresh-qemu 536870912 x86_64
    .cache/build/workbench/refresh-qemu rv64 ""

arm64: _dirs
    bootstrap/saltic bootstrap/refresh-qemu.saltic .cache/build/workbench/refresh-qemu 536870912 x86_64
    .cache/build/workbench/refresh-qemu arm64 ""

release-draft base="": _dirs
    bootstrap/saltic workbench/release-draft.saltic .cache/build/workbench/release-draft 536870912 x86_64
    .cache/build/workbench/release-draft "$1"

same-source: _dirs
    bootstrap/saltic workbench/check/same/same-source.saltic .cache/build/workbench/same-source-check 536870912 x86_64
    .cache/build/workbench/same-source-check

x86-golden mode="": _dirs
    bootstrap/saltic workbench/check/golden/x86-encoder-golden.saltic .cache/build/workbench/x86-encoder-golden 536870912 x86_64
    .cache/build/workbench/x86-encoder-golden "$1"

esp32: _dirs
    bootstrap/saltic soul/toolchains/esp32/main.saltic .cache/build/workbench/esp32-toolchain 536870912 x86_64
    bootstrap/saltic workbench/check/esp32.saltic .cache/build/workbench/esp32 536870912 x86_64
    .cache/build/workbench/esp32

# Lens — с полки, через .part: работающий сервер MCP держит свой файл.
lens: _dirs
    bootstrap/saltic workbench/agent/lens/main.saltic .cache/build/workbench/lens.part 1073741824 x86_64 && mv .cache/build/workbench/lens.part .cache/build/workbench/lens

# Все входы проекта через lens (чекер без сборки), по 6 разом: печатает только
# упавшие с причиной.
entries: lens
    bootstrap/saltic workbench/check/global/entries.saltic .cache/build/workbench/entries-check 268435456 x86_64
    .cache/build/workbench/entries-check

arm64-golden mode="": _dirs
    bootstrap/saltic workbench/check/golden/arm64-encoder-golden.saltic .cache/build/workbench/arm64-encoder-golden 536870912 x86_64
    .cache/build/workbench/arm64-encoder-golden "$1"

same *sources: _dirs
    bootstrap/saltic workbench/check/same/main.saltic .cache/build/workbench/same-check 536870912 x86_64
    .cache/build/workbench/same-check "$*"

# Родной x86_64 без SALTIC_FOREIGN — без Nix shell; чужие хосты — в нём (qemu).
test case="all" host="x86_64": _dirs
    bootstrap/saltic tests/run/main.saltic .cache/build/workbench/tests 536870912 x86_64
    if [ "$2" = x86_64 ] && [ -z "${SALTIC_FOREIGN:-}" ]; then SALTIC_TEST_HOST=x86_64 .cache/build/workbench/tests "$1"; else SALTIC_TEST_HOST="$2" nix --extra-experimental-features "nix-command flakes" develop --command .cache/build/workbench/tests "$1"; fi

clean:
    rm -rf -- .cache/build .cache/dist
