# panos.nvim

Плагин для [panos](https://github.com/Garius6/panos) — скриптового языка с
русскими ключевыми словами. Минимальная интеграция: filetype-детект `.pns` →
`panos` + запуск отдельного LSP-бинарника `panos-lsp` через встроенный
`vim.lsp` (Neovim 0.11+ — регистрируется через `vim.lsp.config`/
`vim.lsp.enable`, поэтому `:lsp restart panos`/`:lsp stop panos` работают
как положено; на Neovim < 0.11 автоматический фолбэк на `vim.lsp.start` —
без зависимостей вроде `nvim-lspconfig` в обоих случаях).

## Установка

1. Установите `panos-lsp` и положите его в `PATH` (или укажите полный путь
   в `cmd` при настройке ниже) — один из вариантов:

   - **mason.nvim** — panos-lsp не в официальном registry (нет апстрим-PR
     под это), но ставится через собственный `file:`-registry этого
     репозитория. Нужен `yq` в `PATH` (`brew install yq` / пакет
     дистрибутива — это требование самого mason для `file:`-источников).

     ```lua
     require("mason").setup({
       registries = {
         "file:" .. vim.fn.expand("~/путь/до/panos.nvim/mason-registry"),
         "github:mason-org/mason-registry", -- дефолт, не терять остальные пакеты
       },
     })
     ```

     Дальше `:MasonInstall panos-lsp` (или через `:Mason` UI) — качает
     нужный бинарник напрямую с [релизов panos](https://github.com/Garius6/panos/releases)
     под вашу платформу (Linux/macOS-arm64/Windows) и кладёт в
     `mason`-managed `PATH`, panos.nvim подхватит его автоматически.
   - Скачать готовый бинарник вручную со страницы [релизов panos](https://github.com/Garius6/panos/releases/latest).
   - Собрать из исходников: клонировать [Garius6/panos](https://github.com/Garius6/panos)
     и выполнить `just build-lsp` (либо `zig build lsp`).

2. Поставьте плагин через менеджер плагинов.

   **lazy.nvim:**

   ```lua
   {
     "Garius6/panos.nvim",
     ft = "panos",
     config = function()
       require("panos").setup()
       -- или с явным путём к бинарнику, если panos-lsp не в PATH:
       -- require("panos").setup({ cmd = { "/путь/до/panos-lsp" } })
     end,
   }
   ```

   **packer.nvim:**

   ```lua
   use({
     "Garius6/panos.nvim",
     ft = "panos",
     config = function()
       require("panos").setup()
     end,
   })
   ```

   **Голый init.lua (без менеджера плагинов):**

   ```lua
   vim.opt.runtimepath:append("/путь/до/panos.nvim")
   require("panos").setup()
   ```

## Что работает (MVP)

- `textDocument/publishDiagnostics` — ошибки типизации подсвечиваются
  через стандартный `vim.diagnostic` (ничего дополнительно настраивать
  не надо, если diagnostics уже включены в вашем конфиге).
- `K` (`vim.lsp.buf.hover`) — тип выражения под курсором; для функций —
  читаемая сигнатура (`(n: Целое) -> Целое`), не тип-заглушка.
- `gd` (`vim.lsp.buf.definition`) — переход к объявлению, включая символы
  из импортированных модулей (граф импортов резолвится целиком); для
  функций — точно на имя, не на всю декларацию.
- `gr` (`vim.lsp.buf.references`) / rename — видит usages по ВСЕМУ графу
  импортов ТЕКУЩЕГО документа, ПЛЮС по всем остальным СЕЙЧАС ОТКРЫТЫМ
  документам (не только entry-документа графа) — не весь проект на диске,
  но больше, чем один файл.
- `vim.lsp.buf.rename` — `prepareRename` даёт точный диапазон/placeholder
  под курсором перед вводом нового имени, а не слепую правку.
- Semantic tokens — подсветка идентификаторов по РЕЗОЛВЛЕННОМУ виду
  символа (переменная/параметр/функция/тип/enum-вариант/модуль), не по
  regex/конвенции именования — работает "из коробки" при включённом
  `vim.lsp` (`@lsp.type.*`/`@lsp.mod.*` highlight-группы), дополняет (не
  заменяет) `syntax/panos.vim`.
- `vim.lsp.buf.document_highlight` — подсветка всех вхождений символа под
  курсором в текущем документе.
- Folding (`zc`/`zo` и т.п. со `foldmethod=expr`+`vim.lsp.foldexpr`, или
  `vim.lsp.buf.range_formatting`-совместимые плагины) — структуры/enum/
  interface/impl-декларации и вложенные if/while/match/lambda-блоки.
- `vim.lsp.buf.document_symbol()` / breadcrumb-плагины — файловый outline:
  поля структур, варианты enum, методы interface/impl вложены под
  родителем.
- `vim.lsp.buf.signature_help()` (обычно автоматически при вводе `(`/`,`,
  если `vim.lsp` настроен на автопоказ) — подсказка параметров текущего
  вызова с активным параметром.
- `vim.lsp.buf.workspace_symbol()` — поиск символа по подстроке; видит
  только СЕЙЧАС ОТКРЫТЫЕ документы, не весь проект на диске.
- `vim.lsp.buf.selection_range()` (Expand/Shrink Selection) — цепочка
  вложенных диапазонов от курсора наружу.
- CodeLens ("N использований" над функциями) — сервер отдаёт, но Neovim
  НЕ показывает CodeLens автоматически: нужно самостоятельно вызывать
  `vim.lsp.codelens.refresh()`/`vim.lsp.codelens.display()` (например по
  автокоманде `CursorHold`) — panos.nvim это пока не настраивает за вас.
- Автокомплит после `.` (`receiver.`) — поля/методы/варианты
  РЕЗОЛВЛЕННОГО типа receiver'а (структуры/перечисления/generic-типы —
  как пользовательские, так и `Опция`/`Результат`), плюс builtin-методы
  `Массив`/`Соответствие`. Без точки — плоский scope-дамп (глобальные
  символы модуля + локали объемлющей функции), как раньше.
- Полный `full-reparse` при каждом изменении (Neovim шлёт весь текст,
  сервер типизирует заново) — задержка на маленьких файлах незаметна,
  на больших может быть заметна (incremental — задел на будущее).

Стандартные keymaps (`K`, `gd`) обычно уже настроены, если у вас включён
`vim.lsp` в принципе (например через `nvim-lspconfig` для других языков).
Если нет — добавьте вручную:

```lua
vim.keymap.set("n", "K", vim.lsp.buf.hover)
vim.keymap.set("n", "gd", vim.lsp.buf.definition)
```

## Логи

`:PanosLogs` — два вертикальных сплита-терминала: слева протокольный лог
`vim.lsp` (JSON-RPC трейс, требует `vim.lsp.log.set_level("trace")` для
полного дампа сообщений — по умолчанию только warning/error), справа —
сырой `stderr` самого процесса `panos-lsp` (Zig-паники/трейсы, которые
`vim.lsp.log` **не** ловит целиком — сервер запускается через
`sh -c "... 2>>файл"`, не напрямую, именно ради этого). Путь ко второму
файлу — `require("panos").stderr_log_path` (по умолчанию
`stdpath("cache") .. "/panos-lsp-stderr.log"`, обнуляется при каждом
запуске Neovim, копится по всей сессии — включая рестарты клиента).

## Известные ограничения (MVP)

- **Основное расширение — `.pns`.** Старые Panos-файлы с `.ps` по-прежнему
  понимает сам компилятор, но плагин намеренно не захватывает это расширение:
  оно принадлежит PostScript. Для не переименованного файла выполните
  `:setfiletype panos`.
- **Нет tree-sitter грамматики** — `syntax/panos.vim` даёт классическую
  regex-based подсветку (ключевые слова, типы/конструкторы по заглавной
  букве, строки с escape-последовательностями, числа, операторы), но не
  умеет то, что даёт tree-sitter (структурная навигация, инкрементальные
  правки, textobjects). Список ключевых слов в `syntax/panos.vim`
  синхронизирован вручную с `zig/core/token.zig::lookupKeyword` в основном
  репозитории [Garius6/panos](https://github.com/Garius6/panos) — держать
  в курсе при добавлении новых слов в язык.
