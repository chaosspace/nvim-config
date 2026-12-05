-- 隔离运行：nvim --headless -u NONE -l tests/function_navigation.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local lazy = vim.fn.stdpath("data") .. "/lazy/"
vim.opt.rtp:prepend(root)
if vim.env.NVIM_FUNCTION_TEST_LAZY == "1" then
  -- 额外验证真实 lazy 依赖加载顺序，不加载其他插件或运行安装、更新。
  vim.opt.rtp:prepend(lazy .. "lazy.nvim")
  vim.go.loadplugins = true
  require("lazy").setup({
    spec = require("plugins.treesitter"),
    install = { missing = false },
    checker = { enabled = false },
    change_detection = { enabled = false },
    lockfile = root .. "/lazy-lock.json",
  })
  require("lazy").load({ plugins = { "nvim-treesitter" } })
else
  vim.opt.rtp:append(lazy .. "nvim-treesitter")
  if vim.fn.isdirectory(lazy .. "nvim-treesitter-textobjects") == 1 then
    vim.opt.rtp:append(lazy .. "nvim-treesitter-textobjects")
  end
  vim.cmd("runtime plugin/nvim-treesitter.lua")
  vim.cmd("runtime plugin/nvim-treesitter-textobjects.vim")
  require("config.treesitter")
end
vim.opt.foldenable = false

local passed, failed = 0, 0
local function check(name, callback)
  local ok, err = pcall(callback)
  if ok then
    passed = passed + 1
    print("PASS " .. name)
  else
    failed = failed + 1
    print("FAIL " .. name .. ": " .. tostring(err))
  end
end
local function equal(actual, expected)
  assert(vim.deep_equal(actual, expected), "expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual))
end
local function keys(sequence)
  vim.v.errmsg = ""
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(sequence, true, false, true), "xt", false)
  equal(vim.v.errmsg, "")
end
local function fixture(lang, lines)
  vim.cmd("enew!")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.bo.filetype = lang
  local parser = vim.treesitter.get_parser(0, lang)
  local tree = parser:parse()[1]
  assert(tree and not tree:root():has_error(), "真实 parser 必须完整解析样本")
  print("PARSER " .. lang .. " " .. vim.inspect(vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", true)))
end

local function navigation(lang, lines, functions)
  fixture(lang, lines)
  check(lang .. " 四键确由插件映射且不增加类或模块导航", function()
    for _, key in ipairs({ "]m", "[m", "]M", "[M" }) do
      local mapping = vim.fn.maparg(key, "n", false, true)
      assert(mapping.callback and mapping.buffer == 1, key .. " 必须是插件 buffer-local 映射，不能使用原生跳转")
    end
    for _, key in ipairs({ "]]", "[[", "][", "[]" }) do
      equal(vim.fn.maparg(key, "n"), "")
    end
  end)
  for index, fn in ipairs(functions) do
    local cases = {
      { "]m", index == 1 and { 1, 0 } or functions[index - 1].start, fn.start },
      { "[m", index == #functions and { #lines, 0 } or functions[index + 1].start, fn.start },
      { "]M", index == 1 and { 1, 0 } or functions[index - 1].finish, fn.finish },
      { "[M", index == #functions and { #lines, 0 } or functions[index + 1].finish, fn.finish },
    }
    for _, case in ipairs(cases) do
      check(lang .. " " .. fn.name .. " " .. case[1] .. " 精确边界与 Ctrl-o 返回", function()
        vim.api.nvim_win_set_cursor(0, case[2])
        vim.cmd("clearjumps")
        keys(case[1])
        equal(vim.api.nvim_win_get_cursor(0), case[3])
        keys("<C-o>")
        equal(vim.api.nvim_win_get_cursor(0), case[2])
      end)
    end
  end
end

navigation("typescript", {
  "// 文件起点",
  "function first() {", "  return 1;", "}",
  "const arrow = () => {", "  return 2;", "};",
  "class Box {", "  method() {", "    return 3;", "  }", "}",
  "// 文件终点",
}, {
  { name = "function", start = { 2, 0 }, finish = { 4, 0 } },
  { name = "arrow", start = { 5, #"const arrow = " }, finish = { 7, 0 } },
  { name = "class method", start = { 9, 2 }, finish = { 11, 2 } },
})
navigation("rust", {
  "// 文件起点",
  "fn first() -> u32 {", "  1", "}",
  "struct Box;", "impl Box {", "  fn method(&self) -> u32 {", "    2", "  }", "}",
  "mod inner {", "  pub fn nested() {", "    if true { let _ = 1; }", "  }", "}",
  "// 文件终点",
}, {
  { name = "fn", start = { 2, 0 }, finish = { 4, 0 } },
  { name = "impl method", start = { 7, 2 }, finish = { 9, 2 } },
  { name = "module fn", start = { 12, 2 }, finish = { 14, 2 } },
})
check("set_jumps 开启且既有高亮、缩进和增量选择配置保留", function()
  local configs = require("nvim-treesitter.configs")
  equal(configs.get_module("textobjects.move").set_jumps, true)
  equal(configs.get_module("highlight").enable, true)
  equal(configs.get_module("indent").enable, false)
  equal(configs.get_module("incremental_selection").enable, true)
end)
if #vim.api.nvim_get_runtime_file("parser/tsx.so", true) == 0 then
  print("SKIP TSX：未安装可选 parser，不触发安装")
end
print(string.format("RESULT %d passed, %d failed", passed, failed))
vim.cmd(failed == 0 and "qa!" or "cquit 1")
