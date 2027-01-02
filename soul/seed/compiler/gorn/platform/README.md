# Договор платформы: действия

Код — `main.saltic` (Box `Platform`, `use compiler.gorn.platform`). Здесь — что
делает каждое действие из `ACTIONS` (вынесено из шапки 07.12.2026 по закону 13:
шапка — не больше 32 строк). Метка действия — `rt_platform_<действие>`; у чего
нет метки из `LATE_ACTIONS` — `NotSupported` (`append_unsupported`).

```
ACTIONS — имена действий: write(fd, ptr, len) -> написано байт;
    exit(code) — не возвращается; key() -> строка: имя клавиши или байты,
    "" — конец ввода; file_read(path) -> строка;
    file_write(path, text) -> none; отказ файла — FileMissing, FileDenied, FileNoRoom, прочее — File; file_write_program(path, buffer) — то же
    с правом исполнения (linux); now() -> такты (28 бит); today() -> дней с
    1970-01-01 UTC (linux; у прочих — NotSupported);
    wait() -> none; firmware(piece) -> число; call(hi, lo) -> число (16 бит);
    process_open / pipe / input / write / wait / read / close / executable, environment,
    file_list (linux/process); file_rename(from, to) -> none, file_stamp(path) -> [дни, мс] — время изменения (linux/file); open(path, argv, folder, piped, env, input) — env —
    группа "ИМЯ=значение", всё окружение ребёнка, input — ещё труба на ввод:
    input_end() -> её пишущий конец, write(fd, text) -> none;
    log_open() -> fd журнала ошибок ~/.local/state/<программа>/yamatakudasai.log на дозапись (linux);
    log_repeated(fd, text) -> который это повтор записи подряд, 0 — новая; log_written(fd) — запись дописана (linux/log);
    read_line() -> строка ввода без «\n»; File — конец ввода (linux/input);
    stack(bytes) -> адрес верха своего стека программы на bytes байт (linux: mmap);
    нет такого (NotSupported) — программа остаётся на стеке входа без стража;
    stack_release(адрес, байт) -> none — страницы своего стека ниже ступеньки отдать
    системе (linux: madvise); нет — NotSupported, рантайм его пропускает;
    process_random(data) -> data.count: буфер целиком из случайных байтов ядра ОС
    (linux: getrandom); Random — ядро отказало; нет — NotSupported; descriptor_poll(fd, ms)
    -> yes/no, готов ли fd к чтению (linux: ppoll; прочие descriptor_* и socket_* в договор не входят);
    pipe_signal(1 | 0) -> none: SIGPIPE — игнорировать (_start) или как было (ребёнок, linux)
    device_open(path) -> fd — core.device (ioctl — обычный код поверх ask),
    descriptor_map(fd, size, offset) -> адрес — core.descriptor (linux: mmap); нет — NotSupported;
    ask(number, a…f) -> ответ ядра — core.system.ask, дверь (linux: syscall по номеру; File)
```
