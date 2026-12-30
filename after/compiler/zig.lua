vim.api.nvim_buf_set_var(0, 'current_compiler', 'zig')

vim.opt_local.makeprg = 'zig build check'

-- Note that the other compilers (zig_build, zig_build_exe and zig_test) depend on this errorformat;
-- they don't set any themselves, they just set makeprg.
vim.opt_local.errorformat = {
  [[%f:%l:%c: %trror: %m]],
  [[%-G%.%#]],
}
