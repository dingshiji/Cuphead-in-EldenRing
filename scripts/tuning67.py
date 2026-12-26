"""Saved 5-bit encoding: old 1..20 values remain exact; 21..31 are 1.5 powers."""
EXP_CODES=range(21,32)
def factor(code):
    return 1.5**(code-25) if 21<=code<=31 else (code or 4)/4
def step(code,direction):
    current=factor(code)
    candidates=[v for v in EXP_CODES if (factor(v)>current+1e-9 if direction>0 else factor(v)<current-1e-9)]
    if not candidates:return 31 if direction>0 else 21
    return min(candidates,key=factor) if direction>0 else max(candidates,key=factor)
def display(code):return f'{factor(code):.6f}'.rstrip('0').rstrip('.')
