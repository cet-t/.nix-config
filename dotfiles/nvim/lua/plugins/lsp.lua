local on_attach = function(_, bufnr)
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

			-- C / C++
			if vim.fn.executable("clangd") == 1 then
				vim.lsp.config("clangd", {
					on_attach = on_attach,
					capabilities = caps,
					cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu" },
					filetypes = { "c", "cpp", "objc", "objcpp" },
					root_markers = { "compile_commands.json", "CMakeLists.txt", ".git" },
				})
				vim.lsp.enable("clangd")
			end

			-- Python
			if vim.fn.executable("pyright") == 1 then
				local function pyright_on_attach(client, bufnr)
					on_attach(client, bufnr)
					local root = client.root_dir
					if not root then
						return
					end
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

				vim.lsp.config("pyright", {
					on_attach = pyright_on_attach,
					capabilities = caps,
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
					on_attach = on_attach,
					capabilities = caps,
					filetypes = {
						"javascript",
						"javascriptreact",
						"javascript.jsx",
						"typescript",
						"typescriptreact",
						"typescript.tsx",
					},
					root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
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
				vim.lsp.config("eslint", {
					on_attach = function(client, bufnr)
						on_attach(client, bufnr)
						vim.api.nvim_create_autocmd("BufWritePre", {
							buffer = bufnr,
							command = "EslintFixAll",
						})
					end,
					capabilities = caps,
					filetypes = {
						"javascript",
						"javascriptreact",
						"javascript.jsx",
						"typescript",
						"typescriptreact",
						"typescript.tsx",
					},
					root_markers = {
						".eslintrc",
						".eslintrc.js",
						".eslintrc.cjs",
						".eslintrc.json",
						"eslint.config.js",
						"eslint.config.mjs",
						"package.json",
						".git",
					},
				})
				vim.lsp.enable("eslint")
			end

			-- Nushell
			if vim.fn.executable("nu") == 1 then
				vim.lsp.config("nushell", {
					on_attach = on_attach,
					capabilities = caps,
					cmd = { "nu", "--lsp" },
					filetypes = { "nu" },
				})
				vim.lsp.enable("nushell")
			end
		end,
	},
}
