from build77 import *
old=FMGHeaderV2.object_to_writer
def header(obj,writer,**kw):
 kw.pop('unknown1',None)
 return old(obj,writer,**kw)
FMGHeaderV2.object_to_writer=staticmethod(header)
names=['Roundabout','Spread','Charge','Lobber','Chaser','Peashooter']
caps=['Returns like a boomerang. EX fires a large returning shot.','Fires a close-range fan. EX fires in all directions.','Hold to charge. Release after the flash and chime.\nEX blasts nearby targets.','Arcing shots explode on contact. EX fires a larger shot.','Shots home in after a short delay. EX summons four stars.','Long-range straight shots. EX fires a large comet.']
cats=[n+' / '+m for n in names[-1:]+names[:-1] for m in ['Normal','EX']]+['Comet Azur','Plane / Cannon','Mini / Cannon','Plane / Bomb','Plane / EX','Plane / Super']
en={}
def block(i,*v):en.update(enumerate(v,i))
block(99051000,'Cuphead Shop','Not enough coins. Defeat bosses to earn coins.','You seem to own this already.\nSpend 1 coin on another copy?')
block(99051009,'Return to grace menu')
for i,n in enumerate(names[:5]+['Cuphead Plane']):
 en[99051011+i]=n+'  [1 coin]'
 en[99051021+i]=f'Buy {n} for 1 coin?'
block(99058000,'Inkwell Blessing','About recommended levels','Raise blessing','Lower blessing','Your level includes boss rewards and manual changes.\nThe recommendation assumes two Great Runes at Leyndell.\nResetting changes your level but keeps boss progress.\nFuture victories still grant growth.','Maximum level reached.','Minimum level reached.','Restore recommended level...')
for i in range(33):
 en[99058200+i]=f'Recommended level {i}'
 for j in range(33):en[99059000+i*33+j]=f'Recommended level {i}   Current level {j}\nRestore level {i}?'
