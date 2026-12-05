-- 运行：nvim --headless -u NONE -i NONE -l tests/markdown_injections.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local lazy = vim.fn.stdpath("data") .. "/lazy/"
vim.opt.rtp:prepend(root)
vim.opt.rtp:prepend(lazy .. "nvim-treesitter")
vim.opt.rtp:prepend(lazy .. "nvim-treesitter-textobjects")
vim.cmd("runtime plugin/nvim-treesitter.lua")
require("config.treesitter")

local function check(lines, expected)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local parser = vim.treesitter.get_parser(buf, "markdown")
  assert(parser:parse(true)[1])
  local langs = vim.tbl_keys(parser:children())
  table.sort(langs)
  assert(vim.deep_equal(langs, expected), vim.inspect(langs))
  vim.api.nvim_buf_delete(buf, { force = true })
end

check({ "# PRD", "", "正文" }, { "markdown_inline" })
check({ "```", "hello", "```" }, {})
check({ "```lua", "return 1", "```" }, { "lua" })
print("PASS Markdown 正文、无标签代码块、Lua 代码块")
