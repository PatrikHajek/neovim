vim.api.nvim_buf_set_var(0, 'current_compiler', 'zig_build_test')

vim.opt_local.makeprg = 'zig build test'

vim.opt_local.errorformat = {
  -- Skip secondary error-log panic
  '%-G%.%#panic: error logs detected',
  -- Compile errors
  '%f:%l:%c: %trror: %m',
  -- Inside an error: skip stdlib/test_runner frames, then close on the first user frame
  '%-C%.%#/lib/zig/%.%#',
  '%-C%.%#/lib/std/%.%#',
  '%-C%.%#/lib/compiler/%.%#',
  '%Z%\\s%#%f:%l:%c: 0x%*[0-9a-fA-F] in %.%#',
  -- Start a single entry on scoped error logs (e.g. SafeAllocator leak), panics, or failed tests
  '%E%\\s%#[%.%#] (err): %m',
  '%E%\\s%#thread %*[0-9] panic: %m',
  "%Eerror: '%m' failed: %.%#/lib/zig/%.%#",
  "%Eerror: '%m' failed: %.%#/lib/std/%.%#",
  "%Eerror: '%m' failed: %.%#/lib/compiler/%.%#",
  "%trror: '%m' failed: %f:%l:%c: 0x%*[0-9a-fA-F] in %.%#",
  "%Eerror: '%.%#' failed: %m",
  "%Eerror: '%m' failed:",
  -- Ignore snippet/caret/extra lines while scanning for the first user frame
  '%-C%.%#',
  -- Drop all remaining stack frames, build summaries, and noise
  '%-G%.%#',
}
