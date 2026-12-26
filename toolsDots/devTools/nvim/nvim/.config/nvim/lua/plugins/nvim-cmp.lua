-- Keep the cmp-emoji source alongside Blink's native completion sources.
return {
	"saghen/blink.cmp",
	dependencies = {
		{ "saghen/blink.compat", version = "*", opts = {} },
		"hrsh7th/cmp-emoji",
	},
	opts = {
		sources = { compat = { "emoji" } },
	},
}
