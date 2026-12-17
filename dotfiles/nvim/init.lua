require("config.options")
require("config.keymaps")
require("config.lazy")

if os.getenv("SSH_TTY") then
  local osc52 = require("vim.ui.clipboard.osc52")
  local cache = { {}, "v" }

  local function copy(reg)
    local osc52_copy = osc52.copy(reg)
    return function(lines, regtype)
      cache = { lines, regtype }
      osc52_copy(lines, regtype)
    end
  end

  local function paste()
    return cache
  end

  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = copy("+"),
      ["*"] = copy("*"),
    },
    paste = {
      ["+"] = paste,
      ["*"] = paste,
    },
  }
end

vim.opt.clipboard = "unnamedplus"

