return {
	{
		"NakLast/antigravity-cli.nvim",
		cmd = { "Antigravity" },
		keys = {
			{ "<M-w>", "<cmd>Antigravity<CR>", desc = "Toggle Antigravity", mode = { "n", "t" } },
		},
		opts = {
			cmd = "agy",
			style = "float", -- plugin default is "vsplit"
			width_ratio = 0.8,
			height_ratio = 0.8,
		},
		config = function(_, opts)
			require("antigravity").setup(opts)
			-- Semi-transparent float: initial open / re-show existing buffer
			vim.api.nvim_create_autocmd({ "TermOpen", "BufWinEnter" }, {
				pattern = "term://*:agy",
				callback = function()
					vim.wo.winblend = 10
				end,
			})
		end,
	},
}
