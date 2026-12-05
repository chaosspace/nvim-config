-- 每个 case 在独立 Neovim 进程中运行，避免窗口和备用文件状态互相影响。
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
  vim.api.nvim_buf_set_name(b,root..'/tests/'..name..'-placement-fixture.ts')
  vim.api.nvim_buf_set_lines(b,0,-1,false,{name});vim.bo[b].modified=false
  return b
end
local function press(side)
  local key = ({ left='h', down='j', up='k', right='l' })[side]
  assert(key, '未知方向 ' .. tostring(side))
  assert(type(vim.fn.maparg('<leader>b'..key,'n',false,true).callback)=='function','缺少映射')
  vim.v.errmsg='';vim.api.nvim_feedkeys(' b'..key,'xt',false);assert(vim.v.errmsg=='',vim.v.errmsg)
end
local function layout()
  local wins=vim.api.nvim_tabpage_list_wins(0)
  table.sort(wins,function(x,y) return vim.api.nvim_win_get_position(x)[2]<vim.api.nvim_win_get_position(y)[2] end)
  local bufs={};for _,w in ipairs(wins) do bufs[#bufs+1]=vim.api.nvim_win_get_buf(w) end
  return bufs
end
local function equal(a,b) assert(vim.deep_equal(a,b),'期望 '..vim.inspect(b)..'，实际 '..vim.inspect(a)) end
local function pair()
  local a,b=buffer('A'),buffer('B');vim.api.nvim_set_current_buf(a);vim.api.nvim_set_current_buf(b);return a,b
end
local tests={}
function tests.single_left()
  local a,b=pair();press('left');equal(layout(),{b,a});equal(vim.api.nvim_get_current_buf(),b)
end
function tests.repeat_and_reverse()
  local a,b=pair();press('right');press('right');equal(layout(),{a,b})
  press('left');equal(layout(),{b,a});press('left');equal(layout(),{b,a});equal(vim.api.nvim_get_current_buf(),b)
end
function tests.sv_right()
  local a,b=pair();vim.cmd.vsplit();press('right');equal(layout(),{a,b});equal(vim.api.nvim_get_current_buf(),b)
end
function tests.sv_left()
  local a,b=pair();vim.cmd.vsplit();press('left');equal(layout(),{b,a});equal(vim.api.nvim_get_current_buf(),b)
end
local function reuse(side,dirty)
  local a,b=pair();local source=vim.api.nvim_get_current_win();local c=buffer('C')
  vim.cmd(side=='right' and 'rightbelow vsplit' or 'leftabove vsplit');vim.api.nvim_set_current_buf(c);vim.api.nvim_set_current_win(source)
  if dirty then vim.api.nvim_buf_set_lines(c,0,-1,false,{'C 未保存'}) end
  press(side);equal(layout(),side=='right' and {a,b} or {b,a});equal(vim.api.nvim_get_current_buf(),b)
  assert(vim.api.nvim_buf_is_loaded(c),'C必须保留')
  if dirty then equal(vim.api.nvim_buf_get_lines(c,0,-1,false),{'C 未保存'});assert(vim.bo[c].modified) end
end
function tests.reuse_right() reuse('right',false) end
function tests.reuse_left() reuse('left',false) end
function tests.dirty_target() reuse('right',true) end
function tests.dirty_current_and_alternate()
  local a,b=pair();vim.api.nvim_buf_set_lines(a,0,-1,false,{'A 未保存'})
  vim.api.nvim_buf_set_lines(b,0,-1,false,{'B 未保存','第二行'});vim.api.nvim_win_set_cursor(0,{2,3})
  press('right');equal(layout(),{a,b});equal(vim.api.nvim_win_get_cursor(0),{2,3})
  equal(vim.api.nvim_buf_get_lines(a,0,-1,false),{'A 未保存'})
  equal(vim.api.nvim_buf_get_lines(b,0,-1,false),{'B 未保存','第二行'});assert(vim.bo[a].modified and vim.bo[b].modified)
end
function tests.no_alternate()
  local b=buffer('B');vim.api.nvim_set_current_buf(b);press('right')
  equal(#vim.api.nvim_tabpage_list_wins(0),1);equal(vim.api.nvim_get_current_buf(),b);assert(#notes>0)
end
function tests.sv_from_original()
  local a,b=pair();local original=vim.api.nvim_get_current_win();vim.cmd.vsplit()
  vim.api.nvim_set_current_win(original);press('right');equal(layout(),{a,b});equal(vim.api.nvim_get_current_buf(),b)
end
function tests.three_windows()
  local a,b=pair();local original=vim.api.nvim_get_current_win();local c,d=buffer('C'),buffer('D')
  vim.cmd('rightbelow vsplit');vim.api.nvim_set_current_buf(c)
  vim.cmd('rightbelow vsplit');vim.api.nvim_set_current_buf(d)
  vim.api.nvim_set_current_win(original);press('right')
  equal(layout(),{a,b,d});equal(vim.api.nvim_get_current_buf(),b);assert(vim.api.nvim_buf_is_loaded(c))
end
function tests.special_current()
  local p=vim.api.nvim_create_buf(false,true);vim.bo[p].buftype='nofile';vim.api.nvim_set_current_buf(p)
  press('left');equal(#vim.api.nvim_tabpage_list_wins(0),1);equal(vim.api.nvim_get_current_buf(),p);assert(#notes>0)
end
function tests.special_neighbor()
  local a,b=pair();local source=vim.api.nvim_get_current_win();vim.cmd('leftabove vsplit')
  local panel=vim.api.nvim_get_current_win();local p=vim.api.nvim_create_buf(false,true)
  vim.bo[p].buftype='nofile';vim.api.nvim_set_current_buf(p);vim.api.nvim_set_current_win(source);press('left')
  equal(vim.api.nvim_win_get_buf(panel),p);equal(vim.api.nvim_get_current_buf(),b);equal(#vim.api.nvim_tabpage_list_wins(0),3)
end
local function protected_neighbor(option)
  local a,b=pair();local original=vim.api.nvim_get_current_win();local c=buffer('C')
  vim.cmd('rightbelow vsplit');local protected=vim.api.nvim_get_current_win();vim.api.nvim_set_current_buf(c)
  vim.wo[protected][option]=true
  vim.api.nvim_set_current_win(original);press('right')
  equal(vim.api.nvim_win_get_buf(protected),c);equal(vim.api.nvim_get_current_buf(),b)
  equal(#vim.api.nvim_tabpage_list_wins(0),3)
end
function tests.preview_neighbor() protected_neighbor('previewwindow') end
function tests.fixed_neighbor() protected_neighbor('winfixbuf') end
function tests.wipe_target()
  local a,b=pair();local source=vim.api.nvim_get_current_win();local c=buffer('C')
  vim.cmd('rightbelow vsplit');vim.api.nvim_set_current_buf(c);vim.bo[c].bufhidden='wipe'
  vim.api.nvim_set_current_win(source);local before=layout();press('right')
  equal(layout(),before);assert(vim.api.nvim_buf_is_valid(c));assert(#notes>0)
end
local name=arg[1];assert(tests[name],'未知测试 '..tostring(name));tests[name]();print('PASS '..name)
vim.cmd('qa!')
