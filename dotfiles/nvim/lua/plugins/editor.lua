return {
	{
		"ibhagwan/fzf-lua",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = {
			{ "<leader>ff", "<cmd>FzfLua files<CR>", desc = "Find files" },
			{ "<leader>fg", "<cmd>FzfLua live_grep<CR>", desc = "Live grep" },
			{ "<leader>fb", "<cmd>FzfLua buffers<CR>", desc = "Buffers" },
			{ "<leader>fh", "<cmd>FzfLua help_tags<CR>", desc = "Help tags" },
		},
		opts = {
			defaults = { file_icons = true },
			winopts = { preview = { default = "bat" } },
			grep = {
				rg_opts = "--column --line-number --no-heading --color=always --smart-case --max-columns=4096",
			},
		},
	},

	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		build = ":TSUpdate",
		dependencies = {
			"nvim-treesitter/nvim-treesitter-textobjects",
		},
		config = function()
			local ensure_installed = {
				"lua",
				"rust",
				"toml",
				"markdown",
				"markdown_inline",
				"bash",
				"json",
				"yaml",
				"c",
				"cpp",
				"regex",
				"javascript",
				"typescript",
				"tsx",
				"jsdoc",
				"html",
				"css",
			}

            require("nvim-treesitter.install").compilers = {
                "clang"
            }

			require("nvim-treesitter").install(ensure_installed)

			vim.api.nvim_create_autocmd("FileType", {
				pattern = {
					"lua",
					"rust",
					"toml",
					"markdown",
					"bash",
					"json",
					"jsonc",
					"yaml",
					"c",
					"cpp",
					"javascript",
					"javascriptreact",
					"typescript",
					"typescriptreact",
					"html",
					"css",
				},
				callback = function(ev)
					if pcall(vim.treesitter.start, ev.buf) then
						vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
					end
				end,
			})

			require("nvim-treesitter-textobjects").setup({
				select = { lookahead = true },
				move = { set_jumps = true },
			})

			local select = require("nvim-treesitter-textobjects.select")
			local move = require("nvim-treesitter-textobjects.move")
			local swap = require("nvim-treesitter-textobjects.swap")
			local function map(mode, keys, fn, desc)
				vim.keymap.set(mode, keys, fn, { desc = desc })
			end

			map({ "x", "o" }, "af", function()
				select.select_textobject("@function.outer")
			end, "Select outer function")
			map({ "x", "o" }, "if", function()
				select.select_textobject("@function.inner")
			end, "Select inner function")
			map({ "x", "o" }, "ac", function()
				select.select_textobject("@class.outer")
			end, "Select outer class")
			map({ "x", "o" }, "ic", function()
				select.select_textobject("@class.inner")
			end, "Select inner class")
			map({ "x", "o" }, "aa", function()
				select.select_textobject("@parameter.outer")
			end, "Select outer parameter")
			map({ "x", "o" }, "ia", function()
				select.select_textobject("@parameter.inner")
			end, "Select inner parameter")
			map({ "x", "o" }, "al", function()
				select.select_textobject("@loop.outer")
			end, "Select outer loop")
			map({ "x", "o" }, "il", function()
				select.select_textobject("@loop.inner")
			end, "Select inner loop")
			map({ "x", "o" }, "ab", function()
				select.select_textobject("@block.outer")
			end, "Select outer block")
			map({ "x", "o" }, "ib", function()
				select.select_textobject("@block.inner")
			end, "Select inner block")

			map({ "n", "x", "o" }, "]f", function()
				move.goto_next_start({ "@function.outer" })
			end, "Next function start")
			map({ "n", "x", "o" }, "]c", function()
				move.goto_next_start({ "@class.outer" })
			end, "Next class start")
			map({ "n", "x", "o" }, "]F", function()
				move.goto_next_end({ "@function.outer" })
			end, "Next function end")
			map({ "n", "x", "o" }, "]C", function()
				move.goto_next_end({ "@class.outer" })
			end, "Next class end")
			map({ "n", "x", "o" }, "[f", function()
				move.goto_previous_start({ "@function.outer" })
			end, "Previous function start")
			map({ "n", "x", "o" }, "[c", function()
				move.goto_previous_start({ "@class.outer" })
			end, "Previous class start")
			map({ "n", "x", "o" }, "[F", function()
				move.goto_previous_end({ "@function.outer" })
			end, "Previous function end")
			map({ "n", "x", "o" }, "[C", function()
				move.goto_previous_end({ "@class.outer" })
			end, "Previous class end")

			map("n", "<leader>sn", function()
				swap.swap_next("@parameter.inner")
			end, "Swap next parameter")
			map("n", "<leader>sp", function()
				swap.swap_previous("@parameter.inner")
			end, "Swap previous parameter")
		end,
	},

	{
		"nvim-treesitter/nvim-treesitter-context",
		event = "BufReadPre",
		opts = {
			max_lines = 3,
			trim_scope = "outer",
		},
	},

	{
		"terryma/vim-expand-region",
		keys = {
			{ "+", "<Plug>(expand_region_expand)", mode = { "n", "v" }, desc = "Expand region" },
			{ "_", "<Plug>(expand_region_shrink)", mode = { "v" }, desc = "Shrink region" },
		},
	},

	{
		"numToStr/Comment.nvim",
		event = "BufReadPre",
		opts = {},
	},

	{
		"lewis6991/gitsigns.nvim",
		event = "BufReadPre",
		opts = {
			signs = {
				add = { text = "▎" },
				change = { text = "▎" },
				delete = { text = "" },
			},
			current_line_blame = false,
		},
		keys = {
			{ "<leader>gb", "<cmd>Gitsigns blame_line<CR>", desc = "Git blame line" },
			{ "<leader>gB", "<cmd>Gitsigns toggle_current_line_blame<CR>", desc = "Toggle line blame" },
		},
	},

	{
		"diogo464/hotreload.nvim",
		opts = {}, -- Uses fs_event watchers by default
	},

	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {},
	},

	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {},
	},

	{
		"mrjones2014/smart-splits.nvim",
		event = "VeryLazy",
		config = function()
			local s = require("smart-splits")
			-- resize
			vim.keymap.set("n", "<leader>wk", s.resize_up, { desc = "Resize up" })
			vim.keymap.set("n", "<leader>wj", s.resize_down, { desc = "Resize down" })
			vim.keymap.set("n", "<leader>wh", s.resize_left, { desc = "Resize left" })
			vim.keymap.set("n", "<leader>wl", s.resize_right, { desc = "Resize right" })
			vim.keymap.set("n", "<leader>w=", "<C-w>=", { desc = "Equalize windows" })
			-- window move
			vim.keymap.set({ "n", "t" }, "<C-Left>", "<C-w>h", { desc = "Move to left window" })
			vim.keymap.set({ "n", "t" }, "<C-Down>", "<C-w>j", { desc = "Move to lower window" })
			vim.keymap.set({ "n", "t" }, "<C-Up>", "<C-w>k", { desc = "Move to upper window" })
			vim.keymap.set({ "n", "t" }, "<C-Right>", "<C-w>l", { desc = "Move to right window" })
		end,
	},

	-- Error Lens: inline diagnostics on same line
	{
		"rachartier/tiny-inline-diagnostic.nvim",
		event = "LspAttach",
		priority = 1000,
		config = function()
			require("tiny-inline-diagnostic").setup({
				preset = "modern",
				options = {
					show_source = true,
					throttle = 20,
					softwrap = 30,
				},
			})
			vim.diagnostic.config({ virtual_text = false })
		end,
	},

	{
		"kevinhwang91/nvim-ufo",
		dependencies = { "kevinhwang91/promise-async" },
		event = "BufReadPost",
		keys = {
			{
				"zO",
				function()
					require("ufo").openFold()
				end,
				desc = "Open current fold",
			},
			{
				"zOA",
				function()
					require("ufo").openAllFolds()
				end,
				desc = "Open all folds",
			},
			{
				"zC",
				function()
					require("ufo").closeFold()
				end,
				desc = "Close current fold",
			},
			{
				"zCA",
				function()
					require("ufo").closeAllFolds()
				end,
				desc = "Close all folds",
			},
			{
				"zP",
				function()
					local winid = require("ufo").peekFoldedLinesUnderCursor()
					if not winid then
						vim.lsp.buf.hover()
					end
				end,
				desc = "Peek fold",
			},
		},
		opts = {
			provider_selector = function()
				return { "lsp", "indent" }
			end,
			fold_virt_text_handler = function(virtText, lnum, endLnum, width, truncate)
				local newVirtText = {}
				local suffix = ("  %d lines"):format(endLnum - lnum)
				local sufWidth = vim.fn.strdisplaywidth(suffix)
				local targetWidth = width - sufWidth
				local curWidth = 0
				for _, chunk in ipairs(virtText) do
					local chunkText = chunk[1]
					local chunkWidth = vim.fn.strdisplaywidth(chunkText)
					if targetWidth > curWidth + chunkWidth then
						table.insert(newVirtText, chunk)
					else
						chunkText = truncate(chunkText, targetWidth - curWidth)
						table.insert(newVirtText, { chunkText, chunk[2] })
						chunkWidth = vim.fn.strdisplaywidth(chunkText)
						if curWidth + chunkWidth < targetWidth then
							suffix = suffix .. (" "):rep(targetWidth - curWidth - chunkWidth)
						end
						break
					end
					curWidth = curWidth + chunkWidth
				end
				table.insert(newVirtText, { suffix, "Comment" })
				return newVirtText
			end,
		},
	},

	{
		"OXY2DEV/markview.nvim",
		ft = { "markdown", "markdown_inline" },
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		keys = {
			{ "<leader>mp", "<cmd>Markview toggle<CR>", ft = "markdown", desc = "Markdown preview toggle" },
			{ "<leader>ms", "<cmd>Markview splitToggle<CR>", ft = "markdown", desc = "Markdown split preview" },
		},
		opts = {
			preview = {
				modes = { "n", "no", "c" },
				hybrid_modes = { "i", "v" },
				icon_provider = "",
				splitview_winopts = {
					split = "right",
				},
			},
			markdown = {
				headings = {
					enable = true,
					shift_width = 0,

					heading_1 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH1",
					},
					heading_2 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH2",
					},
					heading_3 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH3",
					},
					heading_4 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH4",
					},
					heading_5 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH5",
					},
					heading_6 = {
						style = "icon",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH6",
					},
					setext_1 = {
						style = "decorated",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH1",
						border = "─",
						border_hl = "MarkviewVSCodeBorder",
					},
					setext_2 = {
						style = "decorated",
						icon = "",
						sign = "",
						hl = "MarkviewVSCodeH2",
						border = "─",
						border_hl = "MarkviewVSCodeBorder",
					},
				},

				code_blocks = {
					enable = true,
					style = "block",
					sign = false,
					min_width = 60,
					pad_amount = 2,
					pad_char = " ",
					label_direction = "right",
					label_hl = "MarkviewVSCodeCodeLabel",
					border_hl = "MarkviewVSCodeCode",
					info_hl = "MarkviewVSCodeCodeLabel",
					default = {
						block_hl = "MarkviewVSCodeCode",
						pad_hl = "MarkviewVSCodeCode",
					},
				},

				block_quotes = {
					enable = true,
					wrap = true,
					default = {
						border = "▎",
						border_hl = "MarkviewVSCodeQuoteBorder",
						line_hl = "MarkviewVSCodeQuoteBg",
					},
				},

				horizontal_rules = {
					enable = true,
					parts = {
						{
							type = "repeating",
							direction = "left",
							repeat_amount = function(buffer)
								local utils = require("markview.utils")
								local win = utils.buf_getwin(buffer)
								if not win then
									return vim.o.columns
								end
								local width = vim.api.nvim_win_get_width(win)
								local textoff = vim.fn.getwininfo(win)[1].textoff
								return math.max(1, width - textoff)
							end,
							text = "─",
							hl = "MarkviewVSCodeBorder",
						},
					},
				},

				list_items = {
					enable = true,
					wrap = true,
					shift_width = 2,
					marker_minus = {
						add_padding = true,
						conceal_on_checkboxes = true,
						text = "-",
						hl = "MarkviewVSCodeList",
					},
					marker_plus = {
						add_padding = true,
						conceal_on_checkboxes = true,
						text = "-",
						hl = "MarkviewVSCodeList",
					},
					marker_star = {
						add_padding = true,
						conceal_on_checkboxes = true,
						text = "-",
						hl = "MarkviewVSCodeList",
					},
					marker_dot = {
						add_padding = true,
						conceal_on_checkboxes = true,
						hl = "MarkviewVSCodeList",
					},
					marker_parenthesis = {
						add_padding = true,
						conceal_on_checkboxes = true,
						hl = "MarkviewVSCodeList",
					},
				},

				tables = {
					enable = true,
					block_decorator = false,
					use_virt_lines = false,
					parts = {
						top = { " ", " ", " ", " " },
						header = { " ", " ", " " },
						separator = { "─", "─", "─", "─" },
						row = { " ", " ", " " },
						bottom = { " ", " ", " ", " " },
						overlap = { "─", "─", "─", "─" },
						align_left = "─",
						align_right = "─",
						align_center = { "─", "─" },
					},
					hl = {
						top = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						header = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						separator = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						row = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						bottom = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						overlap = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
						align_left = "MarkviewVSCodeTableBorder",
						align_right = "MarkviewVSCodeTableBorder",
						align_center = { "MarkviewVSCodeTableBorder", "MarkviewVSCodeTableBorder" },
					},
				},

				reference_definitions = {
					enable = true,
					default = { icon = "", hl = "MarkviewVSCodeLink" },
					[".*"] = { priority = 9999, icon = "", hl = "MarkviewVSCodeLink" },
				},
			},
			markdown_inline = {
				inline_codes = {
					enable = true,
					hl = "MarkviewVSCodeInlineCode",
					padding_left = "",
					padding_right = "",
				},
				checkboxes = {
					enable = true,
					checked = {
						text = "",
						hl = "MarkviewVSCodeCheckChecked",
						scope_hl = "Normal",
					},
					unchecked = {
						text = "",
						hl = "MarkviewVSCodeCheckUnchecked",
						scope_hl = "Normal",
					},
				},
				hyperlinks = {
					enable = true,
					default = { icon = "", hl = "MarkviewVSCodeLink" },
					[".*"] = { priority = 9999, icon = "", hl = "MarkviewVSCodeLink" },
				},
				uri_autolinks = {
					enable = true,
					default = { icon = "", hl = "MarkviewVSCodeLink" },
					[".*"] = { priority = 9999, icon = "", hl = "MarkviewVSCodeLink" },
				},
				emails = {
					enable = true,
					default = { icon = "", hl = "MarkviewVSCodeLink" },
					[".*"] = { priority = 9999, icon = "", hl = "MarkviewVSCodeLink" },
				},
			},
		},
		config = function(_, opts)
			local function apply_vscode_highlights()
				local hls = {
					MarkviewVSCodeH1 = { fg = "#e6edf3", bold = true, underline = true, sp = "#454c59" },
					MarkviewVSCodeH2 = { fg = "#d8dee9", bold = true, underline = true, sp = "#30363f" },
					MarkviewVSCodeH3 = { fg = "#c5cdd9", bold = true },
					MarkviewVSCodeH4 = { fg = "#b5becb", bold = true },
					MarkviewVSCodeH5 = { fg = "#9ea7b6", bold = true },
					MarkviewVSCodeH6 = { fg = "#7a818e", bold = true },
					MarkviewVSCodeBorder = { fg = "#3e4451" },
					MarkviewVSCodeCode = { bg = "#16191e" },
					MarkviewVSCodeCodeLabel = { fg = "#636b78", bg = "#16191e", italic = true },
					MarkviewVSCodeInlineCode = { fg = "#d7ba7d", bg = "#262b33" },
					MarkviewVSCodeQuoteBorder = { fg = "#007acc", bg = "#242931" },
					MarkviewVSCodeQuoteBg = { bg = "#242931" },
					MarkviewVSCodeLink = { fg = "#4fa6ed", underline = true },
					MarkviewVSCodeList = { fg = "#a0a8b7" },
					MarkviewVSCodeCheckChecked = { fg = "#4fa6ed" },
					MarkviewVSCodeCheckUnchecked = { fg = "#636b78" },
					MarkviewVSCodeTableBorder = { fg = "#3e4451" },
				}
				for name, val in pairs(hls) do
					vim.api.nvim_set_hl(0, name, val)
				end
			end

			require("markview").setup(opts)
			apply_vscode_highlights()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("MarkviewVSCodeHighlights", { clear = true }),
				callback = apply_vscode_highlights,
			})
		end,
	},
}
