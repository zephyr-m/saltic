<p align="center">
  <img src="docs/site/images/mascot.jpg" alt="Saltic — паук-скакун, маскот языка" width="720">
</p>

# Saltic

**Текущая версия: 418:145:534**

Saltic — системный язык, который собирает сам себя: парсер, чекер и
компилятор написаны на самом Saltic и выдают машинный код без LLVM и без C —
для RISC-V (RV32I, RV64), x86-64, ARM64, Xtensa (ESP32) и WebAssembly. На нём
же написаны драйверы и программы: стенд на ноутбуке Acer через UEFI (свой
сетевой стек, Wi-Fi, видеокарта), APK для Android, программы на плате ESP32 и
окна на Linux. Своей ОС пока нет — её замысел автор собирает заново.

Имя — от **Salticidae**, пауков-скакунов: маленьких, с лучшим зрением среди
пауков, точных в прыжке. Латинское *saltare* — «прыгать» и «танцевать»,
поэтому цикл в Saltic — барабан (`drum`), а шаг — удар (`beat`). Подробнее —
[docs/why/ORIGIN.md](docs/why/ORIGIN.md).

Saltic делается одним автором для себя и своих агентов: автор принимает
решения, агенты их исполняют. Один способ сделать каждую вещь, никаких тихих
ошибок, язык однажды замёрзнет — и программы на нём будут жить годами.

## В цифрах

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/numbers/radar-dark.svg">
    <img src="docs/numbers/radar-light.svg" alt="Saltic относительно C: вызовы, массивы, мелкие объекты, память, сборка, запуск, размер" width="680">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/numbers/trend-dark.svg">
    <img src="docs/numbers/trend-light.svg" alt="Скорость Saltic по замерам, во сколько раз медленнее C" width="680">
  </picture>
</p>

- Самосборка родным x86-64 — **15 с и 114 МБ**, компилятор — 4,6 МБ
  (паспорт полки 357-110-426, 02.01.2027). Неподвижная точка: второе и третье поколения
  компилятора совпадают байт в байт (rv64, arm64; полка x86-64).
- **15 ключевых слов** (у Lua — 22, у Go — 25, у C — 32).

Картинки рисует `just bench` после каждого замера. Таблицы среди других языков
и методика — [docs/numbers/BENCHMARKS.md](docs/numbers/BENCHMARKS.md).

## Как выглядит

```saltic
use io
use core.group

Actor = Box {
    name = "pip",
    state = State.READY,
    energy = 100

    State = enum {
        READY,
        ACTIVE,
        TIRED
    }

    skill spend(cost) {
        (cost > energy) {
            out error.NotEnoughEnergy
        }
        energy = energy - cost
        state = State.ACTIVE
        out none
    }

    skill try_spend(cost) {
        spend(cost) rescue |err| {
            io.show("{err}: нужно {cost}")
            state = State.TIRED
        }
        out none
    }
}

program() {
    @actor = Actor {
        energy = 30
    }
    @costs = [5, 7, 40]
    drum (costs) {
        actor.try_spend(group.get(costs, beat))
    }
    io.show("{actor.name}: осталось {actor.energy}")
    (actor.state == Actor.State.TIRED) {
        io.show("{actor.name} устал")
    }
    out none
}
```

```
NotEnoughEnergy: нужно 40
pip: осталось 18
pip устал
```

Навык всегда чей-то — метод своего Box; поля Box метод видит по имени. `@` —
новая переменная, `out` — результат навыка, ошибки — значения с именем
(`error.NotEnoughEnergy`), `rescue` ловит их на месте, цикл — барабан `drum`,
шаг — `beat`. Эталон всех возможностей языка — канон
[soul/canonical/](soul/canonical/).

## Что уже работает

- **Компилятор** — родной код RV32I, RV64, x86-64, ARM64, Xtensa и wasm32;
  цели: Linux (rv32i, rv64, x86-64, arm64), UEFI, голый qemu-virt, Android
  (APK без NDK), ESP32, wasm под Node и в браузере.
- **Стенд Acer Aspire E5-575G через UEFI** — агент на диске, управление по
  кабелю и mRPC, драйвер Ethernet RTL8111 и свой стек (ARP, IPv4, UDP), Wi-Fi
  QCA9377 до `SERVICE_READY`, блиттер видеокарты Intel.
