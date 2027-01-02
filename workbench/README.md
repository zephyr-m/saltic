# Верстак

Инструменты разработки, которыми пользуются автор и агенты. В релизный пакет
не входят. Промежуточные файлы и логи пишутся в `.cache/build/workbench/`.

```text
workbench/
├── check/          проверки: их зовут just, global-check и CI
│   ├── global/     global-check и entries; view/ — вид: карточки, PNG
│   ├── limits/     лимиты канона и законы, baseline
│   ├── registry/   сверка реестра адаптеров
│   ├── same/       same и same-source
│   ├── speed/      bench, pace и оси языка axes/
│   ├── golden/     эталоны кодировщиков и таблица RVA23
│   └── kit/        общее у проверок, bootstrap и tests; stamp
├── agent/          инструменты агента: lens и сервер MCP saltic_*
├── hosts/          где запускаем:
│   ├── uefi/       build (образ флешки) и run (образ в QEMU с OVMF)
│   ├── qemu/       build — программа qemu-virt голым ELF (по умолчанию дымовая)
│   └── esp32/      tools/uart.py — чтение UART платы
├── mutants/        мутационное тестирование, пробник
├── tarantul/       пакетный менеджер: get, update, list, check
├── release-draft.saltic
└── vscode/         расширение VS Code
```

Инструменты стенда Acer — в saltic-soft, `soft/development/acer/`.

## check/ — проверки

| Программа | Что делает |
|---|---|
| `global/main.saltic` | Одна проверка всего, `just global-check`: по очереди — сборка проверок, лимиты канона, самосборка полки с паспортами и время/память против прошлого прогона; затем разом — тесты на rv32i, x86-64 и rv64, тесты ОС, платформы (qemu-virt, UEFI, closure), самосборка на RV64, кодировщик x86. Вид — карточки «подготовка», «проверки разом», «итог»; в CI — без цвета, раз в 10 с «идут». Журналы — `.cache/build/workbench/check-*.log`. Вызывается и в CI релиза |
| `limits/main.saltic` | Лимиты канона, `just limits` и первый шаг `global-check`: стены файла (512) и навыка (64), шапка до 32 строк, копии навыков между программами и пакетами (закон 31, `limits/doubles.saltic`), слипшийся код (закон 32), спрятанная причина (закон 4). Меряет тем же кодом, что архитектор; известные нарушения — `known/laws.txt`, храповик один: им нельзя расти. Списки пишет `limits/baseline.saltic` — `just baseline` |
| `global/entries.saltic` | `just entries`: все входы проекта (файлы с `program`) через lens без сборки, по 6 разом; печатает только упавшие с причиной; намеренно сломанные примеры ошибок — в пропусках |
| `same/main.saltic` | `just same [исходники…]`: рефакторинг компилятора — исходники, собранные компилятором с полки и новым stage-1 под rv64, x86_64 и rv32i, совпадают побайтово; плюс набор ошибок канона |
| `same/same-source.saltic` | `just same-source`: правка исходников без изменения смысла — все программы собираются компилятором из HEAD и из рабочего дерева и сравниваются побайтово |
| `golden/x86-encoder-golden.saltic` | `just x86-golden [--print]`: эталоны кодировщика x86-64 — каждую команду из `tests/x86-encoder.saltic` собирает GNU `as` и сверяет байты |
| `golden/rva23/` | Таблица команд RV64 (RVA23): генератор `generate.py` для компилятора и сверка с GNU-ассемблером `verify.py` |
| `global/view/cards.saltic` | Вид `global-check`: палитра логотипа, карточки, полосы веток и отрезки случаев, пиксельный логотип |
| `global/view/png.saltic` | Кодировщик PNG с палитрой: deflate с готовыми кодами Хаффмана, CRC32 через `bits32` |

## agent/ — инструменты агента

| Программа | Что делает |
|---|---|
| `lens/main.saltic` | Saltic смотрит на свой код: `check` (разбор, чекер, лимиты; модуль без `program` — не ошибка), `api` (лицо модуля), `find` (где имя). Само зрение — `lens/look.saltic` |
| `mcp/main.saltic` | Сервер MCP по stdio, `just lens-serve` (.mcp.json и запись пользователя): инструменты `saltic_check`, `api`, `find`, `map`, `build`, `edit`, `rename`, `run`, `test`. Правка и переименование с проверкой — `mcp/edit.saltic`, запуск и тесты — `mcp/run.saltic`, чей это файл (проект, worktree, дом языка) — `mcp/project.saltic`. Проверку зовёт `lens` дочерним процессом: JSON из craft и compiler в одной программе не живут (общие варианты enum) |

## Скорость, реестр, релиз, общее

| Программа | Что делает |
|---|---|
| `check/speed/bench.saltic` | `just leaders`: таблица лидеров по скорости — задачи из `docs/numbers/benchmarks` на Saltic и на всех языках, что есть на машине; лучшее из 3 запусков, пик памяти, вывод сверен с Си -O2. Итог — `.cache/build/workbench/bench.md` |
| `check/speed/pace.saltic` | `just pace`: темп языка до и после правки — чекер из последнего коммита и из рабочего дерева, время и память |
| `check/speed/axes/main.saltic` | `just bench [папка]`: оси языка — вызовы, массивы, мелкие объекты, память, сборка, запуск, размер рядом с C -O2. Строки — в `docs/numbers/history.csv`, картинки README — `docs/numbers/radar-*.svg`, `trend-*.svg`. Хуже прошлого замера больше чем на 10 % — ошибка Slowed. Идёт и после `just bootstrap-refresh` |
| `check/registry/main.saltic` | `just registry`: реестр адаптеров `registry/adapters/adapters.txt` — паспорт и его поля, `lens check` кода, эффекты и идентификаторы против кода; индекс — `registry/adapters/index.json`. Устройство — `registry/adapters/README.md` |
| `release-draft.saltic` | `just release-draft [F:B:C]`: черновик релиза по Football Versioning — коммиты с последнего тега по префиксам, счёт и раздел CHANGELOG в `.cache/build/release-draft.md` |
| `check/kit/stamp.saltic` | Время `[ЧЧ:ММ:СС]` у каждой строки вывода скриптов; провал команды — код 1 и «ошибка: StampedFailed» |
| `check/kit/main.saltic` | Общее у проверок, `bootstrap/` и `tests/`: строка со временем, запуск, сравнение файлов по байтам, сортировка, хвост журнала. `use workbench.check.kit` |

Тяжёлые проверки (`global-check`, `same`, `same-source`) запускает автор.
