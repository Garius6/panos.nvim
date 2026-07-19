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

function M.setup(opts)
	opts = vim.tbl_deep_extend("force", M.config, opts or {})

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
			cmd = opts.cmd,
			filetypes = opts.filetypes,
			root_markers = opts.root_markers,
		})
		vim.lsp.enable("panos")
		return
	end

	-- Neovim < 0.11: vim.lsp.config/vim.lsp.enable ещё нет — старый способ
	-- (голый vim.lsp.start на FileType) как единственный вариант; у
	-- :LspRestart на этих версиях те же ограничения, что и раньше.
	vim.api.nvim_create_autocmd("FileType", {
		pattern = opts.filetypes,
		callback = function(args)
			local root_dir = vim.fs.root(args.buf, opts.root_markers) or vim.fn.getcwd()
			vim.lsp.start({
				name = "panos",
				cmd = opts.cmd,
				root_dir = root_dir,
			})
		end,
	})
end

return M
