"""Campaign milestone data; native defeat flags are the sole persisted source."""
from itertools import combinations

STAGES = [
    ('新游戏', 600, 4, 0), ('噩兆妖鬼', 800, 5, 1),
    ('第一枚大卢恩', 994, 6, 2), ('第二枚大卢恩', 1216, 8, 4),
    ('金色葛孚雷', 1450, 9, 5), ('蒙葛特', 1581, 10, 7),
    ('火焰巨人', 1704, 12, 9), ('神皮双人组', 1814, 12, 10),
    ('黑剑', 1900, 14, 11), ('百智爵士', 1950, 14, 12),
    ('葛孚雷／荷莱露', 2000, 14, 12),
]
MAIN = {1:10000850, 4:11000850, 5:11000800, 6:1252520800,
        7:13000850, 8:13000800, 9:11050850, 10:11050800}
GREAT_RUNES = [10000800, 14000800, 1252380800, 16000800,
               12050800, 15000800, 11000800]
EFFECT_BASE = 9905200
EVENT_ID = 99005200
MODE = 9900000

def expected_stage(flags):
    stages = [0] + [stage for stage,flag in MAIN.items() if flag in flags]
    count = sum(flag in flags for flag in GREAT_RUNES)
    if count: stages.append(2 if count == 1 else 3)
    return max(stages)

def health_evs():
    lines = ['from soulstruct.eldenring.events import *',
             'from soulstruct.eldenring.events.instructions import *',
             'from soulstruct.eldenring.game_types import *',
             '@ContinueOnRest(0)', 'def Constructor():', f'    RunEvent({EVENT_ID})',
             f'@RestartOnRest({EVENT_ID})', 'def Growth():',
             '    DisableNetworkSync()',
             f'    GotoIfPlayerDoesNotHaveSpecialEffect(Label.L19, special_effect={MODE})']
    for stage,flag in sorted(MAIN.items(), reverse=True):
        if stage > 3: lines.append(f'    GotoIfFlagEnabled(Label.L{stage}, flag={flag})')
    # Direct short skips avoid exhausting condition-group registers when testing
    # every pair of non-contiguous Great Rune defeat flags.
    for a,b in combinations(GREAT_RUNES, 2):
        lines += [f'    SkipLinesIfFlagDisabled(2, flag={a})',
                  f'    SkipLinesIfFlagDisabled(1, flag={b})', '    Goto(Label.L3)']
    for flag in GREAT_RUNES: lines.append(f'    GotoIfFlagEnabled(Label.L2, flag={flag})')
    lines += [f'    GotoIfFlagEnabled(Label.L1, flag={MAIN[1]})', '    Goto(Label.L0)']
    for stage in range(len(STAGES)):
        sid = EFFECT_BASE + stage
        lines += [f'    DefineLabel({stage})',
                  f'    if CharacterDoesNotHaveSpecialEffect(PLAYER, {sid}):',
                  f'        AddSpecialEffect(PLAYER, {sid})']
        # Apply the replacement first, with no intervening wait. Remove only our
        # own obsolete effects; never clear native talisman/buff/debuff effects.
        lines += [f'    RemoveSpecialEffect(PLAYER, {EFFECT_BASE+i})'
                  for i in range(len(STAGES)) if i != stage]
        lines += ['    Goto(Label.L20)']
    lines += ['    DefineLabel(19)']
    lines += [f'    RemoveSpecialEffect(PLAYER, {EFFECT_BASE+i})' for i in range(len(STAGES))]
    lines += ['    DefineLabel(20)', '    Wait(0.5)', '    Restart()']
    return '\n'.join(lines) + '\n'

def grace_functions():
    lines = ['', 'def t000001000_x9910():']
    # Selecting from native flags also works when resting immediately after a
    # victory, before the global HP event has had its next half-second tick.
    for stage,flag in sorted(MAIN.items(), reverse=True):
        if stage > 3:
            lines += [f'    if GetEventFlag({flag}):', f'        return {stage}', '    else:', '        pass']
    for a,b in combinations(GREAT_RUNES,2):
        lines += [f'    if GetEventFlag({a}) and GetEventFlag({b}):', '        return 3', '    else:', '        pass']
    for flag in GREAT_RUNES:
        lines += [f'    if GetEventFlag({flag}):', '        return 2', '    else:', '        pass']
    lines += [f'    if GetEventFlag({MAIN[1]}):', '        return 1', '    else:', '        pass', '    return 0',
              '', 'def t000001000_x9911(count=_, plus=_):',
              '    if GetEstusAllocation(EstusType.HP) + GetEstusAllocation(EstusType.FP) < count:',
              '        EstusAllocationUpdate(count - GetEstusAllocation(EstusType.FP), 0)',
              '    else:', '        pass',
              '    if GetTotalBonfireLevel() < plus + 1:',
              '        BonfireActivation(plus + 1)',
              '        assert t000001000_x19(goods8=1000)',
              '    else:', '        pass',
              '    assert t000001000_x16(goods10=1000)',
              '    RequestSave(0)', '    return 0',
              '', 'def t000001000_x9912():',
              f'    if DoesPlayerHaveSpEffect({MODE}):',
              '        call = t000001000_x9910()']
    for i in reversed(range(len(STAGES))):
        keyword = 'if' if i==len(STAGES)-1 else 'elif'
        _,hp,count,plus=STAGES[i]
        lines += [f'        {keyword} call.Get() == {i}:',
                  f'            assert t000001000_x9911(count={count}, plus={plus})']
    lines += ['        elif call.Done():', '            pass', '    else:', '        pass', '    return 0']
    return '\n'.join(lines)+'\n'
