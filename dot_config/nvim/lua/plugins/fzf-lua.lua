return {
	{
		"ibhagwan/fzf-lua",
		cmd = { "FzfLua" },
		keys = {
			{ "<leader>ff", "<cmd>FzfLua files<CR>", mode = "n", desc = "Find files" },
			{ "<leader>fg", "<cmd>FzfLua live_grep<CR>", mode = "n", desc = "Live grep" },
			{ "<leader>fb", "<cmd>FzfLua buffers<CR>", mode = "n", desc = "Find buffers" },
			{ "<leader>fh", "<cmd>FzfLua helptags<CR>", mode = "n", desc = "Help tags" },
		},
		opts = function()
			local centered_width = vim.g.centered_window_width or 80
			local max_width = math.max(60, vim.o.columns - 4)

			return {
				winopts = {
					width = math.min(centered_width, max_width),
					height = 0.85,
					row = 0.5,
					col = 0.5,
					border = "rounded",
				},
			}
		end,
	},
	{ "nvim-tree/nvim-web-devicons", lazy = true },
}
