local running
local spinner = { "⣾", "⣽", "⣻", "⢿", "⡿", "⣟", "⣯", "⣷" }

local errorformat = table.concat({
  "%DEntering directory %f",
  "%E%f:%l: error: %m",
  "%W%f:%l: warning: %m",
  "%Ee: file://%f:%l:%c %m",
  "%Ww: file://%f:%l:%c %m",
  "%Ee: %f:%l:%c %m",
  "%Ww: %f:%l:%c %m",
  "%Ee: %f: (%l\\, %c): %m",
  "%Ww: %f: (%l\\, %c): %m",
  "%-G%.%#",
}, ",")

local function parse(output, root)
  local lines = vim.split(output:gsub("\27%[[0-9;]*m", ""), "\n", { plain = true })
  local parse_lines = { "Entering directory " .. root }
  vim.list_extend(parse_lines, lines)
  local items = vim.tbl_filter(function(item)
    return item.valid == 1 and item.type == "E"
  end, vim.fn.getqflist({ lines = parse_lines, efm = errorformat }).items)
  return items, lines
end

local function open_quickfix()
  local win = vim.api.nvim_get_current_win()
  vim.cmd("botright copen")
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_set_current_win(win)
  end
end

vim.api.nvim_create_user_command("GRDL", function()
  if running then
    vim.notify("Gradle is already running.", vim.log.levels.WARN)
    return
  end

  local name = vim.api.nvim_buf_get_name(0)
  local start = vim.bo.buftype == "" and name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
  local root = vim.fs.root(start, { "gradlew" }) or vim.fs.root(vim.fn.getcwd(), { "gradlew" })
  if not root then
    vim.notify("No Gradle wrapper found.", vim.log.levels.ERROR)
    return
  end

  -- Compile what is on disk, including edits in other project buffers.
  vim.cmd("wall")
  local cmd = { root .. "/gradlew", "--console=plain", "classes" }
  local label = "Gradle classes"
  local state = {}
  running = state
  local timer = assert(vim.uv.new_timer())
  local frame = 0
  local function stop_progress()
    timer:stop()
    timer:close()
    vim.api.nvim_echo({ { "", "Normal" } }, false, {})
  end
  timer:start(0, 100, vim.schedule_wrap(function()
    if running ~= state then
      return
    end
    frame = frame % #spinner + 1
    vim.api.nvim_echo({ { spinner[frame] .. " " .. label, "MoreMsg" } }, false, {})
  end))

  local ok, err = pcall(vim.system, cmd, {
    cwd = root,
    text = true,
  }, vim.schedule_wrap(function(result)
    stop_progress()
    running = nil
    local items, lines = parse((result.stdout or "") .. "\n" .. (result.stderr or ""), root)
    if result.code ~= 0 and #items == 0 then
      -- Keep configuration/dependency failures visible rather than reporting
      -- an empty compiler-error list as success.
      for _, line in ipairs(lines) do
        if vim.trim(line) ~= "" then
          items[#items + 1] = { text = line, valid = 0 }
        end
      end
      if #items == 0 then
        items = { { text = "Gradle exited with code " .. result.code .. ".", valid = 0 } }
      end
    end
    vim.fn.setqflist({}, " ", { title = label, items = items })
    if #items > 0 then
      open_quickfix()
    end
    if result.code == 0 then
      vim.notify(label .. " finished successfully.")
    else
      vim.notify(label .. " failed. See quickfix.", vim.log.levels.ERROR)
    end
  end))
  if not ok then
    stop_progress()
    running = nil
    vim.notify("Could not start Gradle: " .. tostring(err), vim.log.levels.ERROR)
    return
  end
end, {
  desc = "Compile asynchronously with Gradle and populate quickfix",
})
