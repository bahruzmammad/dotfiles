-- Reads use Wayland or tmux because unsupported OSC 52 queries block paste for ten seconds.
local clipboardModule = {}

local function readProcessLines(processId, fileName)
  local success, lines = pcall(vim.fn.readfile, "/proc/" .. processId .. "/" .. fileName)
  return success and lines or {}
end

local function readParentProcessId(processId)
  for _, line in ipairs(readProcessLines(processId, "status")) do
    local parentProcessId = line:match("^PPid:%s+(%d+)")
    if parentProcessId then
      return tonumber(parentProcessId)
    end
  end
end

local function hasAncestorProcessNamed(processName)
  local processId = vim.fn.getpid()

  for _ = 1, 16 do
    local parentProcessId = readParentProcessId(processId)
    if not parentProcessId or parentProcessId <= 1 then
      return false
    end

    local processCommand = readProcessLines(parentProcessId, "comm")[1] or ""
    if processCommand:find(processName, 1, true) then
      return true
    end

    processId = parentProcessId
  end

  return false
end

function clipboardModule.setup()
  local inTmux = vim.env.TMUX ~= nil
  local inSsh = vim.env.SSH_TTY ~= nil or vim.env.SSH_CONNECTION ~= nil
  local inHerdr = vim.env.HERDR_PANE_ID ~= nil or hasAncestorProcessNamed("herdr")

  if not (inTmux or inSsh or inHerdr) then
    return
  end

  local osc52Module = require("vim.ui.clipboard.osc52")
  local hasWayland = vim.env.WAYLAND_DISPLAY ~= nil
    and vim.fn.executable("wl-copy") == 1
    and vim.fn.executable("wl-paste") == 1

  local hasTmux = inTmux and vim.fn.executable("tmux") == 1
  local lastCopy = {}

  local function isTmuxExportEnabled()
    local optionLines = vim.fn.systemlist({ "tmux", "show-options", "-sv", "set-clipboard" })
    return vim.v.shell_error == 0 and (optionLines[1] == "on" or optionLines[1] == "external")
  end

  local function createCopyHandler(register)
    local emitClipboard = osc52Module.copy(register)

    return function(lines, registerType)
      lastCopy[register] = { vim.deepcopy(lines), registerType }

      if hasWayland then
        local command = { "wl-copy", "--sensitive", "--type", "text/plain" }
        if register == "*" then
          command[#command + 1] = "--primary"
        end
        vim.fn.system(command, lines)
      end

      if vim.g.omarchy_remote_clipboard_osc52 ~= false then
        if hasTmux and register == "+" then
          -- tmux ignores zero-byte loads, so record the current buffer identity instead.
          if #lines == 0 or (#lines == 1 and lines[1] == "") then
            vim.fn.system({ "tmux", "set-option", "-sF", "@omarchy-nvim-cleared-buffer", "#{buffer_name}" })
            return
          end
          -- Pass -w only when tmux's set-clipboard policy allows writes.
          local command = { "tmux", "load-buffer" }
          if isTmuxExportEnabled() then
            command[#command + 1] = "-w"
          end
          command[#command + 1] = "-"
          vim.fn.system(command, lines)
          if vim.v.shell_error == 0 then
            return
          end
        end
        emitClipboard(lines)
      end
    end
  end

  local function createPasteHandler(register)
    return function()
      local command
      -- Over SSH, prefer tmux's shared buffer to the remote graphical clipboard.
      if hasTmux and register == "+" and (inSsh or not hasWayland)
        and vim.g.omarchy_remote_clipboard_osc52 ~= false then
        local bufferNames = vim.fn.systemlist({ "tmux", "display-message", "-p",
          "#{buffer_name}\n#{@omarchy-nvim-cleared-buffer}" })
        if vim.v.shell_error ~= 0 then
          return vim.deepcopy(lastCopy[register] or { {}, "v" })
        end
        if not bufferNames[1] or bufferNames[1] == "" or bufferNames[1] == bufferNames[2] then
          return { {}, "v" }
        end
        -- Pin the selected buffer so a concurrent copy cannot change the payload.
        command = { "tmux", "save-buffer", "-b", bufferNames[1], "-" }
      elseif hasWayland then
        command = { "wl-paste", "--no-newline" }
        if register == "*" then
          command[#command + 1] = "--primary"
        end
      end

      if command then
        local lines = vim.fn.systemlist(command, "", 1)
        if vim.v.shell_error == 0 then
          if lastCopy[register] and vim.deep_equal(lines, lastCopy[register][1]) then
            return vim.deepcopy(lastCopy[register])
          end
          return lines
        end
      end

      return vim.deepcopy(lastCopy[register] or { {}, "v" })
    end
  end

  vim.g.clipboard = {
    name = "OmarchyRemoteClipboard",
    copy = { ["+"] = createCopyHandler("+"), ["*"] = createCopyHandler("*") },
    paste = { ["+"] = createPasteHandler("+"), ["*"] = createPasteHandler("*") },
    cache_enabled = 0,
  }

  -- LazyVim disables unnamedplus over SSH unless this opt-out is set.
  if vim.g.omarchy_remote_clipboard_sync ~= false then
    vim.opt.clipboard:append("unnamedplus")
  end
end

return clipboardModule
