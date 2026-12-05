-- 隔离运行：nvim --headless -u NONE -i NONE -l tests/buffer_placement.lua
local root=vim.fn.fnamemodify(debug.getinfo(1,'S').source:sub(2),':p:h:h')
vim.opt.rtp:prepend(root)
dofile(root..'/lua/config/keymaps.lua')
vim.o.splitright=true
vim.o.splitbelow=true
vim.o.hidden=false
local notes={}
vim.notify=function(msg) notes[#notes+1]=msg end
local function buffer(name)
  local b=vim.api.nvim_create_buf(true,false)
  vim.api.nvim_buf_set_name(b, vim.fn.stdpath('config') .. '/tests/' .. name .. '-placement-fixture.ts')
  vim.api.nvim_buf_set_lines(b,0,-1,false,{name})
  vim.bo[b].modified=false
  return b
end
local a,b=buffer('A'),buffer('B')
vim.api.nvim_set_current_buf(a)
vim.api.nvim_set_current_buf(b)
local m=vim.fn.maparg('<leader>bl','n',false,true)
assert(type(m.callback)=='function','RED：缺少 <leader>bl 映射')
vim.api.nvim_feedkeys(' bl','xt',false)
local wins=vim.api.nvim_tabpage_list_wins(0)
table.sort(wins,function(x,y) return vim.api.nvim_win_get_position(x)[2]<vim.api.nvim_win_get_position(y)[2] end)
assert(#wins==2,'应只创建一个新窗口')
assert(vim.api.nvim_win_get_buf(wins[1])==a and vim.api.nvim_win_get_buf(wins[2])==b,'应左A右B')
assert(vim.api.nvim_get_current_buf()==b,'焦点应留在B')
print('PASS 单窗口 bl：左A右B，焦点B')
vim.cmd('qa!')
