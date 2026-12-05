-- 验证上下摆放的真实映射、复用、未保存内容与重复操作。
local root=vim.fn.fnamemodify(debug.getinfo(1,'S').source:sub(2),':p:h:h')
vim.opt.rtp:prepend(root)
dofile(root..'/lua/config/keymaps.lua')
vim.o.hidden=false
vim.o.splitbelow=true
local notices={}
vim.notify=function(msg) notices[#notices+1]=msg end
local side=arg[1] or 'down'
local scenario=arg[2] or 'single'
local key=side=='up' and 'k' or 'j'
local function new(name)
  local b=vim.api.nvim_create_buf(true,false)
  vim.api.nvim_buf_set_name(b,root..'/tests/'..name..'-vertical-fixture.ts')
  vim.api.nvim_buf_set_lines(b,0,-1,false,{name});vim.bo[b].modified=false
  return b
end
local function press(k)
  assert(type(vim.fn.maparg('<leader>b'..k,'n',false,true).callback)=='function','缺少方向映射')
  vim.v.errmsg='';vim.api.nvim_feedkeys(' b'..k,'xt',false);assert(vim.v.errmsg=='',vim.v.errmsg)
end
local function equal(a,b) assert(vim.deep_equal(a,b),'期望 '..vim.inspect(b)..'，实际 '..vim.inspect(a)) end
local function rows()
  local wins=vim.api.nvim_tabpage_list_wins(0)
  table.sort(wins,function(x,y) return vim.api.nvim_win_get_position(x)[1]<vim.api.nvim_win_get_position(y)[1] end)
  local ids={};for _,w in ipairs(wins) do ids[#ids+1]=vim.api.nvim_win_get_buf(w) end
  return ids
end
assert(vim.fn.maparg('<leader>br','n')=='','旧 br 应移除')
local a,b
if scenario=='no_alternate' then
  b=new('B');vim.api.nvim_set_current_buf(b)
else
  a,b=new('A'),new('B');vim.api.nvim_set_current_buf(a);vim.api.nvim_set_current_buf(b)
end
local source=vim.api.nvim_get_current_win()
local c,protected
if scenario=='reuse' or scenario=='dirty_target' or scenario=='protected' then
  c=new('C');vim.cmd(side=='up' and 'leftabove split' or 'rightbelow split')
  protected=vim.api.nvim_get_current_win();vim.api.nvim_set_current_buf(c)
  if scenario=='dirty_target' then vim.api.nvim_buf_set_lines(c,0,-1,false,{'C 未保存'}) end
  if scenario=='protected' then vim.wo[protected].previewwindow=true end
  vim.api.nvim_set_current_win(source)
elseif scenario=='sh' then
  vim.api.nvim_feedkeys(' sh','xt',false)
elseif scenario=='dirty_source' then
  vim.api.nvim_buf_set_lines(a,0,-1,false,{'A 未保存'})
  vim.api.nvim_buf_set_lines(b,0,-1,false,{'B 未保存'})
end
press(key)
equal(vim.api.nvim_get_current_buf(),b)
if scenario=='no_alternate' then
  equal(#rows(),1);assert(#notices>0)
elseif scenario=='protected' then
  equal(#rows(),3);equal(vim.api.nvim_win_get_buf(protected),c)
else
  equal(vim.fn.winlayout()[1],'col')
  equal(rows(),side=='up' and {b,a} or {a,b})
  if c then assert(vim.api.nvim_buf_is_loaded(c)) end
  if scenario=='dirty_target' then equal(vim.api.nvim_buf_get_lines(c,0,-1,false),{'C 未保存'});assert(vim.bo[c].modified) end
  if scenario=='dirty_source' then
    equal(vim.api.nvim_buf_get_lines(a,0,-1,false),{'A 未保存'})
    equal(vim.api.nvim_buf_get_lines(b,0,-1,false),{'B 未保存'});assert(vim.bo[a].modified and vim.bo[b].modified)
  end
  press(key);equal(#rows(),2)
  local reverse=key=='j' and 'k' or 'j';press(reverse)
  equal(rows(),side=='up' and {a,b} or {b,a});equal(vim.api.nvim_get_current_buf(),b)
end
print('PASS '..side..' '..scenario)
vim.cmd('qa!')
