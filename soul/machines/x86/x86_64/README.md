# x86-64 родной — бэкенд

✅ **Есть (шаг 4, 04.11.2026): Linux.** Вход — `main.saltic`:
исполнитель договора машины `Executor { firmware, wide }` (все методы
`soul/seed/compiler/gorn/backend/main.saltic`) и `write(path, machine)` — ELF64 для Linux. Цель
`toolchain` — `x86_64` и `x86_64-uefi` (с 04.11.2026; старые имена `x86_64-native`
и `x86_64-uefi-native` убраны 07.11.2026). Перевод RV32I → x86-64, бывший
оракулом, — на пенсии с 06.11.2026 (`saltic-archive/saltic/x86_64_translation/`).

- **Как устроен:** код x86-64 строится прямо из договора машины, без RV32I
  посередине: 14 ролей живут в регистрах, переходы — `rel32`, вызовы —
  родные `call`/`ret`. Слово 8 байт, числа 61-битные (шаги 4–5 переезда на
  RV64, 06.11.2026). Linux — без окна: `r14 = 0`, адреса настоящие. UEFI —
  в окне: `r14` = база образа (прошивка грузит его куда хочет), адреса —
  смещения от неё, код лежит по тем же адресам, что и метки `layout`.
- **Что откроет:** скорость на Acer и ПК; тот же Linux и UEFI.

| Что | Где | Строк |
|---|---|---|
| Вход: `Executor`, `write` | `main.saltic` | ~330 |
| Байты команд: REX/ModRM/SIB, ~25 команд; эталоны GNU `as` | `encoder` + `encoder/operand` (`tests/x86-encoder.saltic`, `workbench/check/golden/x86-encoder-golden.saltic`) | ~430 |
| Роль → регистр или ячейка первой страницы кода (`[r14 + SLOTS + size·роль]`, size 8 без окна), временные регистры | `roles` | ~100 |
| Пересылки, арифметика, сдвиги, сравнения в 0/1; особые случаи `STACK` | `ops` | ~280 |
| load/store слов, байтов, полуслов; push/pop | `access` | ~170 |
| Переходы и вызовы (патчи `REL32`/`ABS32` в `layout`), `add_checked`, `syscall` → `call x86_syscall_<n>` | `control` | ~100 |
| Linux: вход `x86_start` (argv в строки гостя), подпрограммы `x86_syscall_<n>` по таблице `SYSCALLS` | `platform` | ~150 |
| ELF64: низкая память, код+rodata, data+bss, строки, стек (страж — разрыв) | `elf` | ~130 |

Роли в регистрах (решение автора 04.11.2026; слово 8 байт — полные 64-битные
регистры, ниже их 32-битные имена): `VALUE` eax, `ERROR` edx,
`ARG2` r8d, `ARG3` r9d, `SCRATCH0…5` ecx ebx esi edi r10d r11d, `FRAME`
ebp, `HEAP_TOP` r15d, `REGION_MARK` r12d, `ESCAPE_MARK` r13d, `STACK` rsp;
`RETURN` — на родном стеке (store/load пусты); `ARG4…ARG7`, `ESCAPE_BOTTOM`
— в памяти, через временный регистр с push/pop.

Что это потребовало от рантайма (он общий, на договоре): ничего, кроме
дисциплины «`ret` из той же точки стека, что и `call`» — проверка границ
строк до кадра, сдвиг и флаг отката региона в словах bss вместо чтения
чужого стека и прыжка из посетителя (`runtime/{strings,memory}`).

UEFI — `pe` (PE32+) и `uefi` (вход и вызовы прошивки). Не сделано: `rel8`,
символы в ELF64.
Документация: Intel 64 and IA-32 SDM, AMD64 APM; план — ZEP-257;
отчёт `saltic-archive/saltic/docs/fable/2026-11-04-native-x86.md`.
