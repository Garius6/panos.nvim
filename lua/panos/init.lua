-- Минимальный клиент для LSP-сервера panos (отдельный бинарник panos-lsp).
-- Использование — см. README.md.
local M = {}

M.config = {
	-- Полный путь к бинарнику, если panos-lsp не в PATH — например
	-- cmd = { "/Users/you/bins/panos-lsp" }.
	cmd = { "panos-lsp" },
	filetypes = { "panos" },
	-- Маркеры корня проекта — тот же Justfile, что использует сам panos.
	root_markers = { "Justfile", ".git" },
}

-- Neovim сам тегирует stderr сервера ERROR-строками ВНУТРИ vim.lsp.log
-- (см. :help lsp-log), но это смешано с протокольным трейсом и неполно —
-- собственный файл через shell-обёртку ниже надёжнее для настоящего
-- падения/паники panos-lsp (Odin-трейс, а не JSON-RPC).
M.stderr_log_path = vim.fn.stdpath("cache") .. "/panos-lsp-stderr.log"

-- Каждой строке cmd — свои кавычки (путь к бинарнику может содержать
-- пробелы), не голая склейка через пробел.
local function shell_quote(s)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

function M.setup(opts)
	opts = vim.tbl_deep_extend("force", M.config, opts or {})

	-- Один файл на сессию Neovim (не на каждый рестарт клиента — рестарты
	-- в течение сессии копятся в него же, полезно видеть историю падений).
	local f = io.open(M.stderr_log_path, "w")
	if f then
		f:close()
	end

	local quoted_cmd = {}
	for _, part in ipairs(opts.cmd) do
		table.insert(quoted_cmd, shell_quote(part))
	end
	local wrapped_cmd = {
		"sh",
		"-c",
		"exec " .. table.concat(quoted_cmd, " ") .. " 2>>" .. shell_quote(M.stderr_log_path),
	}

	-- Neovim 0.11+: регистрируем через vim.lsp.config/vim.lsp.enable, а не
	-- голый vim.lsp.start внутри своего FileType-автокоманда. Раньше клиент
	-- не был известен встроенному реестру конфигов — :LspRestart/:LspStop
	-- останавливали клиент (он просто был среди attached), но ПЕРЕЗАПУСТИТЬ
	-- было нечем: наш собственный автокоманд FileType уже отработал один раз
	-- при первом открытии буфера и повторно не срабатывает, а команды
	-- :LspRestart/:LspStart умеют переоткрывать только конфиги, заведённые
	-- через vim.lsp.enable (см. :help lsp-restart). Результат — "No client
	-- attached to buffer" после :LspStop, даже когда :e (перезагрузка
	-- буфера, заново триггерящая FileType) чинит это через голый vim.lsp.start.
	-- vim.lsp.enable сама навешивает свой FileType-автокоманд под капотом —
	-- attach при первом открытии работает так же, как раньше.
	if vim.fn.has("nvim-0.11") == 1 then
		vim.lsp.config("panos", {
			cmd = wrapped_cmd,
			filetypes = opts.filetypes,
			root_markers = opts.root_markers,
		})
		vim.lsp.enable("panos")
	else
		-- Neovim < 0.11: vim.lsp.config/vim.lsp.enable ещё нет — старый способ
		-- (голый vim.lsp.start на FileType) как единственный вариант; у
		-- :LspRestart на этих версиях те же ограничения, что и раньше.
		vim.api.nvim_create_autocmd("FileType", {
			pattern = opts.filetypes,
			callback = function(args)
				local root_dir = vim.fs.root(args.buf, opts.root_markers) or vim.fn.getcwd()
				vim.lsp.start({
					name = "panos",
					cmd = wrapped_cmd,
					root_dir = root_dir,
				})
			end,
		})
	end

	-- :PanosLogs — два вертикальных сплита: протокольный лог vim.lsp (левый)
	-- и сырой stderr процесса panos-lsp (правый, паники/Odin-трейс).
	vim.api.nvim_create_user_command("PanosLogs", function()
		vim.cmd("vsplit | terminal tail -n +1 -f " .. vim.fn.shellescape(vim.lsp.log.get_filename()))
		vim.cmd("vsplit | terminal tail -n +1 -f " .. vim.fn.shellescape(M.stderr_log_path))
	end, { desc = "Открыть логи panos-lsp (протокол + stderr процесса) в 2 окнах" })
end

return M
