from pathlib import Path
import json,html
from combat_report65 import render,read_rows,boss_label,TUNING
P=Path(__file__).resolve().parents[1];R=P/'reports'
result=render(P,75);path=R/'boss-combat75.html';page=path.read_text('utf8')
names=json.loads((R/'boss-names64.json').read_text('utf8'))
curve=json.loads((R/'balance75-build.json').read_text('utf8'))['curve']
rows,_=read_rows(R/'boss-combat75.tsv');detail=[]
for r in rows:
 if r[2] not in ['settings','victory_settings','last_emission']:continue
 try:
  layer=int(r[7]);growth=curve[layer]['new'];values=list(map(float,r[11].split(',')))
  assert len(values)==18 and 0<=layer<=32
 except (ValueError,IndexError,AssertionError):continue
 text='；'.join(f'{n} ×{v:g}' for n,v in zip(TUNING,values))
 detail.append('<tr>'+''.join('<td>'+html.escape(str(x))+'</td>' for x in [r[0],r[1],r[2],boss_label(r[3],names),layer,f'{growth:.6f}',text,r[12],r[13],r[14],r[15],r[16]])+'</tr>')
extra='<h2>数值实验75：实际生效配置</h2><p>庇护系数按本轮固定曲线换算。独立倍率、临时增伤、F9及伤害场景保留原始快照。并非实际扣血或命中DPS；固定Boss校准和防御仍另行参与计算。</p><div class="scroll"><table><tr>'+''.join('<th>'+x+'</th>' for x in ['会话','时间','事件','Boss','层数','庇护伤害系数','18项独立倍率','大招增伤','F9','大招类型','场景','Boss测试倍率'])+'</tr>'+''.join(detail)+'</table></div>'
page=page.replace('</main>',extra+'</main>');path.write_text(page,'utf8');print(result)
