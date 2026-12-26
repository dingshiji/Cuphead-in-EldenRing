from er_data import *
from soulstruct.base.text.fmg import FMG,FMGHeaderV2
from soulstruct.dcx import oodle
import ast
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;W=P/'work/feedback73';O=W/'package/mod';R=P/'campaign-build/mod'
s=(P/'work/ghost73/current-shop.py').read_text('utf8')
anchor='        AddTalkListDataIf(DoesPlayerHaveSpEffect(9900000), 92, 99062000, -1)'
assert s.count(anchor)==1;s=s.replace(anchor,anchor+'\n        AddTalkListDataIf(DoesPlayerHaveSpEffect(9900000), 93, 99073000, -1)')
anchor='        elif GetTalkListEntryResult() == 92:';a=s.index(anchor);b=s.index('        else:',a)
s=s[:b]+'''        elif GetTalkListEntryResult() == 93:
            assert t000001000_x9973()
'''+s[b:]
anchor='        AddTalkListData(8, 99064001, -1)';assert s.count(anchor)==1
s=s.replace(anchor,anchor+'\n        AddTalkListDataIf(not GetEventFlag(990893), 9, 99073010, -1)')
anchor='            assert t000001000_x9965()';assert s.count(anchor)==1
s=s.replace(anchor,anchor+'''\n        elif GetTalkListEntryResult() == 9:
            assert t000001000_x9974()''')
s=s.replace('AddTalkListDataIf(not GetEventFlag(990891), 90, 99064004, -1)','AddTalkListDataIf(not GetEventFlag(990891) and not GetEventFlag(990894), 90, 99064004, -1)')
s=s.replace('AddTalkListDataIf(GetEventFlag(990891), 90, 99064005, -1)','AddTalkListDataIf(GetEventFlag(990891) and not GetEventFlag(990894), 90, 99064005, -1)\n        AddTalkListDataIf(GetEventFlag(990894), 90, 99073011, -1)')
anchor='        AddTalkListDataIf(GetEventFlag(990890), 2, 99064007, -1)';assert s.count(anchor)==1
s=s.replace(anchor,anchor+'\n        AddTalkListDataIf(GetEventFlag(990893), 3, 99073012, -1)')
a=s.index('def t000001000_x9965():');part=s[a:]
part=part.replace('            SetEventFlag(990891, FlagState.Off)','            SetEventFlag(990894, FlagState.Off)\n            SetEventFlag(990891, FlagState.Off)')
part=part.replace('                SetEventFlag(990891, FlagState.On)','                SetEventFlag(990894, FlagState.Off)\n                SetEventFlag(990891, FlagState.On)')
anchor='        elif GetTalkListEntryResult() == 90:';assert part.count(anchor)==1
part=part.replace(anchor,'''        elif GetTalkListEntryResult() == 3:
            if GetEventFlag(990893):
                SetEventFlag(990891, FlagState.Off)
                SetEventFlag(990894, FlagState.On)
                RequestSave(0)
                assert GetCurrentStateElapsedTime() > 0.8
            else:
                pass
'''+anchor);s=s[:a]+part
s+='''
def t000001000_x9973():
    CloseShopMessage()
    while True:
        ClearPreviousMenuSelection()
        ClearTalkListData()
        AddTalkListDataIf(not GetEventFlag(990892), 90, 99073001, -1)
        AddTalkListDataIf(GetEventFlag(990892), 90, 99073002, -1)
        AddTalkListData(1, 99073003, -1)
        AddTalkListData(2, 99073004, -1)
        AddTalkListData(99, 99051009, -1)
        ShowShopMessage(TalkOptionsType.Regular)
        assert not (CheckSpecificPersonMenuIsOpen(1, 0) and not CheckSpecificPersonGenericDialogIsOpen(0))
        if GetTalkListEntryResult() == 1:
            SetEventFlag(990892, FlagState.Off)
            RequestSave(0)
            assert GetCurrentStateElapsedTime() > 0.8
        elif GetTalkListEntryResult() == 2:
            SetEventFlag(990892, FlagState.On)
            RequestSave(0)
            assert GetCurrentStateElapsedTime() > 0.8
        elif GetTalkListEntryResult() == 90:
            assert t000001000_x4(action2=99073005)
        else:
            ClearPreviousMenuSelection()
            return 0

def t000001000_x9974():
    if GetEventFlag(990893):
        assert t000001000_x4(action2=99051002)
    elif not ComparePlayerInventoryNumber(ItemType.Goods, 1516492, CompareType.GreaterOrEqual, 1, False):
        assert t000001000_x4(action2=99051001)
    else:
        call = t000001000_x0(action1=99073013)
        if call.Get() == 0:
            if not GetEventFlag(990893) and ComparePlayerInventoryNumber(ItemType.Goods, 1516492, CompareType.GreaterOrEqual, 1, False):
                PlayerEquipmentQuantityChange(ItemType.Goods, 1516492, -1)
                SetEventFlag(990893, FlagState.On)
                SetEventFlag(990894, FlagState.On)
                SetEventFlag(990891, FlagState.Off)
                RequestSave(0)
                assert t000001000_x4(action2=99073014)
            else:
                pass
        elif call.Done():
            pass
    return 0
'''
ast.parse(s);d=W/'shop-source/t000001000.py';d.parent.mkdir(parents=True,exist_ok=True);d.write_text(s,'utf8')
text={99073000:'角色外观：茶杯头／马克杯人',99073001:'当前角色：茶杯头',99073002:'当前角色：马克杯人',99073003:'切换为茶杯头',99073004:'切换为马克杯人',99073005:'角色切换免费，选择会随存档保存。\n武器、卡牌、墨池岛庇护与倍率设置保持不变。',99073010:'购买大招：巨型幽灵（1 金币）',99073011:'当前装备：巨型幽灵',99073012:'装备：巨型幽灵',99073013:'消耗 1 枚金币，学习「巨型幽灵」？\n消耗五张扑克牌，召出旋转的巨型幽灵自动追击敌人。',99073014:'已学会并装备「巨型幽灵」。\n地面状态按 LT，消耗五张扑克牌释放。',99064008:'地面状态按 LT 消耗五张扑克牌。\n彗星亚兹勒：跳起并持续发射锁定激光。\n无敌时刻：10 秒无敌，普通伤害翻倍。\n巨型幽灵：召出幽灵，自动追击并环绕敌人攻击。\n飞机仍使用五牌自爆。'}
old=FMGHeaderV2.object_to_writer
def header(obj,writer,**kw):kw.pop('unknown1',None);return old(obj,writer,**kw)
FMGHeaderV2.object_to_writer=staticmethod(header)
for p in sorted((R/'msg').rglob('menu*.msgbnd.dcx')):
 b=Binder.from_path(p);changed=False
 for e in b.entries:
  f=FMG.from_bytes(e.data)
  if 99064008 in f.entries:f.entries.update(text);e.data=bytes(f);changed=True
 if changed:
  dest=O/p.relative_to(R);dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(pack_binder(b))
compiler=(P/'scripts/compile_shop45.py').read_text('utf8').replace('feedback45','feedback73').replace("O=W/'package'","O=W/'package/mod'")
exec(compile(compiler,'compile73','exec'))
after=(W/'after-shop.py').read_text('utf8')
assert all(str(i) in after for i in [990892,990893,990894,99073000,99073012,9907110,99062000])
print('SHOP73_STAGED: persistent character selection and third-super purchase/equip; not installed')
