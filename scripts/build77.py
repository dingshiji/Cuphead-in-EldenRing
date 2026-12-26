from repair64_common import *
import repair64_common as common
from soulstruct.eldenring.events import EMEVD
from soulstruct.base.text.fmg import FMG,FMGHeaderV2
import re,sys
P=PROJECT
W=P/'work/feedback77'
O=W/'package'
NOTE=1516577
LOT=99077000
branches=[('campaign-build','package'),('balance75-build','balance-package'),('boss-presets-current/runtime','boss-package/runtime')]
def assets():
 for root,out in branches:
  common.R=P/root
  common.O=W/out
  reg=read_regulation(common.R/'mod/regulation.bin')
  before={e.name:e.data for e in reg.entries}
  for name,donor,key in [('EquipParamGoods',8700,NOTE),('ItemLotParam_map',99051000,LOT)]:
   e,t=read_param(reg,name)
   assert key not in t.rows
   row=deepcopy(t[donor])
   if key==LOT:
    row['lotItemId01']=NOTE
    assert row['getItemFlagId']==0 and row['lotItemNum01']==1
   else:
    assert row['MaxHoldQuantity']==1
    row['SortIndex']=1
   t.rows[key]=row
   e.data=pack_param(t)
   before[e.name]=e.data
  common.write_reg64(reg)
  back=read_regulation(common.O/'mod/regulation.bin')
  assert before=={e.name:e.data for e in back.entries}
  assert read_param(back,'EquipParamGoods')[1][NOTE]['GoodIcon']==read_param(back,'EquipParamGoods')[1][8700]['GoodIcon']
  assert read_param(back,'ItemLotParam_map')[1][LOT]['lotItemId01']==NOTE
  rel='mod/event/common.emevd.dcx'
  ev=EMEVD.from_path(common.R/rel)
  source=f"""from soulstruct.eldenring.events import *
from soulstruct.eldenring.events.instructions import *
from soulstruct.eldenring.game_types import *
@ContinueOnRest(0)
def Constructor():
    RunEvent(99007977)
@RestartOnRest(99007977)
def GiveGuide():
    DisableNetworkSync()
    MAIN.Await(CharacterHasSpecialEffect(PLAYER, 9900000))
    if PlayerHasGood({NOTE}, including_storage=True):
        End()
    AwardItemLot({LOT}, host_only=True)
    End()
"""
  gen=EMEVD.from_evs_string(source,map_name='guide77')
  assert 99007977 not in ev.events
  ev.events[99007977]=gen.events[99007977]
  ev.events[0].instructions=deepcopy(gen.events[0].instructions)+ev.events[0].instructions
  for i,ins in enumerate(ev.events[0].instructions):
   for rep in ins.event_arg_replacements:rep.instruction_line=i
  dest=common.stage(rel,bytes(ev))
  check=EMEVD.from_path(dest)
  for i,e in ev.events.items():assert check.events[i].to_numeric()==e.to_numeric(),i
  print(root,'verified',flush=True)
def shop():
 s=(P/'work/feedback76/shop-source/t000001000.py').read_text('utf8')
 a=s.index('def t000001000_x9901(')
 z=s.index('def t000001000_x9910(',a)
 s=s[:a]+s[z:]
 coin='ComparePlayerInventoryNumber(ItemType.Goods, 1516492, CompareType.GreaterOrEqual, 1, False)'
 for j in range(6):
  plane=j==5
  item=1516392 if plane else 98000000+j*10000
  lot=99051110+j*10
  msg=99051021+j
  fun=f't000001000_x{9980+j}()'
  old=f't000001000_x9901(item1={3 if plane else 0}, item2={item}, lot1={lot}, action1={msg})'
  assert s.count(old)==1
  s=s.replace(old,fun)
  kind='Goods' if plane else 'Weapon'
  has=f'ComparePlayerInventoryNumber(ItemType.{kind}, {item}, CompareType.GreaterOrEqual, 1, True)'
  if not plane:has+=f' or GetEventFlag({990780+j})'
  mark='' if plane else f'\n                SetEventFlag({990780+j}, FlagState.On)'
  s+=f"""
def {fun}:
    if not {coin}:
        assert t000001000_x4(action2=99051001)
    else:
        call = t000001000_x0(action1={msg})
        if call.Get() == 0:
            if {has}:
                call = t000001000_x0(action1={99077001 if plane else 99051002})
                if call.Get() == 0:
                    if {coin}:
                        AwardItemLot({lot}){mark.replace('                ','                        ')}
                        PlayerEquipmentQuantityChange(ItemType.Goods, 1516492, -1)
                        RequestSave(0)
                    else:
                        pass
                elif call.Done():
                    pass
            elif {coin}:
                AwardItemLot({lot}){mark}
                PlayerEquipmentQuantityChange(ItemType.Goods, 1516492, -1)
                RequestSave(0)
            else:
                pass
        elif call.Done():
            pass
    return 0
"""
 a=s.index('def t000001000_x9985():')
 s=s[:a]+f"""
def t000001000_x9985():
    if {has}:
        assert t000001000_x4(action2=99077001)
    elif not {coin}:
        assert t000001000_x4(action2=99051001)
    else:
        call = t000001000_x0(action1=99051026)
        if call.Get() == 0:
            if not {has} and {coin}:
                AwardItemLot(99051160)
                PlayerEquipmentQuantityChange(ItemType.Goods, 1516492, -1)
                RequestSave(0)
            else:
                pass
        elif call.Done():
            pass
    return 0
"""
 for i in [0,1]:
  if not i:
   s=s.replace('SetEventFlag(990890, FlagState.On)','SetEventFlag(990890, FlagState.On)\n                SetEventFlag(990894, FlagState.Off)')
  s=s.replace('        assert t000001000_x4(action2=99051002)',f"""        call = t000001000_x0(action1=99077002)
        if call.Get() == 0:
            SetEventFlag(990891, FlagState.{'Off' if i else 'On'})
            SetEventFlag(990894, FlagState.{'On' if i else 'Off'})
            RequestSave(0)
        elif call.Done():
            pass""",1)
 dest=W/'shop-source/t000001000.py'
 dest.parent.mkdir(parents=True,exist_ok=True)
 dest.write_text(s,'utf8')
 compiler=(P/'scripts/compile_shop45.py').read_text('utf8').replace('feedback45','feedback77').replace("O=W/'package'","O=W/'package/mod'")
 exec(compile(compiler,'compile77','exec'),dict(__file__=__file__))
if __name__=='__main__':globals()[sys.argv[1]]()

