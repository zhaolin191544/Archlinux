-- Compiling and running the current file: F5 and F6.
local function has(name) return vim.fs.root(0, name) end

-- The commands for this file: { build =, run =, dir = }; build may be nil.
local function recipe()
  local file, ft = vim.api.nvim_buf_get_name(0), vim.bo.filetype
  local dir = vim.fs.dirname(file)
  local src = vim.fn.shellescape(file)
  local exe = vim.fn.shellescape(vim.fn.stdpath("cache") .. "/run/" .. vim.fn.sha256(file):sub(1, 12))
  if has("Cargo.toml") then return { build = "cargo build", run = "cargo run", dir = has("Cargo.toml") } end
  if ft == "c" or ft == "cpp" or ft == "make" then
    local make = has({ "Makefile", "makefile" })
    if make then return { build = "make", run = "make && (make -n run >/dev/null 2>&1 && make run)", dir = make } end
    local cc = ft == "c" and "cc -std=c23" or "c++ -std=c++23"
    local build = ("%s -Wall -Wextra -g -o %s %s -lm"):format(cc, exe, src)
    return { build = build, run = build .. " && " .. exe, dir = dir }
  end
  if ft == "rust" then
    local build = ("rustc -g -o %s %s"):format(exe, src)
    return { build = build, run = build .. " && " .. exe, dir = dir }
  end
  if ft == "go" then return { build = "go vet " .. src, run = "go run " .. src, dir = dir } end
  local run = ({ python = "python3", javascript = "node", typescript = "node", sh = "bash", zsh = "zsh", lua = "nvim -l" })[ft]
  return run and { run = run .. " " .. src, dir = dir }
end

local output
local function terminal(command, dir)
  local back = vim.api.nvim_get_current_win()
  if output and vim.api.nvim_win_is_valid(output) then vim.api.nvim_win_close(output, true) end
  vim.cmd("botright 14new")
  output = vim.api.nvim_get_current_win()
  vim.bo.bufhidden = "wipe"
  vim.wo.number, vim.wo.relativenumber, vim.wo.signcolumn = false, false, "no"
  vim.fn.jobstart(command, { term = true, cwd = dir })
  vim.bo.buflisted = false
  pcall(vim.api.nvim_buf_set_name, 0, "运行结果")
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = true })
  vim.cmd.startinsert()
  return back
end

local function run()
  local r = recipe()
  if not r then return vim.notify("不知道怎么运行这种文件：" .. vim.bo.filetype, vim.log.levels.WARN) end
  vim.cmd("silent! wall")
  vim.fn.mkdir(vim.fn.stdpath("cache") .. "/run", "p")
  terminal(r.run, r.dir)
end

-- Compiles in the background and lists errors; ]q and [q jump between them.
local function build()
  local r = recipe()
  if not (r and r.build) then return vim.notify("这种文件不需要编译", vim.log.levels.WARN) end
  vim.cmd("silent! wall")
  vim.fn.mkdir(vim.fn.stdpath("cache") .. "/run", "p")
  local started = vim.uv.hrtime()
  vim.system({ "sh", "-c", r.build }, { cwd = r.dir, text = true }, vim.schedule_wrap(function(result)
    local lines = vim.split((result.stdout or "") .. (result.stderr or ""), "\n", { trimempty = true })
    vim.fn.setqflist({}, " ", { title = r.build, lines = lines, efm = vim.o.errorformat })
    if result.code == 0 then
      vim.cmd.cclose()
      vim.notify(("编译成功，用时 %.1f 秒"):format((vim.uv.hrtime() - started) / 1e9))
    else
      vim.cmd("botright copen 10 | wincmd p | silent! cfirst")
      vim.notify("编译失败", vim.log.levels.ERROR)
    end
  end))
end

return { run = run, build = build }
