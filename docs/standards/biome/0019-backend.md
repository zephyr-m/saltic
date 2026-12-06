# Закон биома 0019 — договор исполнителя (бэкенд)

**SBL-0019** · статус: **принят**.

<!-- прежнее имя: Договор исполнителя -->

Операции, которыми codegen, functions, state и рантайм `rt_*` говорят с исполнителем
(Box бэкенда в `billet.executor`). Роли регистров, правила VALUE/ERROR/RETURN и бюджет
x86-64 — в шапке `soul/seed/compiler/gorn/backend/main.saltic`. Перенесено из шапки
29.11.2026: справочник рос, а шапке — до 32 строк. Первый исполнитель — `rv32i.Executor`;
у x86-64, RV64, ARM64 и Xtensa — свои Box.

```
Операции исполнителя (методы его Box; image_of() — его образ, word_bytes() — слово):
new_program(entry) — новая программа; heap_size(bytes — wide; кучу даёт платформа —
    Xtensa, wasm — не хранят); label(name) — метка в коде;
data_label(section, name) / align(section, boundary) / data_byte(section, byte) /
    data_word(section, word) / data_text(section, text) — текст с нулём в конце;
    data32(section, word) — ровно 32 бита (поля заголовка статического объекта);
    reserve(bytes — wide) — bss
load_immediate(to, n) / load_word(to, word) / load_address(to, label, addend)
move(to, from) / negate(to, from) / add_immediate(to, from, n)
add / sub / and / or / xor(to, left, right)
and_immediate / or_immediate / xor_immediate(to, from, n) — n в пределах команды
shift_left / shift_right_signed / shift_right_unsigned(to, from, count) — count число;
    shift_left_by / shift_right_unsigned_by(to, from, count) — count роль (младшие 5 бит)
set_less / set_less_unsigned(to, left, right) — 0/1; set_less_unsigned_immediate(to, from, n);
    set_zero / set_nonzero(to, from) — 0/1
add_checked / sub_checked() — VALUE = VALUE ± ERROR; ERROR = CALL_NO_ERROR или
    ERROR_NUMBER_OVERFLOW; портит SCRATCH0…SCRATCH2
load / load_byte / load_half(to, base, offset) — слово / байт / полуслово без знака;
    load32 / store32(…) — ровно 32 бита (поля заголовка объекта), на 4-байтном
    слове — то же, что load / store
store / store_byte / store_half(from, base, offset); store_zero / store_byte_zero(base, offset)
push(from) / pop(to) — слово через STACK
branch_equal / branch_not_equal / branch_less / branch_greater_equal(left, right, label) — знаковые,
    branch_less_unsigned / branch_greater_equal_unsigned(left, right, label),
    branch_zero / branch_nonzero / branch_negative / branch_not_negative /
    branch_not_positive(from, label) — близкие переходы
jump(label); jump_if_equal / jump_if_not_equal(left, right, label),
    jump_if_zero / jump_if_nonzero(from, label) — на любое расстояние
jump_far(label) — через адрес в SCRATCH1; call(label); ret()
syscall(number) — вызов платформы: номер из core.system (RV32-Linux), аргументы в
    VALUE, ERROR, ARG2…ARG5, результат в VALUE; портит только VALUE
wait() — ждать прерывания; fence() — барьер памяти
Только у исполнителей с умножением и 64-битным словом (RV64, word_bytes() = 8):
    multiply / multiply_high / multiply_high_unsigned / divide / remainder /
    divide_unsigned / remainder_unsigned(to, left, right) — mul, mulh, mulhu, div,
    rem, divu, remu; load_wide(to, wide) — 64-битная константа из rodata;
    дробные (биты double): fraction(op, to, left, right) — FRACTION_*; fraction_from /
    fraction_to(to, from[, mode]) — целое ↔ double. Только при 8-байтном слове.
```
