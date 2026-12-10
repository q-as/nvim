if vim.loader then
    vim.loader.enable()
end

local ensure_packer = function()
    local fn = vim.fn
    local install_path = fn.stdpath('data') .. '/site/pack/packer/start/packer.nvim'

    if fn.empty(fn.glob(install_path)) > 0 then
        print("🔄 Instalando packer.nvim...")
        fn.system({
            'git',
            'clone',
            '--depth',
            '1',
            'https://github.com/wbthomason/packer.nvim',
            install_path
        })
        vim.cmd('packadd packer.nvim')
        return true
    end

    return false
end

local packer_bootstrap = ensure_packer()

-- OPÇÕES BÁSICAS

vim.deprecate = function() end
vim.opt.guicursor = "a:block"
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.g.mapleader = " "
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt_local.ruler = false
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.timeoutlen = 300
vim.opt.updatetime = 250
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 0
vim.o.shortmess = vim.o.shortmess .. "atI"
vim.o.cmdheight = 1
vim.opt.ruler = false
vim.o.laststatus = 1
vim.opt.autoread = true

vim.keymap.set('n', 'q', '<Nop>')

-- Opções de desabilitadas teste --
--vim.opt.cursorline = true
--vim.o.laststatus = 2
--vim.o.statusline = " [FILENAME: %t] %= [TYPE: %Y] [LINE: %l/%L : %c] [%p%%] %{Modified_Get()}"
--vim.opt_local.showmode = true
--vim.opt.number = true

-- teste do teste
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_node_provider = 0

vim.g.loaded_gzip = 1
vim.g.loaded_tarPlugin = 1
vim.g.loaded_zipPlugin = 1
vim.g.loaded_2html_plugin = 1
vim.g.loaded_getscriptPlugin = 1
vim.g.loaded_vimballPlugin = 1
vim.g.loaded_spellfile_plugin = 1
vim.g.loaded_logiPat = 1
vim.g.loaded_rrhelper = 1
vim.g.loaded_matchit = 1
vim.g.loaded_tutor_mode_plugin = 1

-- opções de performance teste --
vim.g.neovide_cursor_animation_length = 0
vim.g.neovide_scroll_animation_length = 0
vim.g.neovide_position_animation_length = 0
vim.g.neovide_cursor_vfx_mode = ""
vim.opt.winblend = 0
vim.opt.pumblend = 0
vim.opt.smoothscroll = false
vim.opt.relativenumber = false
vim.g.neovide_animate_command_line = false
vim.g.neovide_cursor_animate_in_insert_mode = false
vim.g.neovide_cursor_animate_command_line = false
vim.g.neovide_cursor_trail_size = 0
vim.g.neovide_cursor_smooth_blink = false
vim.g.neovide_scroll_animation_far_lines = 0
vim.g.neovide_floating_blur_amount_x = 0
vim.g.neovide_floating_blur_amount_y = 0
vim.g.neovide_floating_shadow = false
vim.g.neovide_opacity = 1.0
vim.g.neovide_window_blurred = false
vim.g.neovide_refresh_rate = 60
vim.g.neovide_refresh_rate_idle = 5
vim.g.neovide_no_idle = false

-- teste imagem
-- Abrir imagens no visualizador padrão do sistema

vim.api.nvim_create_autocmd("BufReadCmd", {
    pattern = {
        "*.png", "*.jpg", "*.jpeg", "*.gif",
        "*.webp", "*.bmp", "*.svg", "*.ico",
        "*.tiff", "*.tif", "*.avif", "*.heic",
    },
    callback = function(args)
        vim.schedule(function()
            vim.fn.jobstart({
                "xdg-open",
                args.file,
            }, {
                detach = true,
            })

            vim.cmd("bdelete!")
        end)
    end,
})

local watchers = {}

local function unwatch(buf)
    local w = watchers[buf]
    if not w then return end
    watchers[buf] = nil
    w:stop()
    if not w:is_closing() then w:close() end
end

local watch

watch = function(buf)
    if watchers[buf] or not vim.api.nvim_buf_is_valid(buf) then return end
    if vim.bo[buf].buftype ~= "" then return end

    local name = vim.api.nvim_buf_get_name(buf)
    if name == "" or not vim.uv.fs_stat(name) then return end

    local w = vim.uv.new_fs_event()
    if not w then return end

    local ok = w:start(name, {}, vim.schedule_wrap(function()
        if vim.api.nvim_buf_is_valid(buf) then
            vim.cmd("silent! checktime " .. buf)
        end
        unwatch(buf)
        watch(buf)
    end))

    if not ok then
        w:close()
        return
    end
    watchers[buf] = w
end

local reload_group = vim.api.nvim_create_augroup("AutoReload", { clear = true })

vim.api.nvim_create_autocmd({ "BufReadPost", "BufEnter" }, {
    group = reload_group,
    callback = function(a) watch(a.buf) end,
})

vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = reload_group,
    callback = function(a) unwatch(a.buf) end,
})

vim.api.nvim_create_autocmd("FocusGained", {
    group = reload_group,
    callback = function() vim.cmd("silent! checktime") end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
    callback = function(args)
        local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
        local line_count = vim.api.nvim_buf_line_count(args.buf)

        if mark[1] > 0 and mark[1] <= line_count then
            vim.api.nvim_win_set_cursor(0, mark)
        end
    end,
})

function _G.StatusName()
    if vim.bo.buftype == "terminal" then return "term" end
    local n = vim.fn.expand("%:t")
    return n ~= "" and n or "No Name"
end

vim.o.statusline = " %{v:lua.StatusName()} %m"

local repo_cache = {}
local branch_cache = ""

local function update_branch_cache()
    local ok, head = pcall(vim.fn.FugitiveHead)
    branch_cache = (ok and type(head) == "string" and head ~= "") and head or ""
end

local function esc(s)
    return (tostring(s):gsub("%%", "%%%%"))
end

local function tab_dir(tabnr, buf)
    local cwd = vim.fn.getcwd(-1, tabnr)

    if vim.bo[buf].filetype == "netrw" then
        return vim.b[buf].netrw_curdir or cwd
    end
    if vim.bo[buf].buftype ~= "" then return cwd end

    local name = vim.api.nvim_buf_get_name(buf)
    if name == "" or name:match("^%a[%w+.-]*://") then return cwd end

    return vim.fn.fnamemodify(name, ":p:h")
end

local function get_repo_name(dir)
    if repo_cache[dir] then return repo_cache[dir] end

    local d, name = dir, nil
    while d and d ~= "" do
        if vim.uv.fs_stat(d .. "/.git") then
            name = vim.fn.fnamemodify(d, ":t")
            break
        end
        local parent = vim.fn.fnamemodify(d, ":h")
        if parent == d then break end
        d = parent
    end

    name = name or vim.fn.fnamemodify(dir, ":t")
    repo_cache[dir] = name
    return name
end

local function is_diffview_tab(tabnr)
    local tabid = vim.api.nvim_list_tabpages()[tabnr]
    if not tabid then return false end

    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabid)) do
        local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
        if ft:match("^Diffview") then return true end
    end
    return false
end

function _G.NvimTabLine()
    local current = vim.fn.tabpagenr()
    local parts = {}

    for i = 1, vim.fn.tabpagenr("$") do
        local buf = vim.fn.tabpagebuflist(i)[vim.fn.tabpagewinnr(i)]
        local repo = get_repo_name(tab_dir(i, buf))
        local label

        if is_diffview_tab(i) then
            label = "Diff: " .. repo
        else
            local name
            if vim.bo[buf].buftype == "terminal" then
                name = "[term]"
            else
                name = vim.fn.fnamemodify(vim.fn.bufname(buf), ":t")
                if name == "" then name = "[No Name]" end
            end
            label = repo .. " - " .. name
            if i ~= current and vim.bo[buf].modified then
                label = label .. " +"
            end
        end

        local hl = i == current and "%#TabLineSel#" or "%#TabLine#"
        parts[#parts + 1] = "%" .. i .. "T" .. hl .. " " .. esc(label) .. " "
    end

    local ft = vim.bo.filetype
    ft = ft ~= "" and (" [" .. (ft:gsub("^%l", string.upper)) .. "]") or ""

    local branch = branch_cache ~= "" and (" git:" .. esc(branch_cache)) or ""

    local S = vim.diagnostic.severity
    local d = vim.diagnostic.count(0)
    local diag = ""
    if d[S.ERROR] then diag = diag .. " E" .. d[S.ERROR] end
    if d[S.WARN] then diag = diag .. " W" .. d[S.WARN] end

    local lnum, last = vim.fn.line("."), vim.fn.line("$")
    local info = branch .. diag .. ft
        .. " " .. lnum .. "/" .. last .. ":" .. vim.fn.col(".")
        .. " " .. math.floor(lnum * 100 / last) .. "%%"
        .. (vim.bo.modified and " [+]" or "")
        .. " "

    return table.concat(parts, "%#TabLineFill#|") .. "%#TabLineFill#%T%=" .. info
end

vim.o.showtabline = 2
vim.o.tabline = "%!v:lua.NvimTabLine()"

vim.api.nvim_create_autocmd("DirChanged", {
    callback = function()
        repo_cache = {}
        update_branch_cache()
    end,
})

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
    callback = update_branch_cache,
})

-- Inicializa o cache uma vez depois que os plugins forem carregados.
vim.schedule(update_branch_cache)

vim.api.nvim_create_autocmd({
    "CursorMoved", "CursorMovedI", "ModeChanged",
    "BufModifiedSet", "DiagnosticChanged",
}, {
    callback = function() vim.cmd.redrawtabline() end,
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = { "NvimTree", "dashboard", "qf", "DiffviewFiles", "DiffviewFileHistory", "trouble" },
    callback = function() vim.opt_local.winbar = "" end,
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "netrw",
    callback = function()
        vim.opt_local.number = false
        vim.opt_local.relativenumber = false
        vim.opt_local.signcolumn = "no"

        vim.opt_local.winbar = "%{get(b:, 'netrw_curdir', '')}"
    end,

})

vim.api.nvim_create_autocmd("FileType", {
    pattern = { "NvimTree", "qf", "trouble", "netrw", "undotree", "DiffviewFiles", "DiffviewFileHistory" },
    callback = function() vim.opt_local.statusline = " " end,
})

local function ts_disable(_, buf)
    local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
    if not (ok and stats) then return false end

    local lines = vim.api.nvim_buf_line_count(buf)

    return stats.size > 5 * 1024 * 1024 or (stats.size / math.max(lines, 1)) > 1000
end

local sessions = (function()
    local M = {}
    local dir = vim.fn.stdpath("data") .. "/sessions"
    vim.fn.mkdir(dir, "p")

    vim.opt.sessionoptions = {
        "buffers", "curdir", "tabpages", "winsize", "winpos", "folds",
    }

    local function path(name)
        return dir .. "/" .. name .. ".vim"
    end

    local function has_real_buffer()
        for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if vim.bo[b].buflisted and vim.bo[b].buftype == ""
                and vim.api.nvim_buf_get_name(b) ~= "" then
                return true
            end
        end
        return false
    end

    -- remove do arquivo as linhas que citam buffers de plugin
    local function filter_file(p)
        local out = {}
        for _, l in ipairs(vim.fn.readfile(p)) do
            if not l:find("diffview://", 1, true)
                and not l:find("NvimTree_", 1, true) then
                out[#out + 1] = l
            end
        end
        vim.fn.writefile(out, p)
    end

    -- lixo: só nvim-tree e buffers vazios sem nome (netrw/diretórios são mantidos)
    local function is_junk_buf(b)
        if not vim.api.nvim_buf_is_valid(b) then return false end
        local name = vim.api.nvim_buf_get_name(b)
        local ft = vim.bo[b].filetype

        if ft == "NvimTree" or name:match("NvimTree_") then
            return true
        end
        if ft == "netrw" or (name ~= "" and vim.fn.isdirectory(name) == 1) then
            return false
        end
        return vim.bo[b].buftype == ""
            and name == ""
            and not vim.bo[b].modified
            and vim.api.nvim_buf_line_count(b) == 1
            and vim.api.nvim_buf_get_lines(b, 0, -1, false)[1] == ""
    end

    -- remove janelas/tabs que voltaram vazias (diff, nvim-tree)
    local function prune_empty()
        local tabs = vim.api.nvim_list_tabpages()
        for i = #tabs, 1, -1 do
            local tab = tabs[i]
            if vim.api.nvim_tabpage_is_valid(tab) then
                local wins = vim.api.nvim_tabpage_list_wins(tab)
                local junk = {}
                for _, w in ipairs(wins) do
                    if is_junk_buf(vim.api.nvim_win_get_buf(w)) then
                        junk[#junk + 1] = w
                    end
                end

                if #junk == #wins then
                    -- tab inteira só com lixo: fecha a tab
                    if #vim.api.nvim_list_tabpages() > 1 then
                        pcall(vim.cmd, "tabclose " .. vim.api.nvim_tabpage_get_number(tab))
                    end
                else
                    for _, w in ipairs(junk) do
                        pcall(vim.api.nvim_win_close, w, true)
                    end
                end
            end
        end

        -- apaga buffers lixo que ficaram escondidos
        for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if is_junk_buf(b) and #vim.fn.win_findbuf(b) == 0 then
                pcall(vim.api.nvim_buf_delete, b, { force = true })
            end
        end

        vim.cmd("wincmd =")
    end

    function M.save(name)
        if not has_real_buffer() then return end

        local p = path(name)
        vim.cmd("silent! mksession! " .. vim.fn.fnameescape(p))
        filter_file(p)
    end

    function M.save_named()
        vim.ui.input({ prompt = "Session name: " }, function(name)
            if not name or vim.trim(name) == "" then return end
            local clean = (vim.trim(name):gsub("[^%w_%-]", "_"))
            M.save(clean)
            vim.notify("Session saved: " .. clean)
        end)
    end

    function M.load(name)
        vim.cmd("silent! %bwipeout!")
        vim.cmd("silent! source " .. vim.fn.fnameescape(path(name)))
        vim.schedule(prune_empty)
        vim.notify("Session loaded: " .. name)
    end

    function M.delete(name)
        os.remove(path(name))
        vim.notify("Session deleted: " .. name)
    end

    function M.list()
        local files = vim.fn.glob(dir .. "/*.vim", false, true)
        table.sort(files, function(a, b)
            return vim.fn.getftime(a) > vim.fn.getftime(b)
        end)
        local names = {}
        for _, f in ipairs(files) do
            names[#names + 1] = vim.fn.fnamemodify(f, ":t:r")
        end
        return names
    end

    function M.pick()
        local names = M.list()
        if #names == 0 then
            vim.notify("No sessions saved", vim.log.levels.WARN)
            return
        end

        require("fzf-lua").fzf_exec(names, {
            prompt = "Sessions> ",
            fzf_opts = { ["--multi"] = true },
            winopts = {
                title = " Enter: load | Ctrl-x: delete (Tab: multi) ",
                title_pos = "center",
            },
            actions = {
                ["default"] = function(sel)
                    if sel and sel[1] then
                        vim.schedule(function() M.load(sel[1]) end)
                    end
                end,
                ["ctrl-x"] = function(sel)
                    if sel and sel[1] then
                        for _, s in ipairs(sel) do
                            M.delete(s)
                        end
                        -- reabre com a lista atualizada
                        vim.schedule(M.pick)
                    end
                end,
            },
        })
    end

    vim.api.nvim_create_autocmd("VimLeavePre", {
        callback = function() M.save("_last") end,
    })

    return M
end)()

local function web_search()
    local query = vim.fn.input("Search: ")

    if query == "" then
        return
    end

    local buf = vim.api.nvim_create_buf(false, true)

    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "websearch"

    local width = math.floor(vim.o.columns * 0.80)
    local height = math.floor(vim.o.lines * 0.70)

    local row = math.floor((vim.o.lines - height) / 2)
    local col = math.floor((vim.o.columns - width) / 2)

    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = row,
        col = col,
        border = "rounded",
        title = " Search: " .. query .. " ",
        title_pos = "center",
    })

    vim.wo[win].cursorline = true
    vim.wo[win].wrap = true

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        "",
        "  Searching...",
        "",
    })

    vim.fn.jobstart({
        "curl",
        "-Ls",
        "-A",
        "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/146 Safari/537.36",
        "-e",
        "https://html.duckduckgo.com/",
        "-d",
        "q=" .. query,
        "https://html.duckduckgo.com/html/",
    }, {
        stdout_buffered = true,

        on_stdout = function(_, data)
            if not data or #data == 0 then
                return
            end

            vim.schedule(function()
                local html = table.concat(data, "\n")
                local results = {}

                for block in html:gmatch(
                    '<a rel="nofollow" class="result__a".-</a>'
                ) do
                    local link = block:match(
                        'href="([^"]+)"'
                    )

                    local title = block:match(
                        '>(.-)</a>'
                    )

                    if link and title then
                        title = title:gsub("<[^>]+>", "")

                        title = title:gsub("&amp;", "&")
                        title = title:gsub("&quot;", '"')
                        title = title:gsub("&#x27;", "'")
                        title = title:gsub("&lt;", "<")
                        title = title:gsub("&gt;", ">")

                        table.insert(results, {
                            title = vim.trim(title),
                            link = link,
                        })
                    end
                end

                local lines = {
                    " Results: " .. query,
                    "",
                }

                if #results == 0 then
                    table.insert(lines, " No results.")
                else
                    for i, result in ipairs(results) do
                        table.insert(
                            lines,
                            string.format(" %d. %s", i, result.title)
                        )

                        table.insert(
                            lines,
                            "    " .. result.link
                        )

                        table.insert(lines, "")
                    end
                end

                vim.bo[buf].modifiable = true

                vim.api.nvim_buf_set_lines(
                    buf,
                    0,
                    -1,
                    false,
                    lines
                )

                vim.bo[buf].modifiable = false
            end)
        end,

        on_stderr = function(_, data)
            if data and #data > 0 then
                vim.schedule(function()
                    vim.notify(
                        "Error: " .. table.concat(data, " "),
                        vim.log.levels.ERROR
                    )
                end)
            end
        end,
    })

    vim.keymap.set("n", "q", "<cmd>close<CR>", {
        buffer = buf,
        silent = true,
        desc = "Close web search",
    })

    vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", {
        buffer = buf,
        silent = true,
        desc = "Close web search",
    })

    vim.keymap.set("n", "<CR>", function()
        local line = vim.api.nvim_get_current_line()

        local link = line:match("https?://%S+")

        if link then
            vim.fn.jobstart({
                "xdg-open",
                link,
            }, {
                detach = true,
            })
        end
    end, {
        buffer = buf,
        silent = true,
        desc = "Open search result",
    })