block(99062000,'Weapon and skill damage','Raise one step (×1.5)','Lower one step (÷1.5)','Reset to ×1','About damage settings','Each step changes damage by a factor of 1.5.\nNormal and EX settings are saved separately.\nThese stack with your blessing. Hotkeys use the same values.\nPercentage damage is unaffected.','Maximum multiplier reached.','Minimum multiplier reached.')
block(99062100,*cats)
block(99064000,'Invincibility  [1 coin]','Choose a ground Super','Learn Invincibility for 1 coin?\nSpend 5 cards for 10 seconds of invincibility and\ndouble normal damage. Percentage damage is unchanged.','Learned and equipped Invincibility.\nPress LT on the ground with 5 cards.','Equipped / Comet Azur','Equipped / Invincibility','Equip Comet Azur','Equip Invincibility','LT uses 5 cards.\nComet Azur fires a sustained beam.\nInvincibility doubles normal damage for 10 seconds.\nGiant Ghost pursues and circles enemies.\nThe plane keeps its own Super.')
block(99073000,'Cuphead / Mugman','Playing as Cuphead','Playing as Mugman','Switch to Cuphead','Switch to Mugman','Switch for free. Your choice is saved.\nWeapons, cards, blessing and damage settings carry over.')
block(99073010,'Giant Ghost  [1 coin]','Equipped / Giant Ghost','Equip Giant Ghost','Learn Giant Ghost for 1 coin?\nSpend 5 cards to summon a ghost that hunts enemies.','Learned and equipped Giant Ghost.\nPress LT on the ground with 5 cards.')
block(99077001,'You already have a plane. Only one can be held.\nNo coins spent.','You seem to know this Super already.\nEquip it again for free?')
zh={99051002:'检测到你似乎已拥有这件武器。\n确认再花费 1 枚金币购买一件吗？',99077001:'已拥有飞机，只能持有一架。未扣金币。',99077002:'检测到你似乎已学会这个大招。\n确认免费重新装备吗？'}
guide=['茶杯头游玩指南','在背包的「情报」中按 <?keyicon@31?> 阅读','原版武器搭配茶杯头尚未实测。\n为顺利游玩，建议只使用茶杯头武器。\n\n装备豆子枪，按 RB 射击，命中攒牌。\nRT 用一张牌释放 EX，LT 用五张牌放大招。\n击败首领赚金币，在赐福购买其余五种武器、\n飞机和大招。也可切换马克杯人、调整庇护和伤害。\n使用飞机道具起降，A 下降，Y 上升，按住 B 缩小。\nLB 切换机枪和炸弹。骑马时仅可普攻。']
english=['Cuphead Field Guide','Read in Info with <?keyicon@31?>','Base-game weapons are untested with Cuphead.\nUse only Cuphead weapons for a smoother run.\n\nEquip Peashooter. Fire with RB to build cards on hits.\nRT spends 1 card on EX. LT spends 5 on a Super.\nBeat bosses for coins. At grace, buy five more weapons,\na plane and Supers, switch to Mugman or tune damage.\nUse the plane item to enter or exit flight. A descends,\nY climbs, B shrinks. LB swaps guns and bombs.\nOnly normal shots work on horseback.']
for p in sorted((R/'mod/msg').rglob('*.dcx')):
 b=Binder.from_path(p)
 eng=p.parent.name=='engus'
 changes={}
 for e in b.entries:
  f=FMG.from_bytes(e.data)
  d=f.entries
  edits={}
  tag=e.name.split('_')[0].split('.')[0]
  if e.name=='GR_MenuText.fmg':
   for k in [288104,297134]:
    if k in d:
     print(k,d[k])
     assert d[k] in ['Astrologer','观星者','觀星者','占星术士','占星術士'],d[k]
     edits[k]='Cuphead' if eng else ('茶杯頭' if p.parent.name=='zhotw' else '茶杯头')
  if 99051000 in d and 'EventTextForTalk' in e.name:
   edits.update(en if eng else zh)
   for k,v in d.items():
    if not v:continue
    if eng and 99063000<=k<99063577:edits[k]=cats[(k-99063000)//32]+'  ×'+v.split('×')[-1]
    if eng and 99058100<=k<=99058132:edits[k]=f'Active level {k-99058100}  ×'+v.split('×')[-1].rstrip('）)')
    if eng and 99051000<=k<=99073014:assert k in edits and not re.search('[一-龥]',edits[k]),(k,v)
  if tag in ('GoodsName','GoodsInfo','GoodsCaption'):
   i=['GoodsName','GoodsInfo','GoodsCaption'].index(tag)
   if 8700 in d:edits[NOTE]=(english if eng else guide)[i]
   for k in (1516492,9905100):
    if k in d:edits[k]=(['Coin','Spend at the Cuphead Shop at grace','Defeat bosses to earn coins. Each weapon, plane or Super costs one coin at the Cuphead Shop.'] if eng else ['金币','在赐福的茶杯头商店使用','击败首领获得金币。在赐福的茶杯头商店，每枚金币可购买一件武器、一架飞机或一个大招。'])[i]
   for k in (1516392,9905000):
    if k in d and eng:edits[k]=['Cuphead Plane','Toggle flight',d[k]][i]
  if eng and tag in ('WeaponName','WeaponInfo','WeaponCaption'):
   for j,n in enumerate(names):
    k=98000000+j*10000
    if k in d:edits[k]={'WeaponName':n,'WeaponInfo':'Cuphead finger shot','WeaponCaption':caps[j]}[tag]
  if edits:
   d.update(edits)
   e.data=bytes(f)
   changes[e.name]=edits
 if changes:
  dest=O/p.relative_to(R)
  dest.parent.mkdir(exist_ok=True,parents=True)
  dest.write_bytes(pack_binder(b))
  for e in Binder.from_path(dest).entries:
   if e.name in changes:
    d=FMG.from_bytes(e.data).entries
    for k,v in changes[e.name].items():assert d[k]==v
  print(dest.name,p.parent.name,sum(map(len,changes.values())))

