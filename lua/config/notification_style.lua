local M = {}
local api = vim.api
local labels = { WARN = '警告', ERROR = '错误' }

-- 使用 Moon 预览的配色；切换其他主题时由该主题接管通知高亮。
local function moon_colors()
  if vim.g.colors_name ~= 'tokyonight-moon' then return end
  local bg, fg = '#1e2030', '#c8d3f5'
  for level, colors in pairs({
    INFO = { '#82aaff', '#394b70' }, WARN = { '#ffc777', '#927853' }, ERROR = { '#ff757f', '#98545e' },
  }) do
    for part, color in pairs({ Body = fg, Icon = colors[1], Title = colors[1], Border = colors[2] }) do
      api.nvim_set_hl(0, 'Notify' .. level .. part, { fg = color, bg = bg })
    end
  end
end

local function render(buf, note, hl)
  local lines = vim.deepcopy(note.message)
  local label = labels[note.level]
  local repeats = note.duplicates and (' ×' .. #note.duplicates) or ''
  local frame = { border = 'none' }
  if label then
    local source = note.title[1] or ''
    local title = ' ' .. note.icon .. ' ' .. label .. (source ~= '' and (' · ' .. source) or '') .. repeats .. ' '
    frame = { border = 'rounded', title = { { title, hl.title } }, title_pos = 'left' }
    -- 插件按正文测宽；给最后一行补足标题所需的显示列，保留连续的多行正文。
    local last = math.max(1, #lines)
    lines[last] = (lines[last] or '') .. string.rep(' ', math.max(0, vim.fn.strdisplaywidth(title) - vim.fn.strdisplaywidth(lines[last] or '')))
  else
    lines[1] = ' ' .. note.icon .. ' ' .. (lines[1] or '')
    lines[#lines] = lines[#lines] .. repeats .. ' '
  end
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if not label then
    api.nvim_buf_set_extmark(buf, require('notify.render.base').namespace(), 0, 1, {
      end_col = 1 + #note.icon, hl_group = hl.icon, priority = 150,
    })
  end
  vim.b[buf].notify_frame = frame
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 then api.nvim_win_set_config(win, frame) end -- replace 更新已有通知
end

function M.setup()
  require('notify').setup({
    stages = 'fade', timeout = 3000, minimum_width = 1,
    icons = { INFO = 'ⓘ', WARN = '△', ERROR = '×' },
    render = render,
    on_open = function(win)
      local frame = vim.b[api.nvim_win_get_buf(win)].notify_frame
      if frame then api.nvim_win_set_config(win, frame) end
    end,
  })
  moon_colors()
  api.nvim_create_autocmd('ColorScheme', {
    group = api.nvim_create_augroup('NotifyMoonStyle', { clear = true }), callback = moon_colors,
  })
end

return M
