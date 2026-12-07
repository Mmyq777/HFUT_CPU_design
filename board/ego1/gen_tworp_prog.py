"""重新设计测试用例：让每个 LED 值都能一眼验证对错。

设计原则：
  1. 每个写回值互不相同（能分辨是哪条指令）
  2. 除法结果要"不像直观猜测"（证明真的算了，不是蒙的）
  3. 乘法结果要足够大（证明乘法真的生效）
  4. 用 16 位 LED 能看到完整的值

最终方案：
  addiu r1, 200       -> 200 (0x00C8)   大数，能看出是数据
  addiu r2, 7         -> 7   (0x0007)
  mul   r4, r1, r2    -> 1400 (0x0578)  大数，乘法结果明显
  addiu r3, 100       -> 100 (0x0064)   分隔用
  div   r5, r1, r2    -> 28  (0x001C)   200/7=28 余 4，不是 1 也不是 2

LED 序列：200 -> 7 -> 1400 -> 100 -> 28
每个值都不同，且乘法/除法结果需要真的计算才能得出。
"""

import io


def enc_addiu(rt, rs, imm):
    return (0x09 << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)


def enc_mul(rd, rs, rt):
    return (0x1C << 26) | (rs << 21) | (rt << 16) | (rd << 11) | 0x02


def enc_div(rd, rs, rt):
    return (0x00 << 26) | (rs << 21) | (rt << 16) | (rd << 11) | 0x1A


def enc_j(target):
    return (0x02 << 26) | (target & 0x03FFFFFF)


prog = [
    (0x00, 'addiu $1, $0, 200',   enc_addiu(1, 0, 200),  'r1 = 200'),
    (0x04, 'addiu $2, $0, 7',     enc_addiu(2, 0, 7),    'r2 = 7'),
    (0x08, 'mul   $4, $1, $2',    enc_mul(4, 1, 2),      'r4 = 1400'),
    (0x0C, 'addiu $3, $0, 100',   enc_addiu(3, 0, 100),  'r3 = 100'),
    (0x10, 'div   $5, $1, $2',    enc_div(5, 1, 2),      'r5 = 28'),
    (0x14, 'j     0x14',          enc_j(0x14 >> 2),      'loop'),
]

lines = []
print('%-6s %-22s %-10s %-12s %s' % ('addr', 'asm', 'hex', 'LED', 'effect'))
print('-' * 74)
for addr, asm, code, eff in prog:
    hexw = '%08X' % code
    lines.append(hexw)
    # 计算预期 LED 值
    if 'r1 =' in eff:
        led = '0x%04X' % 200
    elif 'r2 =' in eff:
        led = '0x%04X' % 7
    elif 'r4 =' in eff:
        led = '0x%04X' % 1400
    elif 'r3 =' in eff:
        led = '0x%04X' % 100
    elif 'r5 =' in eff:
        led = '0x%04X' % 28
    else:
        led = '(不变)'
    print('0x%02X   %-22s %-10s %-12s %s' % (addr, asm, hexw, led, eff))

for path in [r'D:\CA\work_cpu\addr_4bit\addr_4bit.srcs\sources_1\new\program.mem',
             r'D:\CA\work_cpu\board\ego1\tests\mul_writeback\program_two_rp.mem']:
    io.open(path, 'w', encoding='ascii', newline='\n').write('\n'.join(lines) + '\n')
    print('written:', path)

print()
print('=== 数值校验 ===')
print('乘法: 200 * 7   = %d' % (200 * 7))
print('除法: 200 / 7   = %d 余 %d' % (200 // 7, 200 % 7))
print()
print('LED 十六进制: 0x00C8 -> 0x0007 -> 0x0578 -> 0x0064 -> 0x001C')
print('LED 十进制  : 200 -> 7 -> 1400 -> 100 -> 28')