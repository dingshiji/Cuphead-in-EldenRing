"""Independent, saved, post-defense damage controls. No progression flags are reused."""
CATEGORIES=[
 ('豆子枪 · 普攻',[990000]),('豆子枪 · EX',[990960]),
 ('回旋镖 · 普攻',[990500,990502,990503,990504]),('回旋镖 · EX',[992100]),
 ('散射枪 · 普攻',[990100,991100]),('散射枪 · EX',[992000,992001]),
 ('蓄力枪 · 普攻（含满蓄力）',[990400,990900]),('蓄力枪 · EX',[993400]),
 ('弹弹球 · 普攻',[990300]),('弹弹球 · EX',[993300]),
 ('追踪枪 · 普攻',[990200]),('追踪枪 · EX',[993200]),
 ('地面五牌大招 · 彗星亚兹勒',[990950]),
 ('飞机 · 石头机枪',[9910000]),('飞机 · 缩小机枪',[9910001]),
 ('飞机 · 普通炸弹',[9910010,9910012]),('飞机 · 一牌小炸弹 EX',[9910002,9910011]),
 ('飞机 · 五牌自爆',[9910020]),
]
FLAG=990600;BITS=5;MAX=20;DEFAULT=4;MARKER=9930000;EVENT=99007400;RATE=9940000
BASE_TO_CATEGORY={a:i for i,(_,ids) in enumerate(CATEGORIES) for a in ids}
def flag(i):return FLAG+i*BITS
def marker(i,step):return MARKER+i*32+step
def messages():
 d={99062000:'武器与技能伤害倍率',99062001:'提高倍率（+0.25 倍）',99062002:'降低倍率（−0.25 倍）',
    99062003:'恢复默认（1.00 倍）',99062004:'关于独立伤害倍率',
    99062005:'仅调整当前所选攻击的伤害，范围 0.25—5.00 倍。\n普攻与 EX 分开保存；骑马普攻沿用该武器普攻倍率。\n最终伤害 = 原有伤害 × 墨池岛庇护加成 × 本项倍率。\n恢复默认只重置本项，不改变庇护等级或其他武器。\n不改变射速、牌耗、能量获取或削韧。',
    99062006:'已达到最高倍率：5.00 倍。',99062007:'已达到最低倍率：0.25 倍。'}
 for i,(name,_) in enumerate(CATEGORIES):d[99062100+i]=name
 for i,(name,_) in enumerate(CATEGORIES):
  for n in range(1,MAX+1):d[99063000+i*32+n]=f'{name}：×{n/4:.2f}'
 return d
def grace_source(old):
 anchor='        AddTalkListDataIf(DoesPlayerHaveSpEffect(9900000), 91, 99058000, -1)'
 assert old.count(anchor)==1
 old=old.replace(anchor,anchor+'\n        AddTalkListDataIf(DoesPlayerHaveSpEffect(9900000), 92, 99062000, -1)')
 anchor='        elif GetTalkListEntryResult() == 91:\n            SetCanOpenMap(False)\n            ClearPreviousMenuSelection()\n            assert t000001000_x9920()'
 assert old.count(anchor)==1
 old=old.replace(anchor,anchor+'\n        elif GetTalkListEntryResult() == 92:\n            SetCanOpenMap(False)\n            ClearPreviousMenuSelection()\n            assert t000001000_x9940()')
 lines=['','def t000001000_x9940():','    CloseShopMessage()','    while True:',
        '        ClearPreviousMenuSelection()','        ClearTalkListData()']
 for i,_ in enumerate(CATEGORIES):lines.append(f'        AddTalkListData({i+1}, {99062100+i}, -1)')
 lines+=['        AddTalkListData(98, 99062004, -1)','        AddTalkListData(99, 99051009, -1)',
        '        ShowShopMessage(TalkOptionsType.Regular)',
        '        assert not (CheckSpecificPersonMenuIsOpen(1, 0) and not CheckSpecificPersonGenericDialogIsOpen(0))']
 for i,_ in enumerate(CATEGORIES):lines +=[f'        {"if" if i==0 else "elif"} GetTalkListEntryResult() == {i+1}:',f'            assert t000001000_x9941(flag={flag(i)}, text={99063000+i*32})']
 lines+=['        elif GetTalkListEntryResult() == 98:','            assert t000001000_x4(action1=99062005)',
         '        else:','            ClearPreviousMenuSelection()','            return 0']
 lines+='''
def t000001000_x9941(flag=_, text=_):
    CloseShopMessage()
    if GetEventFlagValue(flag, 5) == 0 or GetEventFlagValue(flag, 5) > 20:
        SetEventFlagValue(flag, 5, 4)
        RequestSave(0)
    else:
        pass
    while True:
        ClearPreviousMenuSelection()
        ClearTalkListData()
        AddTalkListData(1, text + GetEventFlagValue(flag, 5), -1)
        AddTalkListData(2, 99062001, -1)
        AddTalkListData(3, 99062002, -1)
        AddTalkListData(4, 99062003, -1)
        AddTalkListData(99, 99051009, -1)
        ShowShopMessage(TalkOptionsType.Regular)
        assert not (CheckSpecificPersonMenuIsOpen(1, 0) and not CheckSpecificPersonGenericDialogIsOpen(0))
        if GetTalkListEntryResult() == 1:
            assert t000001000_x4(action1=99062005)
        elif GetTalkListEntryResult() == 2:
            if GetEventFlagValue(flag, 5) < 20:
                SetEventFlagValue(flag, 5, GetEventFlagValue(flag, 5) + 1)
                RequestSave(0)
                assert GetCurrentStateElapsedTime() > 0.8
            else:
                assert t000001000_x4(action1=99062006)
        elif GetTalkListEntryResult() == 3:
            if GetEventFlagValue(flag, 5) > 1:
                SetEventFlagValue(flag, 5, GetEventFlagValue(flag, 5) - 1)
                RequestSave(0)
                assert GetCurrentStateElapsedTime() > 0.8
            else:
                assert t000001000_x4(action1=99062007)
        elif GetTalkListEntryResult() == 4:
            SetEventFlagValue(flag, 5, 4)
            RequestSave(0)
            assert GetCurrentStateElapsedTime() > 0.8
        else:
            ClearPreviousMenuSelection()
            return 0
'''.splitlines()
 return old+'\n'+'\n'.join(lines)+'\n'
def event_source():
 lines=['from soulstruct.eldenring.events import *','from soulstruct.eldenring.events.instructions import *',
   'from soulstruct.eldenring.game_types import *','@ContinueOnRest(0)','def Constructor():',f'    RunEvent({EVENT})',
   f'@RestartOnRest({EVENT})','def DamageTuning():','    DisableNetworkSync()',
   '    GotoIfPlayerDoesNotHaveSpecialEffect(Label.L0, special_effect=9900000)']
 for i,_ in enumerate(CATEGORIES):
  for n in range(1,MAX+1):
   if n==DEFAULT:continue
   lines += [f'    if EventValue({flag(i)}, bit_count=5) == {n}:',f'        AddSpecialEffect(PLAYER, {marker(i,n)})']
 return '\n'.join(lines+['    DefineLabel(0)','    Wait(0.2)','    Restart()'])+'\n'
