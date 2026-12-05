"""逐进程验证窗口布局，避免备用缓冲区与未保存状态互相污染。"""
import pathlib
import shutil
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent
nvim = shutil.which('nvim')
if not nvim:
    raise SystemExit('找不到 nvim')
cases = ['single_left', 'repeat_and_reverse', 'sv_right', 'sv_left',
         'reuse_right', 'reuse_left', 'dirty_target', 'dirty_current_and_alternate',
         'no_alternate', 'sv_from_original', 'three_windows', 'special_current', 'special_neighbor', 'preview_neighbor', 'fixed_neighbor', 'wipe_target']
commands = [[str(root / 'buffer_placement.lua')]] + [[str(root / 'buffer_placement_cases.lua'), case] for case in cases]
commands += [[str(root / 'buffer_placement_vertical.lua'), side, scenario]
             for side in ('up', 'down')
             for scenario in ('single', 'reuse', 'sh', 'dirty_target', 'dirty_source', 'no_alternate', 'protected')]
passed = 0
for command in commands:
    result = subprocess.run([nvim, '--headless', '-u', 'NONE', '-i', 'NONE', '-l', *command],
                            capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=20)
    print((result.stdout + result.stderr).strip())
    passed += result.returncode == 0
print(f'RESULT {passed}/{len(commands)} passed')
sys.exit(0 if passed == len(commands) else 1)
