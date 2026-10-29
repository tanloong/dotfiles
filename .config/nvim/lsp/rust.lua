return {
	cmd = { "rust-analyzer" },
	filetypes = { "rust" },
	root_markers = { {".git", "Cargo.lock", "README.md"} },
	settings = {
		["rust-analyzer"] = {
			check = {
				command = "check",
				invocationLocation = "workspace",
				features = "all",
			},
			diagnostics = {
				enable = true,
				styleLints = { enable = true },
				experimental = { enable = true },
			},
			rustfmt = { rangeFormatting = { enable = true } },
		},
	},
}