end

vim.keymap.set("n", "<leader>/", web_search, {
    desc = "Web search",
})

local function setup_autopairs()
    local pairs_map = {
        ['('] = ')',
        ['['] = ']',
        ['{'] = '}',
        ['"'] = '"',
        ["'"] = "'",
        ['`'] = '`',
    }

    local closers = {}
    for _, r in pairs(pairs_map) do closers[r] = true end

    local no_apostrophe = { markdown = true, text = true, gitcommit = true, tex = true }

    local function ctx()
        local col = vim.api.nvim_win_get_cursor(0)[2]
        local line = vim.api.nvim_get_current_line()
        return line:sub(col, col), line:sub(col + 1, col + 1)
    end

    local function can_close(nxt)
        return nxt == '' or nxt:match('%s') ~= nil or closers[nxt] == true
    end

    for l, r in pairs(pairs_map) do
        if l ~= r then
            vim.keymap.set('i', l, function()
                local _, nxt = ctx()
                return can_close(nxt) and (l .. r .. '<Left>') or l
            end, {
                expr = true,
                desc = "Insert matching pair",
            })

            vim.keymap.set('i', r, function()
                local _, nxt = ctx()
                return nxt == r and '<Right>' or r
            end, {
                expr = true,
                desc = "Skip matching closer",
            })
        else
            vim.keymap.set('i', l, function()
                local prev, nxt = ctx()
                if nxt == l then return '<Right>' end
                if l == "'" and no_apostrophe[vim.bo.filetype] then return l end
                if prev:match('[%w_]') or prev == l or not can_close(nxt) then
                    return l
                end
                return l .. l .. '<Left>'
            end, {
                expr = true,
                desc = "Insert matching quote",
            })
        end
    end

    vim.keymap.set('i', '<BS>', function()
        local prev, nxt = ctx()
        if prev ~= '' and pairs_map[prev] == nxt then
            return '<BS><Del>'
        end
        return '<BS>'
    end, {
        expr = true,
        desc = "Delete matching pair",
    })

    vim.keymap.set('i', '<CR>', function()
        if vim.fn.pumvisible() == 1 then return '<CR>' end
        local prev, nxt = ctx()
        if (prev == '(' and nxt == ')')
            or (prev == '[' and nxt == ']')
            or (prev == '{' and nxt == '}') then
            return '<CR><C-o>O'
        end
        return '<CR>'
    end, {
        expr = true,
        desc = "Expand matching pair",
    })
end

setup_autopairs()

-- KEYBIND CHANGER (<leader>cb)

