"""生成含两条连续 div 指令的测试程序。

设计要点：
  0x00 addiu $1, $0, 200   -> r1 = 200   被除数
  0x04 addiu $2, $0, 7     -> r2 = 7     除数
  0x08 addiu $3, $0, 45    -> r3 = 45    第二个被除数（分隔 + 新操作数）
  0x0C div   $4, $1, $2    -> r4 = 28    【第一条 div】200 / 7
  0x10 div   $5, $3, $2    -> r5 = 6     【第二条 div，紧挨着】45 / 7
  0x14 j     0x14

验证重点：
  1. 两条 div 连续执行，中间没有其他指令
  2. div_done 标志必须在第一条 div 完成后正确清零，
     否则第二条 div 会拿不到结果（这正是"握手重复触发"bug 的反面）
  3. 两条结果不同（28 和 6），LED 能看出两条都真的算了

LED 序列：200 -> 7 -> 45 -> 28 -> 6
"""

import io


def enc_addiu(rt, rs, imm):
    return (0x09 << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)


def enc_div(rd, rs, rt):
    return (0x00 << 26) | (rs << 21) | (rt << 16) | (rd << 11) | 0x1A


def enc_j(target):
    return (0x02 << 26) | (target & 0x03FFFFFF)


prog = [
    (0x00, 'addiu $1, $0, 200', enc_addiu(1, 0, 200), 'r1 = 200'),
    (0x04, 'addiu $2, $0, 7',   enc_addiu(2, 0, 7),   'r2 = 7'),
    (0x08, 'addiu $3, $0, 45',  enc_addiu(3, 0, 45),  'r3 = 45'),
    (0x0C, 'div   $4, $1, $2',  enc_div(4, 1, 2),     'r4 = 28  <-- div #1'),
    (0x10, 'div   $5, $3, $2',  enc_div(5, 3, 2),     'r5 = 6   <-- div #2'),
    (0x14, 'j     0x14',        enc_j(0x14 >> 2),     'loop'),
]

lines = []
print('%-6s %-20s %-10s %s' % ('addr', 'asm', 'hex', 'result'))
print('-' * 60)
for addr, asm, code, eff in prog:
    hexw = '%08X' % code
    lines.append(hexw)
    print('0x%02X   %-20s %-10s %s' % (addr, asm, hexw, eff))

for path in [r'D:\CA\work_cpu\addr_4bit\addr_4bit.srcs\sources_1\new\program.mem',
             r'D:\CA\work_cpu\board\ego1\tests\mul_writeback\program_two_rp.mem']:
    io.open(path, 'w', encoding='ascii', newline='\n').write('\n'.join(lines) + '\n')
    print('written:', path)

print()
print('=== 数值校验 ===')
print('200 / 7 = %d 余 %d   (div #1)' % (200 // 7, 200 % 7))
print('45  / 7 = %d 余 %d   (div #2)' % (45 // 7, 45 % 7))
print()
print('LED 十六进制: 0x00C8 -> 0x0007 -> 0x002D -> 0x001C -> 0x0006')
print('LED 十进制  : 200 -> 7 -> 45 -> 28 -> 6')