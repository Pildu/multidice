# Dice A Million — кооп-мод

Неофициальная модификация [Dice A Million](https://store.steampowered.com/app/3430340)
(одиночный роглайк-колодострой на кубиках в GameMaker Studio 2) для игры
вдвоём.

English version: [README.md](README.md).

---

## Как это работает

- Оба игрока запускают игру локально. Состояние (рука, магазин, карта)
  считается независимо на каждом клиенте от общего RNG-сида — TCP-релей
  только пересылает короткие JSON-фреймы между спаренными пирами, он не
  парсит игровую логику.
- Кубики напарника инжектятся в локальный `obj_deckctrl` как настоящие
  инстансы `obj_dice` с флагом `coop_peer=true`, поэтому ванильный скоринг,
  физика и эффекты колец работают без изменений.
- Очки, пипсы и кубы синкаются билатеральными **DELTA**: каждое изменение
  пипсов на одной стороне шлёт знаковую дельту, другая применяет. На
  симметричных детерминированных событиях (квота в конце раунда, сброс в
  меню) сразу после локальной мутации вызывается `coop_rebase()`, чтобы
  подавить бродкаст — цена списывается 1x, а не 2x.
- В конце раунда и на выходе из магазина — явные barrier-ы (оба игрока
  должны кликнуть, прежде чем кто-то пройдёт дальше). Выбор ветки на
  карте и решение ROLL/SKIP голосуются — одинаковые голоса проходят,
  разные решает детерминированный RNG (сид = `runctrl.seed + level`),
  оба клиента одновременно вычисляют одного победителя без лишнего
  трафика.
- Квота раунда в коопе **x4** от соло (компенсирует, что обе пары колец
  обоих игроков вкладываются в общий пул).

---

## Структура репозитория

```
mod/       — исходники под GameMaker: patch.csx, gml/*.gml, build.sh
relay/     — Python 3 TCP-релей: server.py, systemd-юнит, smoke-тест
```

Релизные сборки (`dice-a-million-coop-v*.zip`) собираются через
`mod/build.sh dist` и публикуются в GitHub Releases.

---

## Быстрый старт для игроков

Нужно:

1. Лицензионная копия Dice A Million в Steam.
2. Windows 10/11 (дистрибутив — .bat-инсталлер).
3. У обоих игроков одинаковая версия мода.
4. Работающий релей — свой или публичный (адрес зашит в релиз; узнайте
   у хоста, либо поднимите свой, см. ниже).

Порядок:

1. Скачать последний `dice-a-million-coop-v*.zip` со страницы Releases.
2. Распаковать куда угодно (например, `C:\Games\DiceAMillionCoop\`).
3. Запустить `install.bat` двойным кликом. Он найдёт Steam-установку
   Dice A Million и создаст рядом папку "game" с применённым модом.
   Оригинальная установка не трогается.
4. Запуск — `run_coop.bat` внутри созданной папки "game".
5. В главном меню: **CO-OP → CREATE ROOM** — покажется 6-символьный код;
   друг выбирает **CO-OP → JOIN ROOM**, вводит код (или выбирает из
   списка открытых лобби).
6. Оба выбирают персонажа, жмут READY — забег стартует.

При крашах используйте `run_coop_debug.bat` вместо `run_coop.bat` — он
сохраняет stdout/stderr в `coop_log.txt` для баг-репортов.

---

## Сборка мода из исходников (сторона клиента)

### Требования

1. Steam-установка Dice A Million. Билд-скрипт читает `data.win` оттуда
   (при первом вызове `install` делается бэкап `data.win.orig`).
2. [UndertaleModTool CLI](https://github.com/UnderminersTeam/UndertaleModTool) —
   `UndertaleModCli.exe`. Положить в `tools/utmt_cli/UndertaleModCli.exe`
   или указать путь через env-переменную `UTMT_CLI`.
3. Git Bash / MSYS2 (скрипт — bash, использует Unix-пути).
4. PowerShell — только для `build.sh dist` (использует `Compress-Archive`).

### Настроить свой релей

Отредактировать [mod/gml/gml_GlobalScript_scr_coop_net.gml](mod/gml/gml_GlobalScript_scr_coop_net.gml)
и заменить placeholder в `coop_relay_host()` на адрес своего релея
(hostname или IPv4):

```gml
function coop_relay_host() { return "relay.your-domain.tld"; }
function coop_relay_port() { return 7777; }
```

### Команды сборки

```bash
cd mod

# Просто пропатчить и записать build/data.win.patched:
./build.sh

# Пропатчить + отзеркалить Steam-установку в соседнюю папку (дефолт:
# ~/DiceAMillionCoop), положить патченный data.win и лаунчер:
./build.sh coop

# Собрать распространяемый zip (mod/dist/* + сгенерированный data.win + steam_appid.txt):
./build.sh dist

# Пути можно переопределить env-переменными:
GAME_DIR="/d/Steam/steamapps/common/Dice A Million" \
COOP_DIR="/d/Games/DiceCoop" \
./build.sh coop
```

`build.sh install` перезаписывает `data.win` прямо в Steam-установке
(с бэкапом `data.win.orig`). Только для локального тестирования.

---

## Запуск релея

Релей — отдельный Python 3 asyncio TCP-сервер без конфига: по умолчанию
слушает `0.0.0.0:7777`.

### Прямой запуск (для тестов)

```bash
cd relay
python3 server.py
```

### systemd-юнит (прод на Linux)

```bash
# Разовая настройка под root:
sudo mkdir -p /opt/multidice-relay
sudo cp relay/server.py /opt/multidice-relay/
sudo cp relay/multidice-relay.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now multidice-relay
sudo systemctl status multidice-relay
```

Логи в journal-е: `journalctl -u multidice-relay -f`.

Открыть TCP-порт **7777** в файрволе / у облачного провайдера.

### Smoke-тест

С запущенным релеем (локально или удалённо) — проверить сценарий
спаривания:

```bash
RELAY_HOST=your.relay.example RELAY_PORT=7777 python3 relay/test_relay.py
```

Открывает два соединения, создаёт комнату + джоинит, обменивается
фреймами и проверяет PEER_LEFT на disconnect. На успех пишет
`all relay checks passed`.

### Протокол вкратце

Length-prefixed framing: `uint32 little-endian` длина + UTF-8 JSON
payload. Каталог сообщений (HELLO, ROOM, PEER_JOINED, PEER_LEFT,
LIST_REQUEST, LOBBIES, JOIN, ERROR) — в docstring'е в начале
[relay/server.py](relay/server.py). Всё остальное пересылается между
парой пиров как есть — релей намеренно ничего не знает про игровой
слой.

---

## Лицензия и кредиты

- Исходники мода в этом репозитории — MIT, если не указано иное.
- Сама игра (`data.win`, ассеты, `dice a million.exe`) не
  распространяется — игрок должен иметь свою копию в Steam. Мод патчит
  локальную `data.win` пользователя.
- Декомпиляция: [UndertaleModTool](https://github.com/UnderminersTeam/UndertaleModTool).
- Спасибо студии Everest Games и коммьюнити Dice A Million.
