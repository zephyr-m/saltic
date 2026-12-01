# Craft

Инструменты разработчика, протоколы и прикладные знания, которые работают
поверх языка. Подключаются по корню `craft`: `use craft.mantis`.

## Живое

- `mantis.saltic` — богомол, экзамен программы: `@exam = mantis.Exam {}`, потом
  `exam.equal`, `exam.confirms`, `exam.denies`, `exam.scratch`, в конце
  `out exam.done()`. На нём стоят тесты в `tests/`, канон с проверками и
  `soul/seed/proof/`, `soul/machines/proof/`. Прежний `testing` — в `saltic-archive/saltic`
  (29.11.2026).
- `protocols/data/json` — чтение и запись JSON (`reader`, `writer`, `value`,
  `number`, `text`).
- `protocols/data/json_rpc` — запросы, ответы и ошибки JSON-RPC поверх
  `json`. Проверяется `just test json-rpc`.
- `protocols/security/crypto` — сравнение секретов за постоянное время.
  Проверяется `just test crypto`.

## Заготовки

Нет. Пустые файлы, что размечали будущие модули (инструменты, `studio`,
протоколы по уровням, `science`, `technology`), — в `saltic-archive/saltic/soul/craft/`
(решение автора 21.11.2026: муляж — не место модуля). Новый модуль появляется
здесь вместе с первым кодом.
