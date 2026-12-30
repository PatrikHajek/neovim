vim.api.nvim_buf_set_var(0, 'current_compiler', 'zig_test')

vim.opt_local.makeprg = 'zig test %:S $*'

vim.opt_local.errorformat = {
  -- Skip passing, skipped, and secondary error-log panic
  '%-G%*[0-9]/%*[0-9] %.%#...OK',
  '%-G%*[0-9]/%*[0-9] %.%#...SKIP',
  '%-G%.%#panic: error logs detected',
  -- Compile errors
  '%f:%l:%c: %trror: %m',
  -- Inside an error: ignore FAIL lines and stdlib/test_runner frames, then close on the first user frame
  '%-CFAIL (%.%#)',
  '%-C%*[0-9]/%*[0-9] %.%#...FAIL (%.%#)',
  '%-C%.%#/lib/zig/%.%#',
  '%-C%.%#/lib/std/%.%#',
  '%-C%.%#/lib/compiler/%.%#',
  '%Z%f:%l:%c: 0x%*[0-9a-fA-F] in %.%#',
  -- Start a single entry on scoped error logs (e.g. SafeAllocator leak), panics, or failing tests
  '%E%*[0-9]/%*[0-9] %.%#...[%.%#] (err): %m',
  '%E[%.%#] (err): %m',
  '%E%*[0-9]/%*[0-9] %.%#...thread %*[0-9] panic: %m',
  '%Ethread %*[0-9] panic: %m',
  [[%+Eexpected %.%#\, found %.%#]],
  '%E%*[0-9]/%*[0-9] %.%#...%m',
  -- Ignore snippet/caret/extra lines while scanning for the first user frame
  '%-C%.%#',
  -- Drop generic trailing failure wrapper, keep other standalone errors
  '%-Gerror: the following %.%#',
  '%trror: %m',
  -- Drop all remaining stack frames and noise
  '%-G%.%#',
}