local keybinds = (function()
    local M = {}

    local backed_up = false

    -- structural binds (autopairs) that must not be changed
    local PROTECTED = { ["i|<BS>"] = true, ["i|<CR>"] = true }

    local function config_path()
        local p = vim.env.MYVIMRC
        if not p or p == "" then
            p = vim.fn.stdpath("config") .. "/init.lua"
        end
        return vim.uv.fs_realpath(p) or p
    end

    local function expand(lhs)
        local leader = vim.g.mapleader or "\\"
        if leader == " " then leader = "<Space>" end
        return (lhs:gsub("<[Ll]eader>", leader))
    end

    local function parse_set(line)
        local s, e = line:find("^%s*vim%.keymap%.set%(")
        if not s then s, e = line:find("^%s*set%(") end
        if not s then return end
        local pos = e + 1

        local modes = {}
        local ms, me = line:find("^%s*%b{}", pos)
        if ms then
            for m in line:sub(ms, me):gmatch("[\"'](%a*)[\"']") do
                modes[#modes + 1] = m
            end
        else
            local m
            ms, me, m = line:find("^%s*[\"'](%a*)[\"']", pos)
            if not ms then return end
            modes = { m }
        end

        local cs, ce = line:find("^%s*,%s*", me + 1)
        if not cs then return end

        local ls, le, _, lhs = line:find("^([\"'])(.-)%1", ce + 1)
        if not ls then return end

        return modes, lhs, ls, le
    end

    local function statement(lines, i)
        local buf, depth = {}, 0
        for j = i, math.min(i + 60, #lines) do
            local l = lines[j]
            buf[#buf + 1] = l
            local _, o = l:gsub("%(", "")
            local _, c = l:gsub("%)", "")
            depth = depth + o - c
            if depth <= 0 then break end
        end
        return table.concat(buf, "\n")
    end

    local function collect(lines)
        local wk = {}
        for i, line in ipairs(lines) do
            if not line:match("^%s*%-%-") then
                local lhs, rest = line:match('^%s*{%s*"([^"]+)"%s*,%s*(.*)$')
                if lhs and not rest:match("group%s*=") then
                    local desc = rest:match('desc%s*=%s*"([^"]*)"')
                    if desc then
                        wk[#wk + 1] = {
                            lnum = i,
                            lhs = lhs,
                            desc = desc,
                            mode = rest:match('mode%s*=%s*"(%a+)"') or "n",
                        }
                    end
                end
            end
        end

        local binds = {}
        for i, line in ipairs(lines) do
            if not line:match("^%s*%-%-") then
                local modes, lhs, ls, le = parse_set(line)
                if modes and #modes > 0 then
                    local key = table.concat(modes, ",") .. "|" .. lhs
                    local stmt = statement(lines, i)

                    local buffer_local = stmt:find("buffer%s*=")
                        or stmt:find("[%s,]opts%(")
                        or stmt:find("[%s,]opts%)%s*$")

                    if not buffer_local and not PROTECTED[key] then
                        local desc = stmt:match('desc%s*=%s*"([^"]*)"')
                            or stmt:match("desc%s*=%s*'([^']*)'")
                        if not desc then
                            for _, w in ipairs(wk) do
                                if w.lhs == lhs and vim.tbl_contains(modes, w.mode) then
                                    desc = w.desc
                                    break
                                end
                            end
                        end

                        binds[#binds + 1] = {
                            key = key,
                            lnum = i,
                            modes = modes,
                            lhs = lhs,
                            ls = ls,
                            le = le,
                            desc = desc or "(no description)",
                        }
                    end
                end
            end
        end

        return binds, wk
    end

    local function find_global(mode, lhs)
        local want = vim.keycode(expand(lhs))
        for _, k in ipairs(vim.api.nvim_get_keymap(mode)) do
            if vim.keycode(k.lhs) == want then return k end
        end
    end

    local function apply_to_file(bind, new)
        local path = config_path()

        local nr = vim.fn.bufnr(path)
        if nr ~= -1 and vim.bo[nr].modified then
            return false, "init.lua has unsaved changes. Save it (:w) and try again."
        end

        local lines = vim.fn.readfile(path)
        local binds, wk = collect(lines)

        local target
        for _, b in ipairs(binds) do
            if b.key == bind.key then
                target = b
                break
            end
        end
        if not target then
            return false, "Keybind not found in the file (did it change?)."
        end

        local line = lines[target.lnum]
        local q = line:sub(target.ls, target.ls)
        lines[target.lnum] = line:sub(1, target.ls - 1) .. q .. new .. q .. line:sub(target.le + 1)

        for _, w in ipairs(wk) do
            if w.lhs == bind.lhs and vim.tbl_contains(target.modes, w.mode) then
                local l = lines[w.lnum]
                local s, e = l:find('"' .. w.lhs .. '"', 1, true)
                if s then
                    local tail = l:sub(e + 1)
                    local sp = tail:match("^,(%s*)")
                    if sp then
                        local pad = math.max(1, #sp - (#new - #w.lhs))
                        tail = "," .. string.rep(" ", pad) .. tail:sub(#sp + 2)
                    end
                    lines[w.lnum] = l:sub(1, s - 1) .. '"' .. new .. '"' .. tail
                end
            end
        end

        if not backed_up then
            vim.fn.writefile(vim.fn.readfile(path), path .. ".bak")
            backed_up = true
        end
        vim.fn.writefile(lines, path)
        vim.cmd("checktime")
        return true
    end

    local function apply_live(bind, new)
        for _, mode in ipairs(bind.modes) do
            local k = find_global(mode, bind.lhs)
            if k then
                pcall(vim.keymap.del, mode, expand(bind.lhs))
                vim.keymap.set(mode, new, k.callback or k.rhs or "", {
                    silent = k.silent == 1,
                    expr = k.expr == 1,
                    nowait = k.nowait == 1,
                    remap = k.noremap == 0,
                    desc = k.desc,
                })
            end
        end

        local ok, wk = pcall(require, "which-key")
        if ok then
            local spec = {}
            for _, mode in ipairs(bind.modes) do
                spec[#spec + 1] = { bind.lhs, hidden = true, mode = mode }
                spec[#spec + 1] = { new, desc = bind.desc, mode = mode }
            end
            pcall(wk.add, spec)
        end
    end

    function M.change(bind, binds)
        vim.ui.input({
            prompt = ("New key for '%s' (current: %s): "):format(bind.desc, bind.lhs),
            default = bind.lhs,
        }, function(new)
            if not new then return end
            new = vim.trim(new)
            if new == "" or new == bind.lhs then return end

            if new:find("[\"'\\%c]") then
                vim.notify("Invalid key (quotes, backslashes and control characters are not allowed).",
                    vim.log.levels.ERROR)
                return
            end

            for _, b in ipairs(binds) do
                if b.key ~= bind.key and b.lhs == new then
                    for _, m in ipairs(b.modes) do
                        if vim.tbl_contains(bind.modes, m) then
                            vim.notify(("'%s' is already used by: %s. Change that one first."):format(new, b.desc),
                                vim.log.levels.ERROR)
                            return
                        end
                    end
                end
            end

            for _, mode in ipairs(bind.modes) do
                local k = find_global(mode, new)
                if k then
                    local what = k.desc or k.rhs or "Lua function"
                    local ans = vim.fn.confirm(
                        ("'%s' is already mapped (%s) in mode %s. Overwrite?"):format(new, what, mode),
                        "&Yes\n&No", 2)
                    if ans ~= 1 then return end
                    break
                end
            end

            local ok, err = apply_to_file(bind, new)
            if not ok then
                vim.notify(err, vim.log.levels.ERROR)
                return
            end

            apply_live(bind, new)
            vim.notify(("Keybind changed: %s → %s  (%s)"):format(bind.lhs, new, bind.desc))

            vim.schedule(M.open)
        end)
    end

    function M.open()
        local binds = collect(vim.fn.readfile(config_path()))

        local entries = {}
        for _, b in ipairs(binds) do
            entries[#entries + 1] = string.format(
                "%-24s %-7s %s  :%d", b.lhs, table.concat(b.modes, ","), b.desc, b.lnum)
        end

        require("fzf-lua").fzf_exec(entries, {
            prompt = "Binds> ",
            winopts = { title = " Enter: change the key ", title_pos = "center" },
            actions = {
                ["default"] = function(selected)
                    local sel = selected and selected[1]
                    if not sel then return end
                    local lnum = tonumber(sel:match(":(%d+)%s*$"))
                    for _, b in ipairs(binds) do
                        if b.lnum == lnum then
                            vim.schedule(function() M.change(b, binds) end)
                            return
                        end
                    end
                end,
            },
        })
    end

    return M
end)()

local function setup_dashboard()
    vim.api.nvim_create_autocmd("VimEnter", {
        group = vim.api.nvim_create_augroup("Dashboard", { clear = true }),
        callback = function()
            if vim.fn.argc() > 0 then return end

            local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
            if #lines > 1 or (#lines == 1 and #lines[1] > 0) then return end

            local buf = vim.api.nvim_create_buf(false, true)
            vim.bo[buf].bufhidden = "wipe"
            vim.bo[buf].buftype = "nofile"
            vim.bo[buf].filetype = "dashboard"

            vim.api.nvim_win_set_buf(0, buf)

            local win = 0
            vim.opt_local.number = false
            vim.opt_local.relativenumber = false
            vim.opt_local.cursorline = false
            vim.opt_local.cursorcolumn = false
            vim.opt_local.signcolumn = "no"
            vim.opt_local.fillchars = { eob = " " }

            local original_guicursor = vim.o.guicursor
            vim.api.nvim_set_hl(0, "DashboardCursor", { blend = 100, nocombine = true })

            local function hide_cursor()
                vim.opt.guicursor = "a:DashboardCursor"
            end

            local function restore_cursor()
                vim.opt.guicursor = original_guicursor
            end

            hide_cursor()

            vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "VimLeavePre" }, {
                buffer = buf,
                callback = restore_cursor,
            })

            vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
                buffer = buf,
                callback = hide_cursor,
            })

            local logo = {
            }

            local menu = {
                "[n] New File ",
                "[f] Find File",
                "    [e] File Explorer",
                " [wq] Quit     ",
            }

            local width = vim.api.nvim_win_get_width(win)
            local height = vim.api.nvim_win_get_height(win)

            local function center(text_lines)
                local res = {}
                for _, line in ipairs(text_lines) do
                    local pad = math.floor((width - #line) / 2)
                    table.insert(res, string.rep(" ", pad) .. line)
                end
                return res
            end

            local content = {}
            local total_lines = #logo + #menu + 2
            local top_pad = math.floor((height - total_lines) / 2)

            for _ = 1, top_pad do table.insert(content, "") end
            for _, l in ipairs(center(logo)) do table.insert(content, l) end
            table.insert(content, "")
            table.insert(content, "")
            for _, l in ipairs(center(menu)) do table.insert(content, l) end

            vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)
            vim.bo[buf].modifiable = false

            local opts = { buffer = buf, noremap = true, silent = true }

            vim.keymap.set("n", "n", function()
                restore_cursor()
                vim.cmd("enew")
            end, vim.tbl_extend("force", opts, {
                desc = "New file",
            }))

            vim.keymap.set("n", "e", function()
                restore_cursor()
                vim.cmd.Ex()
            end, vim.tbl_extend("force", opts, {
                desc = "Open file explorer",
            }))

            vim.keymap.set("n", "f", function()
                restore_cursor()
                if pcall(require, 'fzf-lua') then
                    require('fzf-lua').files()
                else
                    vim.notify("FZF-Lua não está carregado", vim.log.levels.WARN)
                end
            end, vim.tbl_extend("force", opts, {
                desc = "Find file",
            }))

            vim.keymap.set("n", "wq", ":q!<CR>", vim.tbl_extend("force", opts, {
                desc = "Quit Neovim",
            }))
        end,
    })
end

require('packer').startup(function(use)
    use 'wbthomason/packer.nvim'

    use { 'nvim-lua/plenary.nvim', opt = true, module = 'plenary' }
    use { 'nvim-tree/nvim-web-devicons', opt = true, module = 'nvim-web-devicons' }

    use {
        'ibhagwan/fzf-lua',
        opt = true,
        cmd = 'FzfLua',
        module = 'fzf-lua',
        requires = { 'nvim-lua/plenary.nvim' },
        config = function()
            require('fzf-lua').setup({
                winopts = {
                    height = 0.75,
                    width = 0.70,
                    row = 0.5,
                    col = 0.5,
                    border = "rounded",
                    preview = { delay = 150 },
                },
                previewers = {
                    builtin = {
                        syntax_limit_b = 1024 * 100,
                        extensions = {
                            ["png"]  = { "chafa", "{file}" },
                            ["jpg"]  = { "chafa", "{file}" },
                            ["jpeg"] = { "chafa", "{file}" },
                            ["gif"]  = { "chafa", "{file}" },
                            ["webp"] = { "chafa", "{file}" },
                            ["svg"]  = { "chafa", "{file}" },
                        },
                    },
                },
                files = {
                    prompt = 'Files❯ ',
                    file_icons = true,
                    git_icons = false,
                    cmd = "find . \\( -name .git -o -name node_modules -o -name dist -o -name build"
                        .. " -o -name __pycache__ -o -name .venv -o -name .cache \\) -prune"
                        .. " -o -type f -printf '%P\\n'",
                },
                grep = {
                    prompt = 'Grep❯ ',
                    file_icons = true,
                    git_icons = false,
                    grep_opts = "--binary-files=without-match --line-number --recursive --color=auto"
                        .. " --perl-regexp"
                        .. " --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=dist"
                        .. " --exclude-dir=build --exclude-dir=__pycache__ --exclude-dir=.venv"
                        .. " --exclude-dir=.cache -e",
                },
            })
        end,
    }

    use {
        'williamboman/mason.nvim',
        tag = 'v1.10.0',
        opt = true,
        cmd = { 'Mason', 'MasonInstall', 'MasonUninstall', 'MasonUpdate', 'MasonLog' },
        module = 'mason',
        config = function()
            require("mason").setup()
        end,
    }

    use {
        'nvim-treesitter/nvim-treesitter',
        event = { 'BufReadPre', 'BufNewFile' },
        run = function()
            require('nvim-treesitter.install').update({ with_sync = true })
        end,
        config = function()
            pcall(function()
                require('nvim-treesitter.configs').setup({
                    ensure_installed = {
                        "lua",
                        "vim",
                        "vimdoc",
                        "bash",
                        "json",
                        "javascript",
                        "typescript",
                        "html",
                        "css",
                        "markdown",
                        "elixir",
                        "python",
                    },
                    highlight = {
                        enable = true,
                        disable = ts_disable,
                    },
                    indent = {
                        enable = true,
                        disable = ts_disable,
                    },
                    sync_install = false,
                    auto_install = true,
                })
            end)
        end,
    }

    use { 'mbbill/undotree', opt = true, cmd = 'UndotreeToggle' }
    use {
        'tpope/vim-fugitive',
        opt = true,
        cmd = { 'Git', 'G', 'Gdiffsplit', 'Gread', 'Gwrite', 'Ggrep', 'GMove', 'GDelete', 'GBrowse', 'Gclog' },
    }

    use {
        'williamboman/mason-lspconfig.nvim',
        tag = 'v1.0.0',
        opt = true,
        module = 'mason-lspconfig',
        requires = { 'williamboman/mason.nvim' },
    }

    use {
        'neovim/nvim-lspconfig',
        opt = true,
        event = { 'BufReadPre', 'BufNewFile' },
        config = function()
            vim.cmd('packadd mason.nvim')
            vim.cmd('packadd mason-lspconfig.nvim')

            require("mason-lspconfig").setup({
                ensure_installed = {
                    "lua_ls",
                    "pyright",
                    "vtsls",
                },
                automatic_installation = true,
            })

            local lspconfig = require("lspconfig")
            local capabilities = require('blink.cmp').get_lsp_capabilities()

            require("mason-lspconfig").setup_handlers({
                function(server_name)
                    lspconfig[server_name].setup({
                        capabilities = capabilities,
                    })
                end,

                ["lua_ls"] = function()
                    lspconfig.lua_ls.setup({
                        capabilities = capabilities,
                        settings = {
                            Lua = {
                                diagnostics = {
                                    globals = { "vim" },
                                },
                                workspace = {
                                    checkThirdParty = false,
                                    library = {
                                        vim.env.VIMRUNTIME,
                                    },
                                },
                                telemetry = {
                                    enable = false,
                                },
                            },
                        },
                    })
                end,

                ["pyright"] = function()
                    lspconfig.pyright.setup({
                        capabilities = capabilities,
                        settings = {
                            python = {
                                analysis = {
                                    typeCheckingMode = "basic",
                                    autoSearchPaths = true,
                                    useLibraryCodeForTypes = true,
                                },
                            },
                        },
                    })
                end,

                ["vtsls"] = function()
                    lspconfig.vtsls.setup({
                        capabilities = capabilities,
                        settings = {
                            typescript = {
                                inlayHints = {
                                    includeInlayParameterNameHints = 'all',
                                    includeInlayParameterNameHintsWhenArgumentMatchesName = false,
                                    includeInlayFunctionParameterTypeHints = true,
                                    includeInlayVariableTypeHints = true,
                                    includeInlayPropertyDeclarationTypeHints = true,
                                    includeInlayFunctionLikeReturnTypeHints = true,
                                    includeInlayEnumMemberValueHints = true,
                                },
                            },
                            javascript = {
                                inlayHints = {
                                    includeInlayParameterNameHints = 'all',
                                    includeInlayParameterNameHintsWhenArgumentMatchesName = false,
                                    includeInlayFunctionParameterTypeHints = true,
                                    includeInlayVariableTypeHints = true,
                                    includeInlayPropertyDeclarationTypeHints = true,
                                    includeInlayFunctionLikeReturnTypeHints = true,
                                    includeInlayEnumMemberValueHints = true,
                                },
                            },
                        },
                    })
                end,
            })
        end,
    }

    use {
        'saghen/blink.cmp',
        tag = 'v1.10.1',
        opt = true,
        event = { 'InsertEnter', 'CmdlineEnter' },
        module = 'blink.cmp',
        requires = { 'rafamadriz/friendly-snippets' },
        config = function()
            require('blink.cmp').setup({
                keymap = {
                    preset = 'default',
                    ['<C-Space>'] = { 'show', 'show_documentation', 'hide_documentation' },
                    ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
                    ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
                    ['<C-n>'] = { 'select_next', 'fallback' },
                    ['<C-p>'] = { 'select_prev', 'fallback' },
                    ['<C-e>'] = { 'hide' },
                    ['<C-y>'] = { 'accept' },
                },

                completion = {
                    documentation = {
                        auto_show = false,
                    },
                    menu = {
                        auto_show = true,
                        draw = {
                            columns = { { "label", "label_description", gap = 1 } },
                        },
                    },
                    list = {
                        max_items = 10,
                        selection = {
                            preselect = false,
                            auto_insert = true,
                        },
                    },
                },

                sources = {
                    default = { 'lsp', 'path', 'snippets', 'buffer' },
                    providers = {
                        lsp = {
                            name = 'LSP',
                            module = 'blink.cmp.sources.lsp',
                            score_offset = 100,
                        },
                        path = {
                            name = 'Path',
                            module = 'blink.cmp.sources.path',
                            score_offset = 10,
                            opts = {
                                trailing_slash = false,
                            },
                        },
                        buffer = {
                            name = 'Buffer',
                            module = 'blink.cmp.sources.buffer',
                            score_offset = 5,
                        },
                        snippets = {
                            name = 'Snippets',
                            module = 'blink.cmp.sources.snippets',
                            score_offset = 15,
                        },
                    },
                },

                snippets = {
                    preset = 'default',
                },

                fuzzy = {
                    implementation = 'prefer_rust_with_warning',
                },
            })
        end,
    }

    use {
        'theprimeagen/harpoon',
        opt = true,
        module = { 'harpoon', 'harpoon.mark', 'harpoon.ui' },
    }

    use {
        'sindrets/diffview.nvim',
        cmd = { 'DiffviewOpen', 'DiffviewFileHistory' },
        config = function()
            require('diffview').setup({
                view = {
                    default = { layout = "diff2_horizontal" },
                    file_history = { layout = "diff2_horizontal" },
                },
                panel = { position = "left", width = 20 },
            })
        end,
    }

    use {
        'folke/zen-mode.nvim',
        opt = true,
        cmd = 'ZenMode',
        config = function()
            require("zen-mode").setup({
                plugins = {
                    options = { laststatus = 0 },
                    tmux = true,
                    kitty = { enabled = false, font = "+4" },
                    alacritty = { enabled = true, font = "18" },
                },
            })
        end,
    }

    use {
        'eero-lehtinen/oklch-color-picker.nvim',
        opt = true,
        module = 'oklch-color-picker',
        cmd = 'ColorPickOklch',
        ft = { 'css', 'scss', 'sass', 'less', 'html', 'javascript', 'typescript', 'javascriptreact', 'typescriptreact', 'vue', 'svelte', 'astro', 'lua' },
        config = function()
            require("oklch-color-picker").setup({
                highlight_colors = { enable = true },
                keymaps = { confirm = "<CR>" },
            })
        end,
    }

    use {
        "folke/which-key.nvim",
        opt = true,
        module = 'which-key',
    }

    use 'dchinmay2/alabaster.nvim'

    use {
        'mg979/vim-visual-multi',
        opt = true,
        keys = { ';s', ';n', ';a', '<C-n>' },
    }

    use {
        'nvim-tree/nvim-tree.lua',
        opt = true,
        cmd = { 'NvimTreeToggle', 'NvimTreeOpen', 'NvimTreeFocus', 'NvimTreeFindFile' },
        requires = { 'nvim-tree/nvim-web-devicons' },
        config = function()
            local api = require("nvim-tree.api")

            local function editor_wins()
                local wins = {}
                for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                    local buf = vim.api.nvim_win_get_buf(w)
                    if vim.api.nvim_win_get_config(w).relative == ""
                        and vim.bo[buf].filetype ~= "NvimTree"
                        and vim.bo[buf].buftype == "" then
                        table.insert(wins, w)
                    end
                end
                return wins
            end

            local function open_keep_tree()
                local node = api.tree.get_node_under_cursor()
                if not node then return end

                if node.nodes then
                    api.node.open.edit()
                    return
                end

                local wins = editor_wins()
                local first = #wins == 0
                    or (#wins == 1
                        and vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(wins[1])) == ""
                        and not vim.bo[vim.api.nvim_win_get_buf(wins[1])].modified)

                if first then
                    api.node.open.edit()
                else
                    table.sort(wins, function(a, b)
                        return vim.api.nvim_win_get_position(a)[2] > vim.api.nvim_win_get_position(b)[2]
                    end)
                    vim.api.nvim_set_current_win(wins[1])
                    vim.cmd("rightbelow vsplit " .. vim.fn.fnameescape(node.absolute_path))
                end

                api.tree.focus()
            end

            local function on_attach(bufnr)
                api.config.mappings.default_on_attach(bufnr)

                local function opts(desc)
                    return {
                        desc = "nvim-tree: " .. desc,
                        buffer = bufnr,
                        noremap = true,
                        silent = true,
                        nowait = true
                    }
                end

                vim.keymap.set("n", "<CR>", open_keep_tree, opts("Open (1st normal, then right split)"))
                vim.keymap.set("n", "<2-LeftMouse>", open_keep_tree, opts("Open (mouse)"))
            end

            require('nvim-tree').setup({
                on_attach = on_attach,
                disable_netrw = false,
                hijack_netrw = false,
                hijack_directories = {
                    enable = false,
                },
                view = {
                    width = 50,
                    side = 'left',
                },
                filters = {
                    dotfiles = false,
                    git_ignored = false,
                },
                update_focused_file = {
                    enable = true,
                },
            })
        end,
    }

    use {
        'stevearc/conform.nvim',
        opt = true,
        event = 'BufWritePre',
        cmd = 'ConformInfo',
        module = 'conform',
        config = function()
            require('conform').setup({
                formatters_by_ft = {
                    python = { 'ruff_format' },
                    javascript = { 'prettierd', 'prettier', stop_after_first = true },
                    typescript = { 'prettierd', 'prettier', stop_after_first = true },
                    javascriptreact = { 'prettierd', 'prettier', stop_after_first = true },
                    typescriptreact = { 'prettierd', 'prettier', stop_after_first = true },
                    json = { 'prettierd', 'prettier', stop_after_first = true },
                    css = { 'prettierd', 'prettier', stop_after_first = true },
                    lua = { 'stylua' },
                },
                format_on_save = {
                    timeout_ms = 1500,
                    lsp_format = 'fallback',
                },
            })
        end,
    }

    use {
        'windwp/nvim-ts-autotag',
        opt = true,
        event = 'InsertEnter',
        config = function()
            require('nvim-ts-autotag').setup()
        end,
    }

    use 'e-ink-colorscheme/e-ink.nvim'

    use 'flaviodelgrosso/min-theme.nvim'

    use { 'OXY2DEV/markview.nvim', opt = true, ft = 'markdown' }

    use {
        'esmuellert/codediff.nvim',
        cmd = 'CodeDiff',
        config = function()
            pcall(function()
                require('codediff').setup({
                    diff = {
                        conflict_result_position = "bottom",
                        conflict_result_height = 30,
                    },
                })
            end)
        end,
    }

    use {
        'folke/trouble.nvim',
        opt = true,
        cmd = 'Trouble',
        requires = { 'nvim-tree/nvim-web-devicons' },
        config = function()
            require('trouble').setup()
        end,
    }

    if packer_bootstrap then
        require('packer').sync()
    end
end)

local function post_install_setup()
    setup_dashboard()

    vim.keymap.set("n", "<leader>a", function()
        require("harpoon.mark").add_file()
    end, {
        desc = "Harpoon: add file",
    })

    vim.keymap.set("n", "<C-e>", function()
        require("harpoon.ui").toggle_quick_menu()
    end, {
        desc = "Harpoon: toggle menu",
    })

    vim.keymap.set("n", "<leader>1", function()
        require("harpoon.ui").nav_file(1)
    end, {
        desc = "Harpoon: file 1",
    })

    vim.keymap.set("n", "<leader>2", function()
        require("harpoon.ui").nav_file(2)
    end, {
        desc = "Harpoon: file 2",
    })

    vim.keymap.set("n", "<leader>3", function()
        require("harpoon.ui").nav_file(3)
    end, {
        desc = "Harpoon: file 3",
    })

    vim.keymap.set("n", "<leader>4", function()
        require("harpoon.ui").nav_file(4)
    end, {
        desc = "Harpoon: file 4",
    })

    vim.keymap.set("n", "<leader>z", "<cmd>ZenMode<cr>", {
        desc = "Zen Mode",
    })

    vim.keymap.set("n", "<leader>cp", function()
        require("oklch-color-picker").open_picker()
    end, {
        desc = "Open Color Picker",
    })

    vim.keymap.set("n", "<leader>cP", function()
        require("oklch-color-picker").pick_under_cursor()
    end, {
        desc = "Pick Color Under Cursor",
    })

    vim.defer_fn(function()
        pcall(function()
            local wk = require("which-key")

            wk.setup({
                preset = "helix",
                delay = 300,
            })

            wk.add({
                -- Grupos principais
                { "<leader>w",       group = "window/write" },
                { "<leader>g",       group = "git" },
                { "<leader>v",       group = "lsp" },

                -- Write / quit / arquivo
                { "<leader>ww",      desc = "Write file" },
                { "<leader>wq",      desc = "Quit" },
                { "<leader>q",       desc = "Close tab" },
                { "<leader>e",       desc = "Explorer (netrw)" },
                { "<leader>n",       desc = "New file" },

                -- Splits e navegação de janela
                { "<leader>wv",      desc = "Vertical split" },
                { "<leader>ws",      desc = "Horizontal split" },
                { "<leader>wh",      desc = "Go to left window" },
                { "<leader>wj",      desc = "Go to below window" },
                { "<leader>wk",      desc = "Go to above window" },
                { "<leader>wl",      desc = "Go to right window" },

                -- Terminal / ferramentas externas
                { "<leader>t",       desc = "Open terminal split (zsh)" },
                { "<leader>i",       desc = "Open agy in vsplit" },
                { "<leader>o",       desc = "Open opencode in vsplit" },

                -- Diffview / NvimTree / Undotree
                { "<leader>d",       desc = "Diffview open" },
                { "<leader>b",       desc = "Toggle NvimTree" },
                { "<leader>u",       desc = "Toggle Undotree" },

                -- Tabs
                { "<leader><Tab>",   desc = "Next tab" },
                { "<leader><S-Tab>", desc = "Previous tab" },
                { "<leader>N",       desc = "New tab" },

                -- Git
                { "<leader>gt",      desc = "Git status (fugitive)" },
                { "<leader>gl",      desc = "Git log (fzf-lua)" },
                { "<leader>gs",      desc = "Git status (fzf-lua)" },
                { "<leader>gd",      desc = "Git branches (fzf-lua)" },
                { "<leader>gb",      desc = "Git file history (fzf-lua)" },
                { "<leader>gg",      desc = "Git Grep (fzf-lua)" },
                { "<leader>gc",      desc = "Git commit" },
                { "<leader>gm",      desc = "Git merge conflict" },

                -- LSP
                { "<leader>vww",     desc = "Workspace symbol" },
                { "<leader>vd",      desc = "Open diagnostic float" },
                { "<leader>vca",     desc = "Code action" },
                { "<leader>vrr",     desc = "LSP references" },
                { "<leader>vrn",     desc = "LSP rename" },

                -- Busca
                { "<leader>f",       desc = "Find files (fzf-lua)" },
                { "<leader>x",       desc = "Open directory (new tab)" },
                { "<leader>s",       desc = "Fuzzy find in current buffer" },
                { "<leader>a",       desc = "Harpoon: add file" },
                { "<leader>1",       desc = "Harpoon: file 1" },
                { "<leader>2",       desc = "Harpoon: file 2" },
                { "<leader>3",       desc = "Harpoon: file 3" },
                { "<leader>4",       desc = "Harpoon: file 4" },

                { "<leader>T",       desc = "Trouble: diagnostics" },
                { "<leader>lT",      desc = "Trouble: quickfix" },

                -- Sessions
                { "<leader>S",       group = "sessions" },
                { "<leader>Ss",      desc = "Session: save" },
                { "<leader>Sl",      desc = "Session: list/load" },
                { "<leader>Sr",      desc = "Session: restore last" },

                -- Comment toggle
                { "<leader>cm",      desc = "Toggle comment",              mode = "v" },

                -- Change binds
                { "<leader>cb",      desc = "Change keybinds" },
            })
        end)
    end, 100)

    vim.cmd('hi statusline guibg=NONE')

    -- Keymaps globais

    vim.keymap.set('n', '<M-q>', ':qa!<CR>', {
        desc = 'Exit All',
    })

    vim.keymap.set('n', '<leader>ww', ':write<CR>', {
        desc = 'Write file',
    })

    vim.keymap.set('n', '<leader>wq', ':quit<CR>', {
        desc = 'Quit window',
    })

    vim.keymap.set('n', '<leader>e', vim.cmd.Ex, {
        desc = 'Open file explorer',
    })

    vim.keymap.set('n', '<leader>n', ':enew<CR>', {
        desc = 'New file',
    })

    vim.keymap.set('n', '<leader>q', ':tabclose<CR>', {
        desc = 'Close tab',
    })

    vim.keymap.set('n', '<leader>wv', ':vsplit<CR>', {
        silent = true,
        desc = 'Vertical split',
    })

    vim.keymap.set('n', '<leader>ws', ':split<CR>', {
        silent = true,
        desc = 'Horizontal split',
    })

    vim.keymap.set('n', '<leader>wh', '<C-w>h', {
        desc = 'Go to left window',
    })

    vim.keymap.set('n', '<leader>wj', '<C-w>j', {
        desc = 'Go to below window',
    })

    vim.keymap.set('n', '<leader>wk', '<C-w>k', {
        desc = 'Go to above window',
    })

    vim.keymap.set('n', '<leader>wl', '<C-w>l', {
        desc = 'Go to right window',
    })

    vim.keymap.set('t', '<C-w>h', [[<C-\><C-n><C-w>h]], {
        desc = 'Move to left window'
    })

    vim.keymap.set('t', '<C-w>j', [[<C-\><C-n><C-w>j]], {
        desc = 'Move to lower window'
    })

    vim.keymap.set('t', '<C-w>k', [[<C-\><C-n><C-w>k]], {
        desc = 'Move to upper window'
    })

    vim.keymap.set('t', '<C-w>l', [[<C-\><C-n><C-w>l]], {
        desc = 'Move to right window'
    })

    vim.keymap.set('n', '<leader>t', ':belowright 12split term://zsh<CR>', {
        silent = true,
        desc = 'Open terminal split',
    })

    vim.keymap.set('n', '<leader>i', function()
        vim.cmd('vsplit')
        vim.cmd('wincmd l')
        vim.cmd('vertical resize 50')
        vim.cmd('terminal agy')
    end, {
        silent = true,
        desc = 'Open AGY CLI',
    })

    vim.keymap.set('n', '<leader>o', function()
        vim.cmd('vsplit')
        vim.cmd('wincmd l')
        vim.cmd('vertical resize 50')
        vim.cmd('terminal ~/bin/opencode --model litellm-pr/gemma4-saj')
    end, {
        silent = true,
        desc = 'Open OpenCode CLI',
    })

    vim.keymap.set('n', '<leader>d', ':DiffviewOpen<CR>', {
        silent = true,
        desc = 'Open Diffview',
    })

    vim.keymap.set('n', '<leader>b', ':NvimTreeToggle<CR>', {
        silent = true,
        desc = 'Toggle NvimTree',
    })

    vim.keymap.set('n', '<leader><Tab>', ':tabnext<CR>', {
        silent = true,
        desc = 'Next tab',
    })

    vim.keymap.set('n', '<leader><S-Tab>', ':tabprevious<CR>', {
        silent = true,
        desc = 'Previous tab',
    })

    vim.keymap.set('n', '<leader>N', ':tabnew<CR>', {
        silent = true,
        desc = 'New tab',
    })

    vim.keymap.set('n', ']e', ':cnext<CR>zz', {
        silent = true,
        desc = 'Next error',
    })

    vim.keymap.set('n', '[e', ':cprevious<CR>zz', {
        silent = true,
        desc = 'Previous error',
    })

    vim.keymap.set('n', '<leader>co', ':copen<CR>', {
        silent = true,
        desc = 'Open quickfix',
    })

    vim.keymap.set('n', '<leader>u', vim.cmd.UndotreeToggle, {
        desc = 'Toggle Undotree',
    })

    vim.keymap.set('n', '<leader>gt', vim.cmd.Git, {
        desc = 'Git status (Fugitive)',
    })

    vim.keymap.set('n', '<leader>gl', function()
        require('fzf-lua').git_commits()
    end, {
        desc = 'Git log (fzf-lua)',
    })

    vim.keymap.set('n', '<leader>gs', function()
        require('fzf-lua').git_status()
    end, {
        desc = 'Git status (fzf-lua)',
    })

    vim.keymap.set('n', '<leader>gd', function()
        require('fzf-lua').git_branches()
    end, {
        desc = 'Git branches (fzf-lua)',
    })

    vim.keymap.set('n', '<leader>gb', function()
        require('fzf-lua').git_bcommits()
    end, {
        desc = 'Git file history (fzf-lua)',
    })

    vim.keymap.set('n', '<leader>gc', ':Git commit<CR>', {
        silent = true,
        desc = 'Git commit',
    })

    vim.keymap.set('n', '<leader>gm', function()
        local ok, err = pcall(function()
            local file = vim.fn.expand('%:p')

            if file == '' then
                vim.notify('No open files', vim.log.levels.WARN)
                return
            end

            vim.cmd('CodeDiff merge ' .. vim.fn.fnameescape(file))
        end)

        if not ok then
            vim.notify('CodeDiff: ' .. err, vim.log.levels.ERROR)
        end
    end, {
        desc = 'Git: merge conflict',
    })

    vim.keymap.set('n', '<leader>gf', function()
        require('fzf-lua').git_files()
    end, {
        desc = 'Git files (fzf-lua)',
    })

    vim.keymap.set("n", "gd", vim.lsp.buf.definition, {
        desc = "LSP: go to definition",
    })

    vim.keymap.set("n", "K", vim.lsp.buf.hover, {
        desc = "LSP: hover documentation",
    })

    vim.keymap.set("n", "<leader>vww", vim.lsp.buf.workspace_symbol, {
        desc = "LSP: workspace symbols",
    })

    vim.keymap.set("n", "<leader>vd", vim.diagnostic.open_float, {
        desc = "LSP: diagnostic float",
    })

    vim.keymap.set("n", "]d", vim.diagnostic.goto_next, {
        desc = "LSP: next diagnostic",
    })

    vim.keymap.set("n", "d[", vim.diagnostic.goto_prev, {
        desc = "LSP: previous diagnostic",
    })

    vim.keymap.set("n", "<leader>vca", vim.lsp.buf.code_action, {
        desc = "LSP: code action",
    })

    vim.keymap.set("n", "<leader>vrr", vim.lsp.buf.references, {
        desc = "LSP: references",
    })

    vim.keymap.set("n", "<leader>vrn", vim.lsp.buf.rename, {
        desc = "LSP: rename",
    })

    vim.keymap.set("i", "<C-h>", vim.lsp.buf.signature_help, {
        desc = "LSP: signature help",
    })

    vim.keymap.set('n', '<leader>-', function()
        vim.opt.number = not vim.opt.number:get()
    end, {
        desc = 'Toggle line numbers',
    })

    vim.keymap.set('n', '<leader>T', '<cmd>Trouble diagnostics toggle<CR>', {
        desc = 'Trouble: diagnostics',
    })

    vim.keymap.set('n', '<leader>lT', '<cmd>Trouble qflist toggle<CR>', {
        desc = 'Trouble: quickfix',
    })

    vim.keymap.set('n', '<leader>f', function()
        require('fzf-lua').files()
    end, {
        desc = 'FZF: find files',
    })

    vim.keymap.set('n', '<leader><leader>', function()
        require('fzf-lua').live_grep()
    end, {
        desc = 'FZF: live grep',
    })

    vim.keymap.set('n', '<leader>s', function()
        require('fzf-lua').blines()
    end, {
        desc = 'FZF: current buffer',
    })

    vim.keymap.set('n', '<leader>gg', function()
        require('fzf-lua').live_grep({
            cmd = "git grep --line-number --column --color=always",
            prompt = 'GitGrep❯ ',
        })
    end, {
        desc = 'FZF: Git grep',
    })

    vim.keymap.set("n", "<leader>Ss", function()
        sessions.save_named()
    end, {
        desc = "Session: save"
    })

    vim.keymap.set("n", "<leader>Sl", function()
        sessions.pick()
    end, {
        desc = "Session: list/load"
    })

    vim.keymap.set("n", "<leader>Sr", function()
        sessions.load("_last")
    end, {
        desc = "Session: restore last"
    })

    vim.keymap.set("v", "<leader>cm", function()
        local cs = vim.bo.commentstring
        local prefix = cs:match("^(.-)%s*%%s")

        local start_line = vim.fn.line("v")
        local end_line = vim.fn.line(".")
        if start_line > end_line then
            start_line, end_line = end_line, start_line
        end

        local all_commented = true
        for i = start_line, end_line do
            local l = vim.api.nvim_buf_get_lines(0, i - 1, i, false)[1]
            if not l:match("^%s*" .. vim.pesc(prefix)) then
                all_commented = false
                break
            end
        end

        for i = start_line, end_line do
            local l = vim.api.nvim_buf_get_lines(0, i - 1, i, false)[1]
            local new
            if all_commented then
                new = l:gsub("%s*" .. vim.pesc(prefix) .. "%s?", "", 1)
            else
                local indent = l:match("^(%s*)")
                local rest = l:sub(#indent + 1)
                new = indent .. prefix .. " " .. rest
            end
            vim.api.nvim_buf_set_lines(0, i - 1, i, false, { new })
        end

        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<esc>", true, false, true), "n", false)
    end, {
        desc = "Toggle comment",
    })

    ------------------------------------------------------------
    -- KEYMAPS GLOBAIS EXTRAS
    ------------------------------------------------------------
    local set = vim.keymap.set
    local kopts = { noremap = true, silent = true }

    set("n", "ss", ":split<Return>", vim.tbl_extend("force", kopts, {
        desc = "Horizontal split",
    }))

    set("n", "sv", ":vsplit<Return>", vim.tbl_extend("force", kopts, {
        desc = "Vertical split",
    }))

    set("n", "sx", "<cmd>close<CR>", vim.tbl_extend("force", kopts, {
        desc = "Close window",
    }))

    set("n", "<leader>X", "<cmd>!chmod +x %<CR>", {
        silent = true,
        desc = "Make current file executable",
    })

    set("n", "<C-a>", "gg<S-v>G", {
        desc = "Select entire file",
    })

    set({ "n", "o", "x" }, "<s-h>", "^", {
        desc = "Jump to beginning of line",
    })

    set({ "n", "o", "x" }, "<s-l>", "g_", {
        desc = "Jump to end of line",
    })

    set("n", "<leader>cf", '<cmd>let @+ = expand("%")<CR>', {
        desc = "Copy file name",
    })

    set("n", "<C-u>", "<C-u>zz", {
        desc = "Scroll up and center",
    })

    set("n", "<C-d>", "<C-d>zz", {
        desc = "Scroll down and center",
    })

    set("n", "n", "nzzzv", vim.tbl_extend("force", kopts, {
        desc = "Next search result",
    }))

    set("n", "N", "Nzzzv", vim.tbl_extend("force", kopts, {
        desc = "Previous search result",
    }))

    set("v", "<", "<gv", vim.tbl_extend("force", kopts, {
        desc = "Indent left and keep selection",
    }))

    set("v", ">", ">gv", vim.tbl_extend("force", kopts, {
        desc = "Indent right and keep selection",
    }))

    set("n", "<leader>lw", "<cmd>set wrap!<CR>", vim.tbl_extend("force", kopts, {
        desc = "Toggle line wrap",
    }))

    set("v", "K", ":m '<-2<CR>gv=gv", {
        silent = true,
        desc = "Move selection up",
    })

    set("v", "J", ":m '>+1<CR>gv=gv", {
        silent = true,
        desc = "Move selection down",
    })

    set("n", "x", '"_x', vim.tbl_extend("force", kopts, {
        desc = "Delete character without yanking",
    }))

    set("n", "<leader>rr", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], {
        desc = "Replace word under cursor",
    })

    set('n', 'dd', '"_dd', {
        desc = "Delete line without yanking",
    })

    set('v', 'd', '"_d', {
        desc = "Delete selection without yanking",
    })

    set("x", "p", [["_dP]], {
        desc = "Paste without overwriting register",
    })

    set("n", "<leader><left>", ":vertical resize +20<cr>", {
        desc = "Increase window width",
    })

    set("n", "<leader><right>", ":vertical resize -20<cr>", {
        desc = "Decrease window width",
    })

    set("n", "<leader><up>", ":resize +10<cr>", {
        desc = "Increase window height",
    })

    set("n", "<leader><down>", ":resize -10<cr>", {
        desc = "Decrease window height",
    })

    set("n", "<leader>pl", "<cmd>PackerStatus<CR>", {
        desc = "Open Packer status",
    })

    set("n", "<leader>m", "<cmd>Mason<CR>", {
        desc = "Open Mason LSP installer",
    })

    set("n", "<leader>ch", function()
        require("fzf-lua").help_tags()
    end, {
        desc = "Search help",
    })

    set("n", "<leader>ck", function()
        require("fzf-lua").keymaps()
    end, {
        desc = "Search keymaps",
    })

    set("n", "<leader>cs", function()
        require("fzf-lua").builtin()
    end, {
        desc = "Search selectors",
    })

    set("n", "<leader>cw", function()
        require("fzf-lua").grep_cword()
    end, {
        desc = "Search word under cursor",
    })

    set("n", "<leader>cd", function()
        require("fzf-lua").diagnostics_document()
    end, {
        desc = "Search buffer diagnostics",
    })

    set("n", "<leader>cD", function()
        require("fzf-lua").diagnostics_workspace()
    end, {
        desc = "Search workspace diagnostics",
    })

    set("n", "<leader>cb", function()
        keybinds.open()
    end, {
        desc = "Change keybinds",
    })

    set('n', ';s', '<Plug>(VM-Find-Under)', {
        remap = true,
        desc = 'Multi-cursor: find under cursor',
    })

    set('n', ';n', '<Plug>(VM-Add-Cursor-At-Next)', {
        remap = true,
        desc = 'Multi-cursor: next occurrence',
    })

    set('n', ';a', '<Plug>(VM-Select-All)', {
        remap = true,
        desc = 'Multi-cursor: select all',
    })

    local ignored = {
        ".git", "node_modules", "dist", "build",
        ".cache", ".npm", ".cargo", ".rustup",
        "venv", ".venv", "__pycache__", "target",
        "vendor", "staticfiles", "coverage",
    }

    local q = vim.fn.shellescape
    local cache_file = vim.fn.stdpath("cache") .. "/dirs.txt"

    local function dirs_cmd()
        local home = vim.env.HOME
        local extra_roots = { home .. "/.config", home .. "/.local/bin" }

        local names = {}
        for _, n in ipairs(ignored) do
            names[#names + 1] = "-name " .. q(n)
        end
        local ignored_expr = table.concat(names, " -o ")
        local depth = 6

        local parts = {
            string.format(
                "find %s -mindepth 1 -maxdepth %d \\( -name '.*' -o %s \\) -prune -o -type d -print",
                q(home), depth, ignored_expr
            ),
        }

        for _, root in ipairs(extra_roots) do
            if vim.uv.fs_stat(root) then
                parts[#parts + 1] = string.format(
                    "find %s -maxdepth %d \\( %s \\) -prune -o -type d -print",
                    q(root), depth, ignored_expr
                )
            end
        end

        return "{ " .. table.concat(parts, "; ") .. "; } 2>/dev/null"
    end

    local function refresh_cache()
        local tmp = cache_file .. ".tmp"
        local cmd = string.format("%s > %s && mv %s %s", dirs_cmd(), q(tmp), q(tmp), q(cache_file))
        vim.system({ "sh", "-c", cmd }, {})
    end

    local function open_dir_picker(new_tab)
        local source = dirs_cmd()
        if vim.uv.fs_stat(cache_file) then
            source = "cat " .. q(cache_file)
        end

        require("fzf-lua").fzf_exec(source, {
            prompt = "Dirs> ",
            fzf_opts = {
                ["--height"] = "100%",
                ["--layout"] = "reverse",
                ["--border"] = "none",
                ["--margin"] = "0",
                ["--padding"] = "0",
            },
            actions = {
                ["default"] = function(selected)
                    local dir = selected[1]
                    if not dir or dir == "" then return end

                    if new_tab then
                        vim.cmd("tabnew")
                        vim.cmd.tcd(vim.fn.fnameescape(dir))
                    else
                        vim.cmd.cd(vim.fn.fnameescape(dir))
                    end

                    vim.cmd.edit(".")
                end,
            },
        })
    end

    vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function() vim.defer_fn(refresh_cache, 200) end,
    })

    vim.keymap.set("n", "<C-x>", function() open_dir_picker(false) end,
        { desc = "Open directory (current tab)" })

    vim.keymap.set("n", "<leader>x", function() open_dir_picker(true) end,
        { desc = "Open directory (new tab)" })

    vim.keymap.set("n", "<leader>mk", function()
        vim.cmd("silent write")

        local content = table.concat(
            vim.api.nvim_buf_get_lines(0, 0, -1, false),
            "\n"
        )

        vim.fn.setreg("+", content)
        vim.fn.jobstart({
            "xdg-open",
            "https://markdownlivepreview.com/"
        }, { detach = true })
    end, { desc = "Markdown Live Preview" })
end

if packer_bootstrap then
    vim.api.nvim_create_autocmd('User', {
        pattern = 'PackerComplete',
        once = true,
        callback = post_install_setup
    })
else
    post_install_setup()
end

local function remove_all_italics()
    for _, group in ipairs(vim.fn.getcompletion('', 'highlight')) do
        local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group })
        if ok and hl and hl.italic then
            hl.italic = false
            pcall(vim.api.nvim_set_hl, 0, group, hl)
        end
    end
end

local function dark()
    local hl = vim.api.nvim_set_hl

    hl(0, 'Normal', { bg = 'NONE' })
    hl(0, 'LineNr', { fg = '#858585', bg = 'NONE' })
    hl(0, 'CursorLine', { bg = '#2a2d2e' })
    hl(0, 'CursorLineNr', { fg = '#c6c6c6', bg = 'NONE', bold = true })
    hl(0, 'NonText', { fg = '#3b3b3b', bg = 'NONE' })
    hl(0, 'SpecialKey', { fg = '#3b3b3b', bg = 'NONE' })
    hl(0, 'EndOfBuffer', { fg = '#1e1e1e', bg = 'NONE' })
    hl(0, 'StatusLine', { fg = '#ffffff', bg = '#3c3c3c' })
    hl(0, 'StatusLineNC', { fg = '#858585', bg = '#252526' })
    hl(0, 'VertSplit', { fg = '#444444', bg = '#1e1e1e' })
    hl(0, 'Visual', { bg = '#264f78' })
    hl(0, 'Search', { bg = '#515c6a' })
    hl(0, 'MatchParen', { bg = '#3a3d41', bold = true })
    hl(0, 'Pmenu', { fg = '#d4d4d4', bg = '#252526' })
    hl(0, 'PmenuSel', { fg = '#ffffff', bg = '#04395e' })
    hl(0, 'Comment', { fg = '#875fff' })
    hl(0, 'Constant', { fg = '#4fc1ff' })
    hl(0, 'String', { fg = '#ce9178' })
    hl(0, 'Character', { fg = '#ce9178' })
    hl(0, 'Number', { fg = '#b5cea8' })
    hl(0, 'Float', { fg = '#b5cea8' })
    hl(0, 'Boolean', { fg = '#569cd6' })
    hl(0, 'Identifier', { fg = '#9cdcfe' })
    hl(0, 'Function', { fg = '#dcdcaa' })
    hl(0, 'Statement', { fg = '#569cd6' })
    hl(0, 'Conditional', { fg = '#c586c0' })
    hl(0, 'Repeat', { fg = '#c586c0' })
    hl(0, 'Exception', { fg = '#c586c0' })
    hl(0, 'Include', { fg = '#c586c0' })
    hl(0, 'Operator', { fg = '#d4d4d4' })
    hl(0, 'Delimiter', { fg = '#d4d4d4' })
    hl(0, 'PreProc', { fg = '#c586c0' })
    hl(0, 'Macro', { fg = '#c586c0' })
    hl(0, 'Type', { fg = '#4ec9b0' })
    hl(0, 'StorageClass', { fg = '#569cd6' })
    hl(0, 'Structure', { fg = '#4ec9b0' })
    hl(0, 'Special', { fg = '#d7ba7d' })
    hl(0, 'Error', { fg = '#f44747', bold = true })
    hl(0, 'Todo', { fg = '#d7ba7d', bold = true })
    hl(0, 'TabLine', { fg = '#858585', bg = '#252526' })
    hl(0, 'TabLineSel', { fg = '#ffffff', bg = '#3c3c3c', bold = true })
    hl(0, 'TabLineFill', { fg = '#d4d4d4', bg = '#252526' })
end

local function gruber()
    local hl = vim.api.nvim_set_hl

    local c = {
        bg      = '#000000',
        fg      = '#e4e4ef', -- fg original do Gruber
        dim     = '#6c6468',
        keyword = '#ffdd33', -- amarelo: keywords e fluxo de controle
        func    = '#96a6c8', -- niagara: funções
        string  = '#73c936', -- verde: strings
        type    = '#8fc0ae', -- quartz esverdeado: tipos e estruturas
        const   = '#9e95c7', -- wisteria: números, booleanos, constantes
        comment = '#cc8c3c', -- marrom: comentários
        special = '#e8636b', -- vermelho suave: escapes e especiais
        error   = '#f43841',
        warn    = '#ffdd33',
        info    = '#96a6c8',
        sel     = '#303540', -- niagara-2
        line    = '#161616',
    }

    -- Base / UI
    hl(0, 'Normal', { fg = c.fg, bg = c.bg })
    hl(0, 'NormalFloat', { fg = c.fg, bg = '#0c0c0c' })
    hl(0, 'FloatBorder', { fg = '#484848', bg = '#0c0c0c' })
    hl(0, 'SignColumn', { bg = c.bg })
    hl(0, 'LineNr', { fg = '#52494e', bg = c.bg })
    hl(0, 'CursorLine', { bg = c.line })
    hl(0, 'CursorLineNr', { fg = c.keyword, bg = c.bg, bold = true })
    hl(0, 'NonText', { fg = '#2a2a2a', bg = c.bg })
    hl(0, 'SpecialKey', { fg = '#2a2a2a', bg = c.bg })
    hl(0, 'EndOfBuffer', { fg = c.bg, bg = c.bg })
    hl(0, 'ColorColumn', { bg = c.line })
    hl(0, 'StatusLine', { fg = '#f4f4ff', bg = '#232323' })
    hl(0, 'StatusLineNC', { fg = c.dim, bg = '#0c0c0c' })
    hl(0, 'VertSplit', { fg = '#303030', bg = c.bg })
    hl(0, 'WinSeparator', { fg = '#303030', bg = c.bg })
    hl(0, 'Visual', { bg = c.sel })
    hl(0, 'Search', { fg = c.keyword, bg = '#453d41' })
    hl(0, 'IncSearch', { fg = '#000000', bg = c.keyword, bold = true })
    hl(0, 'MatchParen', { fg = c.keyword, bg = '#2a2a2a', bold = true })
    hl(0, 'Pmenu', { fg = c.fg, bg = '#121212' })
    hl(0, 'PmenuSel', { fg = '#ffffff', bg = c.sel, bold = true })
    hl(0, 'PmenuSbar', { bg = '#232323' })
    hl(0, 'PmenuThumb', { bg = '#484848' })
    hl(0, 'Folded', { fg = c.dim, bg = c.line })
    hl(0, 'Title', { fg = c.func, bold = true })
    hl(0, 'Directory', { fg = c.func })
    hl(0, 'TabLine', { fg = c.dim, bg = '#0c0c0c' })
    hl(0, 'TabLineSel', { fg = '#ffffff', bg = '#232323', bold = true })
    hl(0, 'TabLineFill', { fg = c.fg, bg = '#0c0c0c' })

    -- Sintaxe
    hl(0, 'Comment', { fg = c.comment })
    hl(0, 'Constant', { fg = c.const })
    hl(0, 'String', { fg = c.string })
    hl(0, 'Character', { fg = c.string })
    hl(0, 'Number', { fg = c.const })
    hl(0, 'Float', { fg = c.const })
    hl(0, 'Boolean', { fg = c.const })
    hl(0, 'Identifier', { fg = c.fg })
    hl(0, 'Function', { fg = c.func })
    hl(0, 'Statement', { fg = c.keyword })
    hl(0, 'Conditional', { fg = c.keyword })
    hl(0, 'Repeat', { fg = c.keyword })
    hl(0, 'Exception', { fg = c.keyword })
    hl(0, 'Keyword', { fg = c.keyword })
    hl(0, 'Include', { fg = c.keyword })
    hl(0, 'PreProc', { fg = c.keyword })
    hl(0, 'Macro', { fg = c.keyword })
    hl(0, 'Operator', { fg = c.fg })
    hl(0, 'Delimiter', { fg = '#a0a0ab' })
    hl(0, 'Type', { fg = c.type })
    hl(0, 'StorageClass', { fg = c.keyword })
    hl(0, 'Structure', { fg = c.type })
    hl(0, 'Special', { fg = c.special })
    hl(0, 'Error', { fg = c.error, bold = true })
    hl(0, 'Todo', { fg = '#000000', bg = c.warn, bold = true })

    -- Diagnósticos
    hl(0, 'DiagnosticError', { fg = c.error })
    hl(0, 'DiagnosticWarn', { fg = c.warn })
    hl(0, 'DiagnosticInfo', { fg = c.info })
    hl(0, 'DiagnosticHint', { fg = c.type })
    hl(0, 'DiagnosticUnderlineError', { undercurl = true, sp = c.error })
    hl(0, 'DiagnosticUnderlineWarn', { undercurl = true, sp = c.warn })

    -- Diff
    hl(0, 'DiffAdd', { bg = '#10240f' })
    hl(0, 'DiffDelete', { fg = '#7a2a30', bg = '#2a0f12' })
    hl(0, 'DiffChange', { bg = '#171c28' })
    hl(0, 'DiffText', { bg = '#303a52', bold = true })
end

local function reverse()
    local hl = vim.api.nvim_set_hl

    local c = {
        bg       = '#000000',
        fg       = '#FFFFFF',
        keyword  = '#00FFFF', -- Cyan1
        func     = '#87CEFA', -- LightSkyBlue
        string   = '#FF6347', -- tomato
        type     = '#98FB98', -- PaleGreen
        const    = '#7FFFD4', -- Aquamarine
        variable = '#EEDC82', -- LightGoldenrod
        comment  = '#FF7F24', -- chocolate1

        special  = '#FF00FF', -- Pink
        error    = '#D54E53',
        warn     = '#FF8C00', -- DarkOrange
        info     = '#00FF00',

        sel      = '#4169E1', -- RoyalBlue3
        line     = '#101010',
    }

    -- UI
    hl(0, 'Normal', { fg = c.fg, bg = c.bg })
    hl(0, 'NormalFloat', { fg = c.fg, bg = c.bg })
    hl(0, 'FloatBorder', { fg = '#404040', bg = c.bg })
    hl(0, 'SignColumn', { bg = c.bg })
    hl(0, 'LineNr', { fg = '#B3B3B3', bg = c.bg })
    hl(0, 'CursorLine', { bg = c.line })
    hl(0, 'CursorLineNr', { fg = '#FFFF00', bold = true })
    hl(0, 'NonText', { fg = '#333333', bg = c.bg })
    hl(0, 'EndOfBuffer', { fg = c.bg, bg = c.bg })
    hl(0, 'ColorColumn', { bg = c.line })
    hl(0, 'WinSeparator', { fg = '#444444', bg = c.bg })
    hl(0, 'Visual', { bg = c.sel })

    hl(0, 'StatusLine', { fg = '#BBBBBC', bg = '#333333' })
    hl(0, 'StatusLineNC', { fg = '#CCCCCC', bg = '#030201' })

    -- Search / completion
    hl(0, 'Search', { fg = '#654321', bg = '#EE82EE' })
    hl(0, 'IncSearch', { fg = '#654321', bg = '#EE82EE' })
    hl(0, 'MatchParen', { fg = c.fg, bg = '#484848', bold = true })

    hl(0, 'Pmenu', { fg = c.fg, bg = c.bg })
    hl(0, 'PmenuSel', { fg = c.fg, bg = '#484848' })
    hl(0, 'PmenuSbar', { bg = '#333333' })
    hl(0, 'PmenuThumb', { bg = '#707070' })

    hl(0, 'Folded', { fg = '#B3B3B3', bg = '#101010' })
    hl(0, 'Title', { fg = c.func, bold = true })
    hl(0, 'Directory', { fg = c.func })

    -- Tabline
    hl(0, 'TabLine', { fg = '#B3B3B3', bg = '#101010' })
    hl(0, 'TabLineSel', { fg = c.fg, bg = '#333333', bold = true })
    hl(0, 'TabLineFill', { fg = c.dim, bg = c.bg })

    -- Syntax
    hl(0, 'Comment', { fg = c.comment })
    hl(0, 'Constant', { fg = c.const })
    hl(0, 'String', { fg = c.string })
    hl(0, 'Character', { fg = c.string })
    hl(0, 'Number', { fg = c.const })
    hl(0, 'Float', { fg = c.const })
    hl(0, 'Boolean', { fg = c.const })
    hl(0, 'Identifier', { fg = c.variable })
    hl(0, 'Function', { fg = c.func })

    for _, group in ipairs({
        'Statement', 'Conditional', 'Repeat', 'Exception',
        'Keyword', 'Include', 'PreProc', 'Macro',
    }) do
        hl(0, group, { fg = c.keyword })
    end

    hl(0, 'Operator', { fg = c.fg })
    hl(0, 'Delimiter', { fg = '#B0B0B0' })
    hl(0, 'Type', { fg = c.type })
    hl(0, 'StorageClass', { fg = c.keyword })
    hl(0, 'Structure', { fg = c.type })
    hl(0, 'Special', { fg = c.special })

    hl(0, 'Error', { fg = c.error, bold = true })
    hl(0, 'Todo', { fg = '#000000', bg = '#FFFF00', bold = true })

    -- Diagnostics
    hl(0, 'DiagnosticError', { fg = c.error })
    hl(0, 'DiagnosticWarn', { fg = c.warn })
    hl(0, 'DiagnosticInfo', { fg = c.info })
    hl(0, 'DiagnosticHint', { fg = c.type })

    hl(0, 'DiagnosticUnderlineError', {
        undercurl = true,
        sp = c.error,
    })

    hl(0, 'DiagnosticUnderlineWarn', {
        undercurl = true,
        sp = c.warn,
    })

    -- Diff
    hl(0, 'DiffAdd', { fg = '#00FF00' })
    hl(0, 'DiffDelete', { fg = '#FF4040' })
    hl(0, 'DiffChange', { fg = '#40BFFF' })
    hl(0, 'DiffText', { fg = '#FFFF00', bold = true })
end

local function modus()
    local hl = vim.api.nvim_set_hl

    local c = {
        bg       = '#000000',
        fg       = '#FFFFFF',
        dim      = '#989898',

        keyword  = '#FEACD0', -- Rosa
        func     = '#79A8FF', -- Azul
        string   = '#6AE4B9', -- Verde-água
        type     = '#00D3D0', -- Ciano
        const    = '#D0BC00', -- Amarelo
        variable = '#FFFFFF', -- Branco
        comment  = '#989898', -- Cinza

        special  = '#B6A0FF', -- Lilás
        error    = '#FF8059', -- Vermelho-coral
        warn     = '#D0BC00', -- Amarelo
        info     = '#44BC44', -- Verde

        sel      = '#2F447F',
        line     = '#1A1A1A',
    }

    -- UI
    hl(0, 'Normal', { fg = c.fg, bg = c.bg })
    hl(0, 'NormalFloat', { fg = c.fg, bg = c.bg })
    hl(0, 'FloatBorder', { fg = '#595959', bg = c.bg })
    hl(0, 'SignColumn', { bg = c.bg })
    hl(0, 'LineNr', { fg = '#595959', bg = c.bg })
    hl(0, 'CursorLine', { bg = c.line })
    hl(0, 'CursorLineNr', { fg = c.fg, bold = true })
    hl(0, 'NonText', { fg = '#404040', bg = c.bg })
    hl(0, 'EndOfBuffer', { fg = c.bg, bg = c.bg })
    hl(0, 'ColorColumn', { bg = c.line })
    hl(0, 'WinSeparator', { fg = '#404040', bg = c.bg })
    hl(0, 'Visual', { bg = c.sel })

    hl(0, 'StatusLine', { fg = c.fg, bg = '#333333' })
    hl(0, 'StatusLineNC', { fg = c.dim, bg = c.bg })

    -- Search / completion
    hl(0, 'Search', { fg = c.bg, bg = '#D0BC00' })
    hl(0, 'IncSearch', { fg = c.bg, bg = '#FF8059' })
    hl(0, 'MatchParen', { fg = c.fg, bg = '#454545', bold = true })

    hl(0, 'Pmenu', { fg = c.fg, bg = c.bg })
    hl(0, 'PmenuSel', { fg = c.fg, bg = '#454545', bold = true })
    hl(0, 'PmenuSbar', { bg = '#333333' })
    hl(0, 'PmenuThumb', { bg = '#989898' })

    hl(0, 'Folded', { fg = c.dim, bg = '#1A1A1A' })
    hl(0, 'Title', { fg = c.func, bold = true })
    hl(0, 'Directory', { fg = c.func })

    -- Tabline
    hl(0, 'TabLine', { fg = c.dim, bg = '#1A1A1A' })
    hl(0, 'TabLineSel', { fg = c.fg, bg = '#333333', bold = true })
    hl(0, 'TabLineFill', { fg = c.dim, bg = c.bg })

    -- Syntax
    hl(0, 'Comment', { fg = c.comment })
    hl(0, 'Constant', { fg = c.const })
    hl(0, 'String', { fg = c.string })
    hl(0, 'Character', { fg = c.string })
    hl(0, 'Number', { fg = c.const })
    hl(0, 'Float', { fg = c.const })
    hl(0, 'Boolean', { fg = c.const })
    hl(0, 'Identifier', { fg = c.variable })
    hl(0, 'Function', { fg = c.func })

    for _, group in ipairs({
        'Statement', 'Conditional', 'Repeat', 'Exception',
        'Keyword', 'Include', 'PreProc', 'Macro',
    }) do
        hl(0, group, { fg = c.keyword })
    end

    hl(0, 'Operator', { fg = c.fg })
    hl(0, 'Delimiter', { fg = '#BFBFBF' })
    hl(0, 'Type', { fg = c.type })
    hl(0, 'StorageClass', { fg = c.keyword })
    hl(0, 'Structure', { fg = c.type })
    hl(0, 'Special', { fg = c.special })

    hl(0, 'Error', { fg = c.error, bold = true })
    hl(0, 'Todo', { fg = c.bg, bg = '#D0BC00', bold = true })

    -- Diagnostics
    hl(0, 'DiagnosticError', { fg = c.error })
    hl(0, 'DiagnosticWarn', { fg = c.warn })
    hl(0, 'DiagnosticInfo', { fg = c.info })
    hl(0, 'DiagnosticHint', { fg = c.type })

    hl(0, 'DiagnosticUnderlineError', {
        undercurl = true,
        sp = c.error,
    })

    hl(0, 'DiagnosticUnderlineWarn', {
        undercurl = true,
        sp = c.warn,
    })

    -- Diff
    hl(0, 'DiffAdd', { fg = '#44BC44' })
    hl(0, 'DiffDelete', { fg = '#FF8059' })
    hl(0, 'DiffChange', { fg = '#2FAFFF' })
    hl(0, 'DiffText', { fg = '#D0BC00', bold = true })
end

local function font_lock_mode()
    local hl = vim.api.nvim_set_hl

    -- Usa a paleta ANSI do terminal (ctermfg só vale sem termguicolors)
    vim.opt.termguicolors = false

    local ansi = {
        none    = 'NONE', -- SYN_NONE: cor padrão do terminal
        comment = 6,      -- SYN_COMMENT: cyan
        keyword = 3,      -- SYN_KEYWORD: yellow
        type    = 2,      -- SYN_TYPE: green
        string  = 5,      -- SYN_STRING: magenta
        number  = 1,      -- SYN_NUMBER: red
        preproc = 4,      -- SYN_PREPROC: blue
        heading = 3,      -- SYN_HEADING: bold yellow
        quote   = 6,      -- SYN_QUOTE: cyan
    }

    -- UI
    hl(0, 'Normal', { ctermfg = 'NONE', ctermbg = 'NONE' })
    hl(0, 'NormalFloat', { ctermfg = 'NONE', ctermbg = 'NONE' })
    hl(0, 'FloatBorder', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'SignColumn', { ctermbg = 'NONE' })
    hl(0, 'LineNr', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'CursorLine', { ctermbg = 'NONE', underline = false })
    hl(0, 'CursorLineNr', { ctermfg = 'NONE', bold = true })
    hl(0, 'NonText', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'EndOfBuffer', { ctermfg = 'NONE', ctermbg = 'NONE' })
    hl(0, 'ColorColumn', { ctermbg = 8 })
    hl(0, 'WinSeparator', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'Visual', { reverse = true })

    hl(0, 'StatusLine', { reverse = true })
    hl(0, 'StatusLineNC', { ctermfg = 8, ctermbg = 'NONE' })

    -- Search / completion
    hl(0, 'Search', { ctermfg = 0, ctermbg = 3 })
    hl(0, 'IncSearch', { ctermfg = 0, ctermbg = 1 })
    hl(0, 'MatchParen', { bold = true, underline = true })

    hl(0, 'Pmenu', { ctermfg = 'NONE', ctermbg = 'NONE' })
    hl(0, 'PmenuSel', { reverse = true, bold = true })
    hl(0, 'PmenuSbar', { ctermbg = 8 })
    hl(0, 'PmenuThumb', { ctermbg = 7 })

    hl(0, 'Folded', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'Directory', { ctermfg = ansi.preproc })

    -- Tabline
    hl(0, 'TabLine', { ctermfg = 8, ctermbg = 'NONE' })
    hl(0, 'TabLineSel', { bold = true, reverse = true })
    hl(0, 'TabLineFill', { ctermfg = 8, ctermbg = 'NONE' })

    -- Syntax
    hl(0, 'Comment', { ctermfg = ansi.comment })

    hl(0, 'String', { ctermfg = ansi.string })
    hl(0, 'Character', { ctermfg = ansi.string })

    hl(0, 'Constant', { ctermfg = ansi.number })
    hl(0, 'Number', { ctermfg = ansi.number })
    hl(0, 'Float', { ctermfg = ansi.number })
    hl(0, 'Boolean', { ctermfg = ansi.number })

    for _, group in ipairs({
        'Statement', 'Conditional', 'Repeat', 'Exception',
        'Keyword', 'StorageClass',
    }) do
        hl(0, group, { ctermfg = ansi.keyword })
    end

    for _, group in ipairs({ 'PreProc', 'Include', 'Macro' }) do
        hl(0, group, { ctermfg = ansi.preproc })
    end

    hl(0, 'Type', { ctermfg = ansi.type })
    hl(0, 'Structure', { ctermfg = ansi.type })

    -- SYN_NONE: usa a cor padrão do terminal
    for _, group in ipairs({
        'Identifier', 'Function', 'Operator', 'Delimiter', 'Special',
    }) do
        hl(0, group, { ctermfg = ansi.none })
    end

    -- Headings e citações (Markdown etc.)
    hl(0, 'Title', { ctermfg = ansi.heading, bold = true })
    hl(0, '@markup.heading', { ctermfg = ansi.heading, bold = true })
    hl(0, '@markup.quote', { ctermfg = ansi.quote })

    hl(0, 'Error', { ctermfg = 1, bold = true })
    hl(0, 'Todo', { ctermfg = 0, ctermbg = 3, bold = true })

    -- Diagnostics
    hl(0, 'DiagnosticError', { ctermfg = 1 })
    hl(0, 'DiagnosticWarn', { ctermfg = 3 })
    hl(0, 'DiagnosticInfo', { ctermfg = 2 })
    hl(0, 'DiagnosticHint', { ctermfg = 6 })

    hl(0, 'DiagnosticUnderlineError', { undercurl = true, ctermfg = 1 })
    hl(0, 'DiagnosticUnderlineWarn', { undercurl = true, ctermfg = 3 })

    -- Diff
    hl(0, 'DiffAdd', { ctermfg = 2 })
    hl(0, 'DiffDelete', { ctermfg = 1 })
    hl(0, 'DiffChange', { ctermfg = 4 })
    hl(0, 'DiffText', { ctermfg = 3, bold = true })
end

local function light()
    vim.opt.background = 'light'
    vim.cmd.colorscheme('vim')

    local hl = vim.api.nvim_set_hl

    -- Paleta (vinda do tema nyxvamp obsidian do Helix)
    local c = {
        bg        = '#f0e2b3',
        fg        = '#000000',
        cursor    = '#80ffa0',
        selection = '#e0e0d0',
        line_nr   = '#404040',
        comment   = '#606060',
        string    = '#ff4500',
        func      = '#0000ff',
        green     = '#80ffa0',
        error     = '#ff0000',
        warn      = '#ffa500',
        info      = '#0000ff',
        hint      = '#00ced1',
        add       = '#008000',
        delete    = '#ff0000',
        change    = '#ffa500',
        -- extras derivados (não existem no tema original)
        subtle    = '#d8c993', -- bg um pouco mais escuro (folds, pmenu sbar)
        add_bg    = '#dfe6a8',
        change_bg = '#f0dba0',
        delete_bg = '#f2cfb0',
    }

    -- Interface
    hl(0, 'Normal', { fg = c.fg, bg = c.bg })
    hl(0, 'NormalNC', { fg = c.fg, bg = c.bg })
    hl(0, 'NormalFloat', { fg = c.fg, bg = c.bg })
    hl(0, 'FloatBorder', { fg = c.line_nr, bg = c.bg })
    hl(0, 'FloatTitle', { fg = c.fg, bg = c.bg, bold = true })

    hl(0, 'LineNr', { fg = c.line_nr, bg = c.bg })
    hl(0, 'CursorLine', { bg = c.bg }) -- sem destaque de linha
    hl(0, 'CursorLineNr', { fg = c.fg, bold = true })
    hl(0, 'CursorColumn', { bg = c.bg })
    hl(0, 'Cursor', { fg = c.fg, bg = c.cursor })
    hl(0, 'lCursor', { fg = c.fg, bg = c.cursor })
    hl(0, 'TermCursor', { fg = c.fg, bg = c.cursor })

    hl(0, 'SignColumn', { fg = c.line_nr, bg = c.bg })
    hl(0, 'ColorColumn', { bg = c.bg })

    hl(0, 'NonText', { fg = c.comment })
    hl(0, 'SpecialKey', { fg = c.comment })
    hl(0, 'EndOfBuffer', { fg = c.bg })
    hl(0, 'Whitespace', { fg = c.comment })

    hl(0, 'Conceal', { fg = c.comment })
    hl(0, 'Directory', { fg = c.func })
    hl(0, 'Title', { fg = c.fg, bold = true })
    hl(0, 'Question', { fg = c.add })
    hl(0, 'MoreMsg', { fg = c.add })
    hl(0, 'ModeMsg', { fg = c.fg })
    hl(0, 'WarningMsg', { fg = c.warn })
    hl(0, 'ErrorMsg', { fg = c.error, bold = true })

    -- Statusline
    hl(0, 'StatusLine', { fg = c.fg, bg = c.green })
    hl(0, 'StatusLineNC', { fg = c.line_nr, bg = c.bg })
    hl(0, 'StatusLineTerm', { fg = c.fg, bg = c.green })
    hl(0, 'StatusLineTermNC', { fg = c.line_nr, bg = c.bg })

    hl(0, 'WinSeparator', { fg = c.line_nr, bg = c.bg })
    hl(0, 'VertSplit', { fg = c.line_nr, bg = c.bg })

    -- Seleção e pesquisa
    hl(0, 'Visual', { bg = c.selection })
    hl(0, 'VisualNOS', { bg = c.selection })
    hl(0, 'Search', { fg = c.fg, bg = c.green })
    hl(0, 'IncSearch', { fg = c.fg, bg = c.warn })
    hl(0, 'CurSearch', { fg = c.fg, bg = c.warn })
    hl(0, 'MatchParen', { fg = c.green, bg = c.bg, bold = true })

    -- Autocomplete
    hl(0, 'Pmenu', { fg = c.fg, bg = c.bg })
    hl(0, 'PmenuSel', { fg = c.bg, bg = c.green, bold = true })
    hl(0, 'PmenuSbar', { bg = c.bg })
    hl(0, 'PmenuThumb', { bg = c.line_nr })
    hl(0, 'PmenuKind', { fg = c.fg, bg = c.bg })
    hl(0, 'PmenuKindSel', { fg = c.bg, bg = c.green })
    hl(0, 'PmenuExtra', { fg = c.comment, bg = c.bg })
    hl(0, 'PmenuExtraSel', { fg = c.bg, bg = c.green })

    hl(0, 'WildMenu', { fg = c.bg, bg = c.green, bold = true })

    -- Sintaxe básica
    hl(0, 'Comment', { fg = c.comment })

    hl(0, 'Constant', { fg = c.fg, bold = true })
    hl(0, 'String', { fg = c.string })
    hl(0, 'Character', { fg = c.string })
    hl(0, 'Number', { fg = c.fg, bold = true })
    hl(0, 'Float', { fg = c.fg, bold = true })
    hl(0, 'Boolean', { fg = c.fg, bold = true })

    hl(0, 'Identifier', { fg = c.fg })
    hl(0, 'Function', { fg = c.func, bold = true })

    hl(0, 'Statement', { fg = c.fg, bold = true })
    hl(0, 'Conditional', { fg = c.fg, bold = true })
    hl(0, 'Repeat', { fg = c.fg, bold = true })
    hl(0, 'Exception', { fg = c.fg, bold = true })
    hl(0, 'Label', { fg = c.fg, bold = true })

    hl(0, 'Keyword', { fg = c.fg, bold = true })
    hl(0, 'Operator', { fg = c.fg })
    hl(0, 'Delimiter', { fg = c.fg })

    hl(0, 'PreProc', { fg = c.fg, bold = true })
    hl(0, 'Include', { fg = c.fg, bold = true })
    hl(0, 'Define', { fg = c.fg, bold = true })
    hl(0, 'Macro', { fg = c.fg, bold = true })
    hl(0, 'PreCondit', { fg = c.fg, bold = true })

    hl(0, 'Type', { fg = c.fg, bold = true })
    hl(0, 'StorageClass', { fg = c.fg, bold = true })
    hl(0, 'Structure', { fg = c.fg, bold = true })
    hl(0, 'Typedef', { fg = c.fg, bold = true })

    hl(0, 'Special', { fg = c.fg })
    hl(0, 'SpecialChar', { fg = c.string })
    hl(0, 'Tag', { fg = c.fg })
    hl(0, 'Debug', { fg = c.fg })

    hl(0, 'Underlined', { fg = c.func, underline = true })
    hl(0, 'Ignore', { fg = c.comment })
    hl(0, 'Error', { fg = c.error, bold = true })
    hl(0, 'Todo', { fg = c.fg, bold = true })

    -- Treesitter: Keywords
    hl(0, '@keyword', { fg = c.fg, bold = true })
    hl(0, '@keyword.conditional', { fg = c.fg, bold = true })
    hl(0, '@keyword.repeat', { fg = c.fg, bold = true })
    hl(0, '@keyword.return', { fg = c.fg, bold = true })
    hl(0, '@keyword.exception', { fg = c.fg, bold = true })
    hl(0, '@keyword.import', { fg = c.fg, bold = true })
    hl(0, '@keyword.function', { fg = c.fg, bold = true })
    hl(0, '@keyword.operator', { fg = c.fg, bold = true })
    hl(0, '@keyword.modifier', { fg = c.fg, bold = true })

    -- Treesitter: Functions
    hl(0, '@function', { fg = c.func, bold = true })
    hl(0, '@function.call', { fg = c.func, bold = true })
    hl(0, '@function.builtin', { fg = c.func, bold = true })
    hl(0, '@function.method', { fg = c.func, bold = true })
    hl(0, '@function.method.call', { fg = c.func, bold = true })
    hl(0, '@method', { fg = c.func, bold = true })
    hl(0, '@method.call', { fg = c.func, bold = true })
    hl(0, '@constructor', { fg = c.fg, bold = true })

    -- Treesitter: Variables
    hl(0, '@variable', { fg = c.fg })
    hl(0, '@variable.builtin', { fg = c.fg, bold = true })
    hl(0, '@variable.parameter', { fg = c.fg })
    hl(0, '@variable.member', { fg = c.fg })
    hl(0, '@parameter', { fg = c.fg })

    -- Treesitter: Properties
    hl(0, '@property', { fg = c.fg })
    hl(0, '@field', { fg = c.fg })

    -- Treesitter: Constants
    hl(0, '@constant', { fg = c.fg, bold = true })
    hl(0, '@constant.builtin', { fg = c.fg, bold = true })
    hl(0, '@constant.macro', { fg = c.fg, bold = true })
    hl(0, '@boolean', { fg = c.fg, bold = true })
    hl(0, '@number', { fg = c.fg, bold = true })
    hl(0, '@number.float', { fg = c.fg, bold = true })

    -- Treesitter: Strings
    hl(0, '@string', { fg = c.string })
    hl(0, '@string.escape', { fg = c.string })
    hl(0, '@string.special', { fg = c.string })
    hl(0, '@character', { fg = c.string })
    hl(0, '@character.special', { fg = c.string })

    -- Treesitter: Types
    hl(0, '@type', { fg = c.fg, bold = true })
    hl(0, '@type.builtin', { fg = c.fg, bold = true })
    hl(0, '@type.definition', { fg = c.fg, bold = true })
    hl(0, '@type.qualifier', { fg = c.fg, bold = true })
    hl(0, '@namespace', { fg = c.fg, bold = true })
    hl(0, '@module', { fg = c.fg, bold = true })

    -- Treesitter: Operators e delimitadores
    hl(0, '@operator', { fg = c.fg })
    hl(0, '@punctuation', { fg = c.fg })
    hl(0, '@punctuation.bracket', { fg = c.fg })
    hl(0, '@punctuation.delimiter', { fg = c.fg })
    hl(0, '@punctuation.special', { fg = c.fg })

    -- Treesitter: Tags
    hl(0, '@tag', { fg = c.fg })
    hl(0, '@tag.attribute', { fg = c.fg })
    hl(0, '@tag.delimiter', { fg = c.fg })

    -- Treesitter: Comentários
    hl(0, '@comment', { fg = c.comment })
    hl(0, '@comment.todo', { fg = c.fg, bold = true })
    hl(0, '@comment.warning', { fg = c.warn, bold = true })
    hl(0, '@comment.error', { fg = c.error, bold = true })

    -- Treesitter: Outros
    hl(0, '@attribute', { fg = c.fg, bold = true })
    hl(0, '@label', { fg = c.fg, bold = true })
    hl(0, '@markup.heading', { fg = c.fg, bold = true })
    hl(0, '@markup.strong', { fg = c.fg, bold = true })
    hl(0, '@markup.italic', { fg = c.fg, italic = true })
    hl(0, '@markup.link', { fg = c.fg, underline = true })
    hl(0, '@markup.link.url', { fg = c.fg, underline = true })
    hl(0, '@markup.link.label', { fg = c.fg })
    hl(0, '@markup.quote', { fg = c.comment, italic = true })
    hl(0, '@markup.raw', { fg = c.string })
    hl(0, '@markup.list', { fg = c.fg })

    -- LSP: Diagnósticos
    hl(0, 'DiagnosticError', { fg = c.error })
    hl(0, 'DiagnosticWarn', { fg = c.warn })
    hl(0, 'DiagnosticInfo', { fg = c.info })
    hl(0, 'DiagnosticHint', { fg = c.hint })
    hl(0, 'DiagnosticOk', { fg = c.add })

    hl(0, 'DiagnosticSignError', { fg = c.error })
    hl(0, 'DiagnosticSignWarn', { fg = c.warn })
    hl(0, 'DiagnosticSignInfo', { fg = c.info })
    hl(0, 'DiagnosticSignHint', { fg = c.hint })

    hl(0, 'DiagnosticVirtualTextError', { fg = c.error })
    hl(0, 'DiagnosticVirtualTextWarn', { fg = c.warn })
    hl(0, 'DiagnosticVirtualTextInfo', { fg = c.info })
    hl(0, 'DiagnosticVirtualTextHint', { fg = c.hint })

    hl(0, 'DiagnosticUnderlineError', { undercurl = true, sp = c.error })
    hl(0, 'DiagnosticUnderlineWarn', { undercurl = true, sp = c.warn })
    hl(0, 'DiagnosticUnderlineInfo', { undercurl = true, sp = c.info })
    hl(0, 'DiagnosticUnderlineHint', { undercurl = true, sp = c.hint })

    hl(0, 'DiagnosticFloatingError', { fg = c.error })
    hl(0, 'DiagnosticFloatingWarn', { fg = c.warn })
    hl(0, 'DiagnosticFloatingInfo', { fg = c.info })
    hl(0, 'DiagnosticFloatingHint', { fg = c.hint })

    -- LSP: Referências
    hl(0, 'LspReferenceText', { bg = c.selection })
    hl(0, 'LspReferenceRead', { bg = c.selection })
    hl(0, 'LspReferenceWrite', { bg = c.selection, underline = true })

    -- LSP: Semantic Tokens
    hl(0, '@lsp.type.variable', { fg = c.fg })
    hl(0, '@lsp.type.parameter', { fg = c.fg })
    hl(0, '@lsp.type.function', { fg = c.func, bold = true })
    hl(0, '@lsp.type.method', { fg = c.func, bold = true })
    hl(0, '@lsp.type.keyword', { fg = c.fg, bold = true })
    hl(0, '@lsp.type.class', { fg = c.fg, bold = true })
    hl(0, '@lsp.type.enum', { fg = c.fg, bold = true })
    hl(0, '@lsp.type.interface', { fg = c.fg, bold = true })
    hl(0, '@lsp.type.property', { fg = c.fg })
    hl(0, '@lsp.type.namespace', { fg = c.fg, bold = true })
    hl(0, '@lsp.type.type', { fg = c.fg, bold = true })

    -- LSP: Semantic Modifiers
    hl(0, '@lsp.mod.readonly', { fg = c.fg })
    hl(0, '@lsp.mod.static', { fg = c.fg })
    hl(0, '@lsp.mod.defaultLibrary', { fg = c.func })

    -- LSP: Semantic Typemod
    hl(0, '@lsp.typemod.function.defaultLibrary', { fg = c.func, bold = true })
    hl(0, '@lsp.typemod.method.defaultLibrary', { fg = c.func, bold = true })

    -- Diff
    hl(0, 'DiffAdd', { fg = c.add, bg = c.add_bg })
    hl(0, 'DiffChange', { fg = c.fg, bg = c.change_bg })
    hl(0, 'DiffDelete', { fg = c.delete, bg = c.delete_bg })
    hl(0, 'DiffText', { fg = c.fg, bg = c.selection, bold = true })

    -- Git signs
    hl(0, 'GitSignsAdd', { fg = c.add })
    hl(0, 'GitSignsChange', { fg = c.change })
    hl(0, 'GitSignsDelete', { fg = c.delete })

    -- Folds
    hl(0, 'Folded', { fg = c.comment, bg = c.subtle })
    hl(0, 'FoldColumn', { fg = c.line_nr, bg = c.bg })

    -- Spell checking
    hl(0, 'SpellBad', { undercurl = true, sp = c.error })
    hl(0, 'SpellCap', { undercurl = true, sp = c.info })
    hl(0, 'SpellRare', { undercurl = true, sp = c.hint })
    hl(0, 'SpellLocal', { undercurl = true, sp = c.add })

    -- Matching
    hl(0, 'QuickFixLine', { fg = c.fg, bg = c.selection })
    hl(0, 'Substitute', { fg = c.fg, bg = c.green })

    -- Tabline
    hl(0, 'TabLine', { fg = c.line_nr, bg = c.bg })
    hl(0, 'TabLineSel', { fg = c.fg, bg = c.green, bold = true })
    hl(0, 'TabLineFill', { bg = c.bg })

    -- Messages
    hl(0, 'MsgArea', { fg = c.fg })
    hl(0, 'MsgSeparator', { fg = c.line_nr })

    -- Additional UI
    hl(0, 'Scrollbar', { bg = c.bg })
    hl(0, 'ScrollbarHandle', { bg = c.line_nr })
end

local function vim_vim()
    vim.opt.background = 'dark'
    vim.cmd.colorscheme('vim')

    local hl = vim.api.nvim_set_hl

    -- Prioridades de realce
    if vim.hl and vim.hl.priorities then
        vim.hl.priorities.treesitter = 100
        vim.hl.priorities.semantic_tokens = 90
    end

    -- Interface
    hl(0, 'Normal', { fg = '#dddddd', bg = '#000000' })
    hl(0, 'NormalNC', { fg = '#dddddd', bg = '#000000' })
    hl(0, 'NormalFloat', { fg = '#dddddd', bg = '#000000' })
    hl(0, 'FloatBorder', { fg = '#505050', bg = '#000000' })
    hl(0, 'FloatTitle', { fg = '#0dcdcd', bg = '#000000', bold = true })

    hl(0, 'LineNr', { fg = '#858585', bg = '#000000' })
    hl(0, 'CursorLine', { bg = '#181818' })
    hl(0, 'CursorLineNr', { fg = '#dddddd', bold = true })
    hl(0, 'CursorColumn', { bg = '#181818' })

    hl(0, 'SignColumn', { fg = '#858585', bg = '#000000' })
    hl(0, 'ColorColumn', { bg = '#181818' })

    hl(0, 'NonText', { fg = '#505050' })
    hl(0, 'SpecialKey', { fg = '#505050' })
    hl(0, 'EndOfBuffer', { fg = '#000000' })
    hl(0, 'Whitespace', { fg = '#505050' })

    hl(0, 'Conceal', { fg = '#888888' })
    hl(0, 'Directory', { fg = '#0dcdcd' })
    hl(0, 'Title', { fg = '#0dcdcd', bold = true })
    hl(0, 'Question', { fg = '#19cb00' })
    hl(0, 'MoreMsg', { fg = '#19cb00' })
    hl(0, 'ModeMsg', { fg = '#dddddd' })
    hl(0, 'WarningMsg', { fg = '#af5f00' })
    hl(0, 'ErrorMsg', { fg = '#cc0403', bold = true })

    -- Statusline
    hl(0, 'StatusLine', { fg = '#dddddd', bg = '#303030' })
    hl(0, 'StatusLineNC', { fg = '#888888', bg = '#181818' })
    hl(0, 'StatusLineTerm', { fg = '#dddddd', bg = '#303030' })
    hl(0, 'StatusLineTermNC', { fg = '#888888', bg = '#181818' })

    hl(0, 'WinSeparator', { fg = '#505050', bg = '#000000' })
    hl(0, 'VertSplit', { fg = '#505050', bg = '#000000' })

    -- Seleção e pesquisa
    hl(0, 'Visual', { bg = '#303030' })
    hl(0, 'VisualNOS', { bg = '#303030' })
    hl(0, 'Search', { fg = '#000000', bg = '#ffff00' })
    hl(0, 'IncSearch', { fg = '#000000', bg = '#ffaf00' })
    hl(0, 'CurSearch', { fg = '#000000', bg = '#ffaf00' })
    hl(0, 'MatchParen', { fg = '#0dcdcd', bold = true })

    -- Autocomplete
    hl(0, 'Pmenu', { fg = '#dddddd', bg = '#181818' })
    hl(0, 'PmenuSel', { fg = '#ffffff', bg = '#303030', bold = true })
    hl(0, 'PmenuSbar', { bg = '#181818' })
    hl(0, 'PmenuThumb', { bg = '#858585' })
    hl(0, 'PmenuKind', { fg = '#0dcdcd', bg = '#181818' })
    hl(0, 'PmenuKindSel', { fg = '#0dcdcd', bg = '#303030' })
    hl(0, 'PmenuExtra', { fg = '#888888', bg = '#181818' })
    hl(0, 'PmenuExtraSel', { fg = '#888888', bg = '#303030' })
    hl(0, 'WildMenu', { fg = '#ffffff', bg = '#303030', bold = true })

    -- Sintaxe básica
    hl(0, 'Comment', { fg = '#875fff' })

    hl(0, 'Constant', { fg = '#dddddd' })
    hl(0, 'String', { fg = '#cc0403' })
    hl(0, 'Character', { fg = '#cc0403' })
    hl(0, 'Number', { fg = '#dddddd' })
    hl(0, 'Float', { fg = '#dddddd' })
    hl(0, 'Boolean', { fg = '#19cb00' })

    hl(0, 'Identifier', { fg = '#dddddd' })
    hl(0, 'Function', { fg = '#dddddd' })

    hl(0, 'Statement', { fg = '#af5f00' })
    hl(0, 'Conditional', { fg = '#af5f00' })
    hl(0, 'Repeat', { fg = '#af5f00' })
    hl(0, 'Exception', { fg = '#af5f00' })
    hl(0, 'Label', { fg = '#af5f00' })

    hl(0, 'Keyword', { fg = '#af5f00' })
    hl(0, 'Operator', { fg = '#19cb00' })
    hl(0, 'Delimiter', { fg = '#0dcdcd' })

    hl(0, 'PreProc', { fg = '#af5f00' })
    hl(0, 'Include', { fg = '#af5f00' })
    hl(0, 'Define', { fg = '#af5f00' })
    hl(0, 'Macro', { fg = '#cb1ed1' })
    hl(0, 'PreCondit', { fg = '#af5f00' })

    hl(0, 'Type', { fg = '#dddddd' })
    hl(0, 'StorageClass', { fg = '#af5f00' })
    hl(0, 'Structure', { fg = '#dddddd' })
    hl(0, 'Typedef', { fg = '#dddddd' })

    hl(0, 'Special', { fg = '#0dcdcd' })
    hl(0, 'SpecialChar', { fg = '#cc0403' })
    hl(0, 'Tag', { fg = '#0dcdcd' })
    hl(0, 'Debug', { fg = '#cb1ed1' })

    hl(0, 'Underlined', { fg = '#0dcdcd', underline = true })
    hl(0, 'Ignore', { fg = '#505050' })
    hl(0, 'Error', { fg = '#cc0403', bold = true })
    hl(0, 'Todo', { fg = '#19cb00', bold = true })

    -- Treesitter: Keywords
    hl(0, '@keyword', { fg = '#af5f00' })
    hl(0, '@keyword.conditional', { fg = '#af5f00' })
    hl(0, '@keyword.repeat', { fg = '#af5f00' })
    hl(0, '@keyword.return', { fg = '#af5f00' })
    hl(0, '@keyword.exception', { fg = '#af5f00' })
    hl(0, '@keyword.import', { fg = '#af5f00' })
    hl(0, '@keyword.function', { fg = '#af5f00' })
    hl(0, '@keyword.operator', { fg = '#af5f00' })
    hl(0, '@keyword.modifier', { fg = '#af5f00' })

    -- Treesitter: Functions
    hl(0, '@function', { fg = '#dddddd' })
    hl(0, '@function.call', { fg = '#cb1ed1' })
    hl(0, '@function.builtin', { fg = '#19cb00' })
    hl(0, '@function.method', { fg = '#dddddd' })
    hl(0, '@function.method.call', { fg = '#cb1ed1' })
    hl(0, '@method', { fg = '#dddddd' })
    hl(0, '@method.call', { fg = '#cb1ed1' })
    hl(0, '@constructor', { fg = '#dddddd' })

    -- Treesitter: Variables
    hl(0, '@variable', { fg = '#dddddd' })
    hl(0, '@variable.builtin', { fg = '#0dcdcd' })
    hl(0, '@variable.parameter', { fg = '#dddddd' })
    hl(0, '@variable.member', { fg = '#dddddd' })
    hl(0, '@parameter', { fg = '#dddddd' })

    -- Treesitter: Properties
    hl(0, '@property', { fg = '#19cb00' })
    hl(0, '@field', { fg = '#19cb00' })

    -- Treesitter: Constants
    hl(0, '@constant', { fg = '#dddddd' })
    hl(0, '@constant.builtin', { fg = '#dddddd' })
    hl(0, '@constant.macro', { fg = '#cb1ed1' })
    hl(0, '@boolean', { fg = '#19cb00' })
    hl(0, '@number', { fg = '#dddddd' })
    hl(0, '@number.float', { fg = '#dddddd' })

    -- Treesitter: Strings
    hl(0, '@string', { fg = '#cc0403' })
    hl(0, '@string.escape', { fg = '#cc0403' })
    hl(0, '@string.special', { fg = '#cc0403' })
    hl(0, '@character', { fg = '#cc0403' })
    hl(0, '@character.special', { fg = '#cc0403' })

    -- Treesitter: Types
    hl(0, '@type', { fg = '#dddddd' })
    hl(0, '@type.builtin', { fg = '#19cb00' })
    hl(0, '@type.definition', { fg = '#dddddd' })
    hl(0, '@type.qualifier', { fg = '#af5f00' })
    hl(0, '@namespace', { fg = '#dddddd' })
    hl(0, '@module', { fg = '#dddddd' })

    -- Treesitter: Operators e delimitadores
    hl(0, '@operator', { fg = '#19cb00' })
    hl(0, '@punctuation', { fg = '#0dcdcd' })
    hl(0, '@punctuation.bracket', { fg = '#0dcdcd' })
    hl(0, '@punctuation.delimiter', { fg = '#0dcdcd' })
    hl(0, '@punctuation.special', { fg = '#0dcdcd' })

    -- Treesitter: Tags
    hl(0, '@tag', { fg = '#0dcdcd' })
    hl(0, '@tag.attribute', { fg = '#dddddd' })
    hl(0, '@tag.delimiter', { fg = '#0dcdcd' })

    -- Treesitter: Comments
    hl(0, '@comment', { fg = '#875fff' })
    hl(0, '@comment.todo', { fg = '#19cb00', bold = true })
    hl(0, '@comment.warning', { fg = '#af5f00', bold = true })
    hl(0, '@comment.error', { fg = '#cc0403', bold = true })

    -- Treesitter: Outros
    hl(0, '@attribute', { fg = '#0dcdcd' })
    hl(0, '@label', { fg = '#af5f00' })
    hl(0, '@markup.heading', { fg = '#0dcdcd', bold = true })
    hl(0, '@markup.strong', { fg = '#dddddd', bold = true })
    hl(0, '@markup.italic', { fg = '#dddddd', italic = true })
    hl(0, '@markup.link', { fg = '#0dcdcd', underline = true })
    hl(0, '@markup.raw', { fg = '#cc0403' })
    hl(0, '@markup.list', { fg = '#0dcdcd' })

    -- Bash: Variables
    hl(0, '@variable.bash', { fg = '#cb1ed1' })
    hl(0, '@variable.parameter.bash', { fg = '#cb1ed1' })
    hl(0, '@variable.builtin.bash', { fg = '#cb1ed1' })

    -- Bash: Special variables ($@, $*, $?, $$, $!, $# etc.)
    hl(0, '@variable.builtin', { fg = '#cb1ed1' })

    -- Bash: Boolean e Null
    hl(0, '@boolean.bash', { fg = '#cc0403' })
    hl(0, '@constant.builtin.bash', { fg = '#cc0403' })

    -- LSP: Semantic Tokens (fallback)
    hl(0, '@lsp.type.variable', { fg = '#dddddd' })
    hl(0, '@lsp.type.parameter', { fg = '#dddddd' })
    hl(0, '@lsp.type.function', { fg = '#cb1ed1' })
    hl(0, '@lsp.type.method', { fg = '#cb1ed1' })
    hl(0, '@lsp.type.keyword', { fg = '#af5f00' })
    hl(0, '@lsp.type.class', { fg = '#dddddd' })
    hl(0, '@lsp.type.enum', { fg = '#dddddd' })
    hl(0, '@lsp.type.interface', { fg = '#dddddd' })
    hl(0, '@lsp.type.property', { fg = '#19cb00' })
    hl(0, '@lsp.type.namespace', { fg = '#dddddd' })
    hl(0, '@lsp.type.type', { fg = '#dddddd' })

    -- LSP: Semantic Modifiers
    hl(0, '@lsp.mod.readonly', { fg = '#dddddd' })
    hl(0, '@lsp.mod.static', { fg = '#dddddd' })
    hl(0, '@lsp.mod.defaultLibrary', { fg = '#19cb00' })

    -- LSP: Semantic Typemod
    hl(0, '@lsp.typemod.function.defaultLibrary', { fg = '#19cb00' })
    hl(0, '@lsp.typemod.method.defaultLibrary', { fg = '#19cb00' })

    -- Diagnósticos
    hl(0, 'DiagnosticError', { fg = '#cc0403' })
    hl(0, 'DiagnosticWarn', { fg = '#af5f00' })
    hl(0, 'DiagnosticInfo', { fg = '#0dcdcd' })
    hl(0, 'DiagnosticHint', { fg = '#19cb00' })
    hl(0, 'DiagnosticOk', { fg = '#19cb00' })

    hl(0, 'DiagnosticSignError', { fg = '#cc0403' })
    hl(0, 'DiagnosticSignWarn', { fg = '#af5f00' })
    hl(0, 'DiagnosticSignInfo', { fg = '#0dcdcd' })
    hl(0, 'DiagnosticSignHint', { fg = '#19cb00' })

    hl(0, 'DiagnosticVirtualTextError', { fg = '#cc0403' })
    hl(0, 'DiagnosticVirtualTextWarn', { fg = '#af5f00' })
    hl(0, 'DiagnosticVirtualTextInfo', { fg = '#0dcdcd' })
    hl(0, 'DiagnosticVirtualTextHint', { fg = '#19cb00' })

    hl(0, 'DiagnosticUnderlineError', { undercurl = true, sp = '#cc0403' })
    hl(0, 'DiagnosticUnderlineWarn', { undercurl = true, sp = '#af5f00' })
    hl(0, 'DiagnosticUnderlineInfo', { undercurl = true, sp = '#0dcdcd' })
    hl(0, 'DiagnosticUnderlineHint', { undercurl = true, sp = '#19cb00' })

    hl(0, 'DiagnosticFloatingError', { fg = '#cc0403' })
    hl(0, 'DiagnosticFloatingWarn', { fg = '#af5f00' })
    hl(0, 'DiagnosticFloatingInfo', { fg = '#0dcdcd' })
    hl(0, 'DiagnosticFloatingHint', { fg = '#19cb00' })

    -- Referências LSP
    hl(0, 'LspReferenceText', { bg = '#303030' })
    hl(0, 'LspReferenceRead', { bg = '#303030' })
    hl(0, 'LspReferenceWrite', { bg = '#303030', underline = true })

    -- Diff
    hl(0, 'DiffAdd', { fg = '#19cb00', bg = '#101a10' })
    hl(0, 'DiffChange', { fg = '#0dcdcd', bg = '#101818' })
    hl(0, 'DiffDelete', { fg = '#cc0403', bg = '#1a1010' })
    hl(0, 'DiffText', { fg = '#ffffff', bg = '#303030', bold = true })

    -- Git signs
    hl(0, 'GitSignsAdd', { fg = '#19cb00' })
    hl(0, 'GitSignsChange', { fg = '#0dcdcd' })
    hl(0, 'GitSignsDelete', { fg = '#cc0403' })

    -- Folds
    hl(0, 'Folded', { fg = '#888888', bg = '#181818' })
    hl(0, 'FoldColumn', { fg = '#858585', bg = '#000000' })

    -- Spell checking
    hl(0, 'SpellBad', { undercurl = true, sp = '#cc0403' })
    hl(0, 'SpellCap', { undercurl = true, sp = '#0dcdcd' })
    hl(0, 'SpellRare', { undercurl = true, sp = '#cb1ed1' })
    hl(0, 'SpellLocal', { undercurl = true, sp = '#19cb00' })

    -- Matching
    hl(0, 'QuickFixLine', { fg = '#ffffff', bg = '#303030' })
    hl(0, 'Substitute', { fg = '#000000', bg = '#ffff00' })

    -- Tabline
    hl(0, 'TabLine', { fg = '#888888', bg = '#181818' })
    hl(0, 'TabLineSel', { fg = '#ffffff', bg = '#303030', bold = true })
    hl(0, 'TabLineFill', { bg = '#181818' })

    -- Terminal
    hl(0, 'TermCursor', { reverse = true })

    -- Messages
    hl(0, 'MsgArea', { fg = '#dddddd' })
    hl(0, 'MsgSeparator', { fg = '#505050' })

    -- Additional UI
    hl(0, 'Scrollbar', { bg = '#181818' })
    hl(0, 'ScrollbarHandle', { bg = '#505050' })
end

function ColorMyPencils(color)
    -- color = color or "alabaster"
    --color = color or "quiet"

    local ok = pcall(vim.cmd.colorscheme, color)
    if not ok then
        return
    end

    --dark()
    --gruber()
    reverse()
    --modus()
    --light()
    --light2()
    --font_lock_mode()
    remove_all_italics()

    vim.api.nvim_set_hl(0, "Cursor", { fg = "#1e1e2e", bg = "#ff8800" })
    vim.api.nvim_set_hl(0, "lCursor", { fg = "#1e1e2e", bg = "#ff8800" })
    -- vim.api.nvim_set_hl(0, "TabLine", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "TabLineFill", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "WinSeparator", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "EndOfBuffer", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "Pmenu", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "SignColumn", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "FoldColumn", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "LineNr", { fg = "#393939" })
    -- vim.api.nvim_set_hl(0, "MsgArea", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "TabSep", { fg = "#555555" })
    -- vim.api.nvim_set_hl(0, "WinBar", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "WinBarNC", { bg = "none" })
    -- vim.api.nvim_set_hl(0, "TabLineSel", { bold = true, fg = "#e5c07b" })

    -- local float_bg = "#1e1e1e"
    -- vim.api.nvim_set_hl(0, "NormalFloat", { bg = float_bg })
    -- vim.api.nvim_set_hl(0, "FloatBorder", { bg = float_bg })
    -- vim.api.nvim_set_hl(0, "Pmenu", { bg = float_bg })
    --

    --vim.opt.guicursor = "n-v-c:block-Cursor/lCursor,i:ver25-Cursor/lCursor,r-cr:hor20-Cursor/lCursor"
    vim.opt.guicursor = "n-v-c:block-Cursor/lCursor,i:block-Cursor/lCursor,r-cr:block-Cursor/lCursor"
end

ColorMyPencils()
