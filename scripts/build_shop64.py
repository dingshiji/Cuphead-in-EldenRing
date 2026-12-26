from repair64_common import *
from soulstruct.base.text.fmg import FMG,FMGHeaderV2
import ast,subprocess
baseline()
shop=(PROJECT/'work/feedback59/shop-source/t000001000.py').read_text('utf8')
a=shop.index('def t000001000_x9900():');b=shop.index('def t000001000_x9901(',a)
part=shop[a:b]
anchor='        AddTalkListData(99, 99051009, -1)';assert part.count(anchor)==1
part=part.replace(anchor,'''        AddTalkListDataIf(not GetEventFlag(990890), 7, 99064000, -1)
        AddTalkListData(8, 99064001, -1)
'''+anchor)
anchor='        else:\n            ClearPreviousMenuSelection()\n            return 0'
assert part.count(anchor)==1
part=part.replace(anchor,'''        elif GetTalkListEntryResult() == 7:
            assert t000001000_x9964()
        elif GetTalkListEntryResult() == 8:
            assert t000001000_x9965()
'''+anchor)
shop=shop[:a]+part+shop[b:]
shop+='''
def t000001000_x9964():
    if GetEventFlag(990890):
        assert t000001000_x4(action1=99051002)
    elif not ComparePlayerInventoryNumber(ItemType.Goods, 1516492, CompareType.GreaterOrEqual, 1, False):
        assert t000001000_x4(action1=99051001)
    else:
        call = t000001000_x0(action10=99064002)
        if call.Get() == 0:
            if not GetEventFlag(990890) and ComparePlayerInventoryNumber(ItemType.Goods, 1516492, CompareType.GreaterOrEqual, 1, False):
                PlayerEquipmentQuantityChange(ItemType.Goods, 1516492, -1)
                SetEventFlag(990890, FlagState.On)
                SetEventFlag(990891, FlagState.On)
                RequestSave(0)
                assert t000001000_x4(action1=99064003)
            else:
                pass
        elif call.Done():
            pass
    return 0

def t000001000_x9965():
    CloseShopMessage()
    while True:
        ClearPreviousMenuSelection()
        ClearTalkListData()
        AddTalkListDataIf(not GetEventFlag(990891), 90, 99064004, -1)
        AddTalkListDataIf(GetEventFlag(990891), 90, 99064005, -1)
        AddTalkListData(1, 99064006, -1)
        AddTalkListDataIf(GetEventFlag(990890), 2, 99064007, -1)
        AddTalkListData(99, 99051009, -1)
        ShowShopMessage(TalkOptionsType.Regular)
        assert not (CheckSpecificPersonMenuIsOpen(1, 0) and not CheckSpecificPersonGenericDialogIsOpen(0))
        if GetTalkListEntryResult() == 1:
            SetEventFlag(990891, FlagState.Off)
            RequestSave(0)
            assert GetCurrentStateElapsedTime() > 0.8
        elif GetTalkListEntryResult() == 2:
            if GetEventFlag(990890):
                SetEventFlag(990891, FlagState.On)
                RequestSave(0)
                assert GetCurrentStateElapsedTime() > 0.8
            else:
                pass
        elif GetTalkListEntryResult() == 90:
            assert t000001000_x4(action1=99064008)
        else:
            ClearPreviousMenuSelection()
            return 0
'''
ast.parse(shop);p=W/'shop-source/t000001000.py';p.parent.mkdir(exist_ok=True);p.write_text(shop,'utf8')
text={99064000:'购买大招：无敌时刻（1 金币）',99064001:'选择地面五牌大招',
99064002:'消耗 1 枚金币，学习「无敌时刻」？\n消耗五张扑克牌，获得 10 秒无敌与普通伤害 ×2。\n附加的百分比伤害不受此加成。\n学会后可在此处自由切换两种地面大招。',
99064003:'已学会并装备「无敌时刻」。\n地面状态按 LT，消耗五张扑克牌释放。',
99064004:'当前装备：彗星亚兹勒',99064005:'当前装备：无敌时刻',
99064006:'装备：彗星亚兹勒',99064007:'装备：无敌时刻',
99064008:'地面状态按 LT 消耗五张扑克牌。\n彗星亚兹勒：跳起并持续发射锁定激光。\n无敌时刻：10 秒无敌，普通伤害翻倍，可自由行动。\n百分比伤害不随增伤提高；飞机仍使用五牌自爆。'}
old=FMGHeaderV2.object_to_writer
def header(obj,writer,**kw):kw.pop('unknown1',None);return old(obj,writer,**kw)
FMGHeaderV2.object_to_writer=staticmethod(header)
messages=[];names={}
for path in sorted((R/'mod/msg').rglob('menu*.msgbnd.dcx')):
    b=Binder.from_path(path);changed=False
    for e in b.entries:
        f=FMG.from_bytes(e.data)
        if 99058000 in f.entries:
            assert not(set(text)&set(f.entries));f.entries.update(text);e.data=bytes(f);changed=True
        if 'NpcName' in e.name and 'schinese' in str(path):names.update({str(k):v for k,v in f.entries.items()})
    if changed:
        rel=path.relative_to(R).as_posix();stage(rel,pack_binder(b));messages.append(rel)
dump_json(W/'boss-names.json',names)
compiler=(PROJECT/'scripts/compile_shop45.py').read_text('utf8').replace('feedback45','feedback64').replace("O=W/'package'","O=W/'package/mod'").replace('SHOP45','SHOP64')
exec(compile(compiler,str(PROJECT/'scripts/compile_shop64.py'),'exec'))
# Compile/decompile round-trip must retain the grace entry and native plane purchase.
after=(W/'after-shop.py').read_text('utf8');assert all(x in after for x in ['990890','990891','1516392','1516492','9907110'])
dump_json(PROJECT/'reports/shop64.json',{'passed':True,'coin_cost':1,'card_cost':5,'duration':10,'ordinary_damage_multiplier':2,'ownership_flag':990890,'selected_flag':990891,'messages':messages,'game_tested':False})
print('SHOP64_READY',flush=True)
