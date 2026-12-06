# STM32H7 — заглушка

⬜ **Не начата.** Записана 03.11.2026.

- **Платы:** Discovery или WeAct с внешней SDRAM (1 МБ + 8–32 МБ); Arduino GIGA R1.
- **Бэкенд:** Thumb-2 (Cortex-M7) — `soul/machines/` (процессоры; платформы — `soul/platforms/`).
- **Зачем:** сильный Cortex-M с SDRAM.
- **Когда:** эпоха 3 — ядро ОС и параллельно проверка на железе.
- **Документация:** RM0433 и даташиты STM32H7 (ST).
- **Подробно:** `saltic-archive/saltic/docs/PLAN-1.md, раздел «Железо и бэкенды»`; одна ОС на всё железо — `docs/ideas/os/OS-core.md`.
