#!/usr/bin/env python3
"""Kiya Pro — Persian/Arabic terminal display reshaper.

Termux's terminal emulator does not shape Arabic-script text (no
joining, no bidi), so Persian UI text renders reversed and
letter-by-letter. This script converts each line to Unicode
Presentation Forms-B in *visual* order, which such terminals
display correctly (joined letters, right-to-left flow).

stdin -> stdout, line by line. Pure standard library.
Disable in Kiya Pro with AK_FA_RESHAPE=0 on proper-bidi terminals.
"""
import sys

# char -> (isolated, final, initial, medial, dual_joining)
# Codepoints verified against Unicode Arabic Presentation Forms-B.
FORMS = {
    'ا': ('\uFE8D', '\uFE8E', None, None, False),
    'آ': ('\uFE81', '\uFE82', None, None, False),
    'أ': ('\uFE83', '\uFE84', None, None, False),
    'ب': ('\uFE8F', '\uFE90', '\uFE91', '\uFE92', True),
    'پ': ('\uFB56', '\uFB57', '\uFB58', '\uFB59', True),
    'ت': ('\uFE95', '\uFE96', '\uFE97', '\uFE98', True),
    'ث': ('\uFE99', '\uFE9A', '\uFE9B', '\uFE9C', True),
    'ج': ('\uFE9D', '\uFE9E', '\uFE9F', '\uFEA0', True),
    'چ': ('\uFB7A', '\uFB7B', '\uFB7C', '\uFB7D', True),
    'ح': ('\uFEA1', '\uFEA2', '\uFEA3', '\uFEA4', True),
    'خ': ('\uFEA5', '\uFEA6', '\uFEA7', '\uFEA8', True),
    'د': ('\uFEA9', '\uFEAA', None, None, False),
    'ذ': ('\uFEAB', '\uFEAC', None, None, False),
    'ر': ('\uFEAD', '\uFEAE', None, None, False),
    'ز': ('\uFEAF', '\uFEB0', None, None, False),
    'ژ': ('\uFB8A', '\uFB8B', None, None, False),
    'س': ('\uFEB1', '\uFEB2', '\uFEB3', '\uFEB4', True),
    'ش': ('\uFEB5', '\uFEB6', '\uFEB7', '\uFEB8', True),
    'ص': ('\uFEB9', '\uFEBA', '\uFEBB', '\uFEBC', True),
    'ض': ('\uFEBD', '\uFEBE', '\uFEBF', '\uFEC0', True),
    'ط': ('\uFEC1', '\uFEC2', '\uFEC3', '\uFEC4', True),
    'ظ': ('\uFEC5', '\uFEC6', '\uFEC7', '\uFEC8', True),
    'ع': ('\uFEC9', '\uFECA', '\uFECB', '\uFECC', True),
    'غ': ('\uFECD', '\uFECE', '\uFECF', '\uFED0', True),
    'ف': ('\uFED1', '\uFED2', '\uFED3', '\uFED4', True),
    'ق': ('\uFED5', '\uFED6', '\uFED7', '\uFED8', True),
    'ک': ('\uFB8E', '\uFB8F', '\uFB90', '\uFB91', True),
    'گ': ('\uFB92', '\uFB93', '\uFB94', '\uFB95', True),
    'ل': ('\uFEDD', '\uFEDE', '\uFEDF', '\uFEE0', True),
    'م': ('\uFEE1', '\uFEE2', '\uFEE3', '\uFEE4', True),
    'ن': ('\uFEE5', '\uFEE6', '\uFEE7', '\uFEE8', True),
    'ه': ('\uFEE9', '\uFEEA', '\uFEEB', '\uFEEC', True),
    'و': ('\uFEED', '\uFEEE', None, None, False),
    'ی': ('\uFBFC', '\uFBFD', '\uFBFE', '\uFBFF', True),
    'ك': ('\uFED9', '\uFEDA', '\uFEDB', '\uFEDC', True),
    'ي': ('\uFEF1', '\uFEF2', '\uFEF3', '\uFEF4', True),
    'ة': ('\uFE93', '\uFE94', None, None, False),
    'ؤ': ('\uFE85', '\uFE86', None, None, False),
    'ئ': ('\uFE89', '\uFE8A', '\uFE8B', '\uFE8C', True),
    'ى': ('\uFEEF', '\uFEF0', '\uFBE8', '\uFBE9', True),
}