- **Программы** (репозиторий [saltic-soft](https://github.com/zephyr-m/saltic-soft)) — «Сцена», «Бастион», SalticIDE, Полигон, почта,
  алхимия языка, доска задач, биржа, взгляд на телефоне, куб на ESP32, игры
  стола qemu-virt.
- **Интерфейс** — JTML (шесть атомов) и закрытая библиотека жителей UIEngine по
  этажам, темы, шрифты TTF.
- **Пакеты** — реестр `saltic-registry` (адаптеры и библиотеки с паспортами и
  версиями) и пакетный менеджер tarantul.
- **Язык** — группы-деревья, буфер байтов `core.bytes`, фиксированные типы
  `u8…usize`, `bits32`, `address`, регионы памяти без сборщика мусора, запрет
  циклов ссылок, ошибки по имени, законы архитектора.

## Где что лежит

```
soul/seed/        семя: core, io, proof и compiler (библиотека без входа)
soul/machines/    процессоры         soul/platforms/  где живёт программа
soul/formats/     файлы на выходе: ELF, PE, APK, образ ESP, wasm
soul/toolchains/  сборщики целей: saltic (полка), qemu_virt, android, esp32, wasm
soul/canonical/   эталон языка        soul/craft/   инструменты языка
workbench/        инструменты разработки: проверки, lens, tarantul
tests/  bootstrap/  docs/
```

Библиотеки и адаптеры (графика, шрифты, ввод, UIEngine, драйверы, прошивка
UEFI, окно Wayland) — в реестре. Язык пакетов не берёт (с 06.12.2026); программам их привозит
tarantul (`workbench/tarantul` — инструмент языка), программы пишут `use tarantul.<пакет>.…`. Сами программы — в
[saltic-soft](https://github.com/zephyr-m/saltic-soft), он берёт язык и полку отсюда (`SALTIC_HOME`).

## Быстрый старт

Окружение зафиксировано через Nix:

```bash
nix --extra-experimental-features "nix-command flakes" develop
```

- `just global-check` — вся проверка: лимиты, самосборка полки x86-64, тесты
  x86-64 и библиотек, кодировщики x86-64, ARM64 и ESP32, wasm, а под QEMU
  (в CI, на компьютере — с `SALTIC_FOREIGN=1`) —
  тесты на rv32i, RV64 и ARM64, платформы (qemu-virt, UEFI), программы под чужие
  процессоры, самосборка RV64 и ARM64 — карточками со случаями каждой ветки;
- `just quick` — быстрая проверка на родном хосте, без виртуалок и Nix;
- `just test` — тесты (группы — [docs/standards/biome/0012-testing.md](docs/standards/biome/0012-testing.md));
- `just entries` — все входы проекта через чекер, без сборки.

Собрать свою программу компилятором с полки:

```bash
bootstrap/saltic hello.saltic hello 134217728 x86_64
```

Под RISC-V 64 (канон RVA23) — та же команда с целью `rv64`, запуск под QEMU:

```bash
bootstrap/saltic hello.saltic hello 134217728 rv64
qemu-riscv64 -B 0x100000000 ./hello
```

## Документы

- [docs/plan/PLAN.md](docs/plan/PLAN.md) — указатель: план языка живёт в Linear;
  сделанное — [docs/plan/DONE.md](docs/plan/DONE.md);
  прежние планы — в `saltic-archive/saltic/docs/plan/`; вопросы и ответы автора —
  [QUESTIONS](docs/plan/QUESTIONS.md), [ANSWERS](docs/plan/ANSWERS.md);
- [docs/standards/](docs/standards/README.md) — **Законы биома** (SBL): законы и статьи, память, автомат, метроном, типы, архитектура, канон кода, протоколы; чужие стандарты; формальные модели;
- [docs/why/](docs/why/) — почему: [принципы](docs/why/PRINCIPLES.md),
  [миссия](docs/why/MISSION.md), [откуда](docs/why/ORIGIN.md),
  [философия](docs/why/PHILOSOPHY.md);
- [docs/ideas/](docs/ideas/) — замыслы: Логос, вид экосистемы, идеальная память, ОС, платы;
- [docs/ideas/os/OS-core.md](docs/ideas/os/OS-core.md) — замысел ОС;
  [docs/ideas/hardware/boards/](docs/ideas/hardware/boards/) — платы;
- [docs/standards/biome/0011-code-canon.md](docs/standards/biome/0011-code-canon.md)
  и [AGENTS.md](AGENTS.md) — правила для агентов;
  [docs/ideas/FOOTBALL.md](docs/ideas/FOOTBALL.md) — версия как счёт матча;
- [CHANGELOG.md](CHANGELOG.md) — история релизов, [VERSION](VERSION) — номер;
- [saltic-archive/saltic/docs/](../saltic-archive/saltic/docs/) — прежние документы и летопись по дням.

## Релиз

1. `just release-draft` предложит счёт и черновик по префиксам коммитов;
   проверить по [docs/ideas/FOOTBALL.md](docs/ideas/FOOTBALL.md) — фичи, баги и уборку —
   и записать счёт в `VERSION`, `README.md` и `CHANGELOG.md`.
2. `just bootstrap-refresh` — компиляторы на полке получат имя новой версии и
   паспорта; потом `just global-check` (родной и чужие хосты, платформы).
3. Закоммитить `release: Saltic F:B:C`, вместе с тремя компиляторами
   (эталон RV64, родной x86-64 и ARM64).
4. Аннотированный тег: `git tag -a vF.B.C -m "Saltic F:B:C — название"`.
5. `git push origin master --follow-tags`.

GitHub Actions сверит тег с `VERSION`, возьмёт описание из `CHANGELOG.md`,
соберёт SDK и опубликует GitHub Release.

## Bootstrap

На полке [bootstrap/](bootstrap/) — компилятор
`saltic-<версия>-compiler-rv64-linux` (эталон, канон RV64, собирает сам себя)
и его родные версии `saltic-<версия>-compiler-x86_64-linux` и
`saltic-<версия>-compiler-arm64-linux`; все три собраны из
сборщика `soul/toolchains/saltic`. У каждого паспорт `.txt`: кто собрал, из
каких исходников, размер, время и пик памяти. Компилятор для RV32I и для
голого RISC-V (qemu-virt) выводятся из них локально и в git не лежат.
`bootstrap/saltic` — запуск родного с полки; `SALTIC_NATIVE=0` возвращает
запуск эталона под `qemu-riscv64`.

## Лицензия

Saltic — открытое программное обеспечение по лицензии
[Apache License 2.0](LICENSE) (с 11.11.2026). Юридически действует
английский текст; [краткое изложение по-русски](LICENSE.ru) — для удобства.
Прежняя закрытая лицензия — в `saltic-archive/saltic/legal/`.
