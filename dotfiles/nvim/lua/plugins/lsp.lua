local function setup_lsp_keymaps(bufnr)
	local map = function(keys, func, desc)
		vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
	end
	map("gd", vim.lsp.buf.definition, "Go to definition")
	map("gD", vim.lsp.buf.declaration, "Go to declaration")
	map("gr", vim.lsp.buf.references, "References")
	map("gi", vim.lsp.buf.implementation, "Implementation")
	map("K", vim.lsp.buf.hover, "Hover docs")
	map("<leader>ca", vim.lsp.buf.code_action, "Code action")
	map("<leader>rn", vim.lsp.buf.rename, "Rename")
	map("<leader>f", function()
		vim.lsp.buf.format({ async = true })
	end, "Format")
end

return {
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = { "hrsh7th/cmp-nvim-lsp" },
		config = function()
			local caps = require("cmp_nvim_lsp").default_capabilities()

			vim.lsp.config("*", {
				capabilities = caps,
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
				callback = function(ev)
					local bufnr = ev.buf
					local client = vim.lsp.get_client_by_id(ev.data.client_id)
					setup_lsp_keymaps(bufnr)

					if not client then
						return
					end

					if client.name == "pyright" then
						local root = client.root_dir
						if root then
							local venv_python = vim.fs.joinpath(
								root,
								".venv",
								vim.fn.has("win32") == 1 and "Scripts/python.exe" or "bin/python"
							)
							if vim.uv.fs_stat(venv_python) then
								client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
									python = { pythonPath = venv_python },
								})
								client:notify("workspace/didChangeConfiguration", { settings = nil })
							end
						end
					elseif client.name == "eslint" then
						vim.api.nvim_create_autocmd("BufWritePre", {
							group = vim.api.nvim_create_augroup("EslintFixAll_" .. bufnr, { clear = true }),
							buffer = bufnr,
							callback = function()
								if vim.fn.exists(":LspEslintFixAll") == 2 then
									pcall(vim.cmd, "LspEslintFixAll")
								end
							end,
						})
					end
				end,
			})

			-- C / C++
			if vim.fn.executable("clangd") == 1 then
				vim.lsp.config("clangd", {
					cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu" },
					root_markers = {
						".clangd",
						".clang-tidy",
						".clang-format",
						"compile_commands.json",
						"compile_flags.txt",
						"CMakeLists.txt",
						".git",
					},
				})
				vim.lsp.enable("clangd")
			end

			-- Python
			if vim.fn.executable("pyright") == 1 then
				vim.lsp.config("pyright", {
					settings = {
						python = {
							analysis = {
								typeCheckingMode = "basic",
								autoImportCompletions = true,
							},
						},
					},
					root_markers = { ".venv", "pyproject.toml", "setup.py", "setup.cfg", ".git" },
				})
				vim.lsp.enable("pyright")
			end

			-- TypeScript / JavaScript
			if vim.fn.executable("typescript-language-server") == 1 then
				vim.lsp.config("ts_ls", {
					settings = {
						typescript = {
							inlayHints = {
								includeInlayParameterNameHints = "literals",
								includeInlayFunctionParameterTypeHints = true,
								includeInlayVariableTypeHints = false,
								includeInlayPropertyDeclarationTypeHints = true,
								includeInlayFunctionLikeReturnTypeHints = true,
								includeInlayEnumMemberValueHints = true,
							},
						},
						javascript = {
							inlayHints = {
								includeInlayParameterNameHints = "literals",
								includeInlayFunctionParameterTypeHints = true,
								includeInlayVariableTypeHints = false,
								includeInlayPropertyDeclarationTypeHints = true,
								includeInlayFunctionLikeReturnTypeHints = true,
								includeInlayEnumMemberValueHints = true,
							},
						},
					},
				})
				vim.lsp.enable("ts_ls")
			end

			-- ESLint
			if vim.fn.executable("vscode-eslint-language-server") == 1 then
				vim.lsp.enable("eslint")
			end

			-- JSON / HTML / CSS
			if vim.fn.executable("vscode-json-language-server") == 1 then
				vim.lsp.enable("jsonls")
			end
			if vim.fn.executable("vscode-html-language-server") == 1 then
				vim.lsp.enable("html")
			end
			if vim.fn.executable("vscode-css-language-server") == 1 then
				vim.lsp.enable("cssls")
			end

			-- Nushell
			if vim.fn.executable("nu") == 1 then
				vim.lsp.config("nushell", {
					cmd = { "nu", "--lsp" },
					filetypes = { "nu" },
				})
				vim.lsp.enable("nushell")
			end
		end,
	},
}
