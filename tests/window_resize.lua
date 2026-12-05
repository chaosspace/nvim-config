-- 隔离运行：nvim --headless -u NONE -i NONE -l tests/window_resize.lua
local config=vim.fn.fnamemodify(debug.getinfo(1,'S').source:sub(2),':p:h:h')
dofile(config..'/lua/config/options.lua')
assert(vim.o.splitkeep == 'topline', '应使用原生 splitkeep=topline 保持缩放顶行')
dofile(config..'/lua/config/keymaps.lua')
dofile(config..'/lua/config/autocmds.lua')
local passed=0
local function press(key)
  vim.v.errmsg=''
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key,true,false,true),'xt',false)
  assert(vim.v.errmsg=='',vim.v.errmsg)
end
local function check(key,get,delta)
  local before=get(0);press(key);local after=get(0)
  assert(after==before+delta,key..' 尺寸变化不正确')
  passed=passed+1
  print('PASS '..key..' '..before..' -> '..after)
end
vim.cmd.vsplit()
check('<Left>',vim.api.nvim_win_get_width,-2)
check('<Right>',vim.api.nvim_win_get_width,2)
vim.cmd.split()
check('<Up>',vim.api.nvim_win_get_height,2)
check('<Down>',vim.api.nvim_win_get_height,-2)
local term=vim.api.nvim_create_buf(false,true)
vim.api.nvim_open_term(term,{})
vim.api.nvim_set_current_buf(term)
check('<Down>',vim.api.nvim_win_get_height,-2)
check('<Up>',vim.api.nvim_win_get_height,2)
vim.cmd('vertical resize +10')
local function sizes()
  local result={}
  for _,w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    result[w]={vim.api.nvim_win_get_width(w),vim.api.nvim_win_get_height(w)}
  end
  return result
end
local original=vim.api.nvim_get_current_win()
local before=sizes()
vim.api.nvim_exec_autocmds('VimResized',{})
assert(vim.deep_equal(sizes(),before),'VimResized 不应强制均分手动调整的窗口')
assert(vim.api.nvim_get_current_win()==original,'不能改变窗口焦点')
passed=passed+1
print('PASS VimResized 不强制均分，不改变焦点')
press(' se')
assert(vim.api.nvim_get_current_win()==original)
assert(not vim.deep_equal(sizes(),before),'空格 se 应仍能手动均分')
passed=passed+1
print('RESULT '..passed..' passed')
vim.cmd('qa!')
