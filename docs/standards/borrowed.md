# Чужие стандарты в экосистеме Saltic

Saltic — новый язык, но не из вакуума. Здесь — что мы **реализуем по чужому
стандарту** (своё описание не пишем, ссылаемся) и где **взяли идею и изменили**
(честно пишем, в чём отличие). Карта законов биома — [README](README.md).

## Реализуем по стандарту

| что в Saltic | стандарт | где |
|---|---|---|
| строки | UTF-8 — RFC 3629; Unicode | `core.str` |
| JSON | RFC 8259 / ECMA-404 | `craft.protocols.data.json` |
| JSON-RPC | JSON-RPC 2.0 | `craft.protocols.data.json_rpc` |
| протокол агентов | Model Context Protocol (MCP) | `craft.protocols.mcp` |
| файлы Linux | ELF, System V ABI | `soul/formats` |
| файлы Windows и UEFI | PE/COFF; UEFI 2.x | `soul/formats`, `soul/platforms/uefi` |
| Android | APK (zip, выравнивание, подпись) | `soul/formats` |
| ESP32 | формат образа ESP-IDF | `soul/formats` |
| WebAssembly | WebAssembly Core (W3C) | бэкенд wasm |
| процессоры | RISC-V ISA (RV32I, RV64, RVA23); Arm ARM (AArch64); Intel SDM (x86-64); Xtensa ISA | `soul/machines` |
| дробные | IEEE 754 — в пакете `numbers/count/ieee754` (дробные ядра — своя урезанная, см. SBL-0005) | реестр |
| TLS | RFC 8446 (1.3), RFC 5246 (1.2), RFC 7301 (ALPN), RFC 6066 (status_request), RFC 6960 (OCSP), RFC 5280 (X.509), draft-ietf-tls-ecdhe-mlkem (X25519MLKEM768) | `contact/talk/tls13`, `security/vouch` |
| хеши и шифры | FIPS 180-4 (SHA-1/2), FIPS 202 (SHA-3, SHAKE), BLAKE3, FIPS 197 (AES), RFC 8439 (ChaCha20-Poly1305), RFC 5869 (HKDF) | `security/seal`, `security/lock` |
| ключи и подписи | RFC 7748 (X25519), RFC 8032 (Ed25519), FIPS 186 / RFC 6979 (ECDSA), RFC 8017 (RSA), FIPS 203 (ML-KEM) | `security/agree`, `security/sign` |
| сеть | RFC 9110/9112 (HTTP/1.1), RFC 6455 (WebSocket), RFC 1035 (DNS), TCP — RFC 9293 | `contact` |
| JavaScript | ECMA-262 (test262) | `languages/run/v12` (V12) |

## Взяли идею и изменили

| наше | откуда идея | в чём отличие |
|---|---|---|
| память: регион на вызов навыка (SBL-0002) | регионы Тофте и Талпена (ML Kit, 1994), Cyclone | плюс хранилище долгого со счётчиком рёбер, этажи с метками, закон одного хозяина, запрет кругов — без сборщика мусора и без заимствований |
| один хозяин | владение и линейные (аффинные) типы, Rust | хозяин — долгое место, рука (переменная) хозяином не считается; проверка в рантайме (`OwnerTaken`), статическая — в плане |
| `machine` (SBL-0003) | автоматы UML, SCXML (W3C), `gen_statem` Erlang | без условий на переходах (правило языка «Автомат без условных переходов», SBL-0006), автомат — слово языка |
| метроном (SBL-0004) | сторожевой таймер, живость (Лампорт) | отметки вставляет компилятор, шаг считается в командах |
| mRPC | gRPC, MessagePack-RPC, Cap'n Proto | свой протокол, описание — `docs/protocols` |
| фасеты Тессеракта | PMEST Ранганатана (1933), фасетная классификация ПО | пять осей паспорта, клетка этаж × сектор × ритм |
| поиск по коду | гибрид вектор + BM25 с Reciprocal Rank Fusion | всё своё: bm25, nearest, индексатор |

## Где мир договорился, а у нас своё — кандидаты перейти

| наше | стандарт | решение |
|---|---|---|
| вывод Mantis (`имя -> значение [ok]`) | TAP (Test Anything Protocol) | **решение** автора |
| паспорт пакета | SPDX (ISO/IEC 5962), CycloneDX | **решение**: добавить поля, свои не убирать |
| версии tarantul («не ниже», целые) | SemVer | осознанно своё: один номер версии |