DIACRITIC_RANGES = ((0x064B, 0x0652), (0x0670, 0x0670), (0x06D6, 0x06DC),
                    (0x06DF, 0x06E4), (0x06E7, 0x06E8), (0x06EA, 0x06ED))
RTL_PUNCT = {'\u060C', '\u061B', '\u061F'}   # ، ؛ ؟
ZWNJ = '\u200C'
ZWJ = '\u200D'


def _is_diacritic(ch):
    o = ord(ch)
    return any(lo <= o <= hi for lo, hi in DIACRITIC_RANGES)


def _is_rtl(ch):
    return ch in FORMS or ch in RTL_PUNCT or ch in (ZWNJ, ZWJ) or _is_diacritic(ch)


def _shape_run(run):
    """Shape one RTL run (logical order) -> visual order string."""
    items = []  # [kind, char, marks] kind: L letter | R raw | J joiner
    i = 0
    n = len(run)
    while i < n:
        ch = run[i]
        if ch in FORMS:
            marks = ''
            j = i + 1
            while j < n and _is_diacritic(run[j]):
                marks += run[j]
                j += 1
            items.append(['L', ch, marks])
            i = j
        elif ch == ZWJ:
            items.append(['J', ch, ''])
            i += 1
        else:
            items.append(['R', ch, ''])
            i += 1

    def _neighbour(idx, step):
        k = idx + step
        while 0 <= k < len(items) and items[k][0] == 'J':
            k += step
        if 0 <= k < len(items) and items[k][0] == 'L':
            return items[k]
        return None

    out = []
    for idx, (kind, ch, marks) in enumerate(items):
        if kind == 'R':
            out.append(ch)
        elif kind == 'J':
            out.append('')
        else:
            iso, fin, ini, med, dual = FORMS[ch]
            prev = _neighbour(idx, -1)
            nxt = _neighbour(idx, 1)
            joins_prev = prev is not None and FORMS[prev[1]][4]
            joins_next = nxt is not None and dual
            if dual:
                form = med if (joins_prev and joins_next) else \
                    ini if joins_next else \
                    fin if joins_prev else iso
            else:
                form = fin if joins_prev else iso
            out.append(form + marks)
    out.reverse()
    return ''.join(out)


def _runs(line):
    runs = []
    cur = ''
    cur_rtl = None
    for ch in line:
        rtl = _is_rtl(ch)
        if cur_rtl is None or rtl == cur_rtl:
            cur += ch
            cur_rtl = rtl
        else:
            runs.append((cur_rtl, cur))
            cur = ch
            cur_rtl = rtl
    if cur:
        runs.append((bool(cur_rtl), cur))
    return runs


def reshape_line(line):
    if not line:
        return line
    runs = _runs(line)
    if not any(rtl for rtl, _ in runs):
        return line
    # Base direction = first strong run (RTL letters or Latin letters).
    base_rtl = False
    for rtl, text in runs:
        if rtl and any(c in FORMS for c in text):
            base_rtl = True
            break
        if not rtl and any(c.isalpha() and ord(c) < 0x0250 for c in text):
            base_rtl = False
            break
    shaped = [_shape_run(text) if rtl else text for rtl, text in runs]
    if base_rtl:
        shaped.reverse()
    return ''.join(shaped)


def main():
    for line in sys.stdin:
        sys.stdout.write(reshape_line(line.rstrip('\n')) + '\n')


if __name__ == '__main__':
    main()
