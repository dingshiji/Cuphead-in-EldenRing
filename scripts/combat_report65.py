"""Readable battle intervals from the existing v64 log. No game/save writes."""
from pathlib import Path
from collections import Counter
import csv,json,html,sys,math
HEADERS=['会话','运行秒数','记录类型','Boss 名称编号','说明','武器','形态','实际庇护','主线推荐庇护','Boss奖励层数','手动调整','18项独立倍率','无敌大招增伤','F9无敌','装备大招','伤害场景编号','Boss测试额外增伤']
NAMES={'Peashooter':'豆子枪','Roundabout':'回旋镖','Spread':'散射枪','Charge':'蓄力枪','Lobber':'弹弹球','Chaser':'追踪枪'}
TUNING=['豆子枪普攻','豆子枪 EX','回旋镖普攻','回旋镖 EX','散射枪普攻','散射枪 EX','蓄力枪普攻','蓄力枪 EX','弹弹球普攻','弹弹球 EX','追踪枪普攻','追踪枪 EX','彗星亚兹勒','飞机机枪','小飞机机枪','飞机炸弹','飞机 EX','飞机自爆']
ATTACKS={9901000:'豆子枪普攻',9901100:'豆子枪 EX',9901005:'回旋镖普攻',9901105:'回旋镖 EX',9901001:'散射枪普攻（齐射）',9901101:'散射枪 EX（十四向齐射）',9901004:'蓄力枪未满蓄',9901200:'蓄力枪满蓄',9901104:'蓄力枪 EX',9901003:'弹弹球普攻',9901103:'弹弹球 EX',9901002:'追踪枪普攻',9901102:'追踪枪 EX（四星）',9901300:'激光伤害段',9900600:'飞机机枪',9900601:'小飞机机枪',9900602:'飞机机枪 EX',9900610:'飞机炸弹',9900611:'飞机炸弹 EX 首波',9900612:'飞机炸弹 EX 后续波',9900620:'飞机自爆首段',9900622:'飞机自爆后续段',9970000:'无敌时刻'}
FORMS={'ground':'地面','mounted':'骑马','plane':'飞机','mini':'小飞机'}
EVENTS={'settings':'设置生效','fight_start':'Boss 血条出现','fight_end':'血条区间结束','attacks':'攻击释放次数','adjust_request':'快捷键调整请求'}
EVENTS.update(victory_settings='胜利前配置',last_emission='最后一次攻击释放时配置')
ENDINGS={'native_victory':'原生胜利回执','player_dead':'角色死亡','mode_exit':'离开茶杯头状态','bar_closed_or_phase_changed':'血条关闭或换阶段（不判定胜利）','unclosed':'尚未闭合，可能仍在战斗或进程已退出','session_changed':'下一会话开始，前次未完整记录'}
esc=lambda v:html.escape(str(v),quote=True)

def read_rows(path):
    if not path.exists():return [],0
    rows=[];bad=0
    for row in csv.reader(path.read_text('utf8',errors='replace').splitlines(),delimiter='\t'):
        try:
            if len(row)!=17:raise ValueError('columns')
            t=float(row[1])
            if not math.isfinite(t) or t<0:raise ValueError('time')
        except ValueError:bad+=1;continue
        rows.append(row)
    return rows,bad

def ids(raw):
    return tuple(x for x in raw.split(',') if ':' in x and all(s.isdigit() for s in x.split(':',1)))

def boss_label(raw,names):
    return '、'.join(names.get(x.split(':',1)[1],'Boss '+x.split(':',1)[1])+' ['+x+']' for x in ids(raw))

def attack(raw):
    try:
        key,count=map(int,raw.split('=',1))
        if count<0 or key==9900621:return None # Plane contact sensor, not damage.
        return ATTACKS.get(key,'未识别攻击 '+str(key)),count
    except ValueError:return None

def settings(row):
    values=row[11].split(',')
    out=['庇护 '+row[7]+'（推荐 '+row[8]+'，奖励 '+row[9]+'，手调 '+row[10]+'）']
    if len(values)==18:
        changes=[n+' ×'+v for n,v in zip(TUNING,values) if v not in ('1','1.0','1.000000')]
        out.append('独立倍率：'+('；'.join(changes) if changes else '全部 ×1'))
    else:out.append('倍率记录不完整：'+row[11])
    return ' / '.join(out+['大招增伤 ×'+row[12],'F9 '+('开' if row[13]=='1' else '关'),'Boss 测试增伤 ×'+row[16]])

def summarize(rows):
    fights=[];active={};session=None;last=-1
    for row in rows:
        t=float(row[1])
        if row[0]!=session or t<last:
            for f in active.values():f['reason']='session_changed'
            active={}
        session=row[0];last=t
        for bid in ids(row[3]):
            if row[2]=='fight_start':
                if bid in active:active[bid]['reason']='session_changed'
                f={'session':session,'boss':bid,'start':t,'last':t,'end':None,'reason':'unclosed','attacks':Counter(),'settings':[],'forms':set(),'requests':[]}
                fights.append(f);active[bid]=f
            f=active.get(bid)
            if f is None:continue
            f['last']=t;f['forms'].add(FORMS.get(row[6],row[6]));setting=settings(row)
            if row[2] not in ('last_emission','victory_settings') and (not f['settings'] or f['settings'][-1][1]!=setting):f['settings'].append((t-f['start'],setting))
            if row[2] in ('last_emission','victory_settings'):f[row[2]]=(row[4],setting)
            if row[2]=='attacks':
                parsed=attack(row[4])
                if parsed:f['attacks'][parsed[0]]+=parsed[1]
            elif row[2]=='adjust_request':f['requests'].append((t-f['start'],row[4]))
            elif row[2]=='fight_end':f['end']=t;f['reason']=row[4];del active[bid]
    return fights

def render(project,version=64):
    reports=project/'reports';reports.mkdir(exist_ok=True)
    rows,bad=read_rows(reports/f'boss-combat{version}.tsv')
    names_path=reports/'boss-names64.json';names=json.loads(names_path.read_text('utf8')) if names_path.exists() else {}
    with (reports/f'boss-combat{version}.csv').open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f);w.writerow(HEADERS)
        for raw in rows:
            row=raw.copy();row[3]=boss_label(row[3],names);w.writerow(row)
    fights=summarize(rows);cards=[];table=[]
    for i,f in enumerate(fights,1):
        duration=f'{f["end"]-f["start"]:.1f} 秒血条区间' if f['end'] is not None else f'未结束；最后记录在 +{f["last"]-f["start"]:.1f} 秒'
        shots='；'.join(esc(k)+' ×'+str(v) for k,v in sorted(f['attacks'].items())) or '没有记录到攻击释放'
        changes=''.join('<li><b>+'+f'{t:.1f}'+' 秒</b> '+esc(s)+'</li>' for t,s in f['settings'])
        requests=''.join('<li>+'+f'{t:.1f}'+' 秒：'+esc(s)+'</li>' for t,s in f['requests'])
        victory=''
        for key,label in [('victory_settings','胜利前配置（不包含本次胜利新获得的庇护）'),('last_emission','最后一次攻击释放时配置（不代表命中或致命一击）')]:
            if key in f:victory+='<p><strong>'+label+'：</strong>'+esc(f[key][1])+'</p>'
        cards.append('<article><h2>'+str(i)+'. '+esc(boss_label(f['boss'],names))+'</h2><p>'+esc(duration)+' · '+esc(ENDINGS.get(f['reason'],f['reason']))+'</p><p>形态：'+esc('、'.join(sorted(f['forms'])))+'</p><p><strong>释放记录：</strong>'+shots+'</p>'+victory+'<details open><summary>本场设置及变化</summary><ol>'+changes+'</ol></details>'+('<details><summary>快捷键请求（不是生效确认）</summary><ul>'+requests+'</ul></details>' if requests else '')+'</article>')
    for raw in rows:
        row=raw.copy();row[2]=EVENTS.get(row[2],row[2]);row[3]=boss_label(row[3],names);row[5]=NAMES.get(row[5],row[5]);row[6]=FORMS.get(row[6],row[6])
        if raw[2]=='attacks':
            parsed=attack(raw[4]);row[4]=parsed[0]+' ×'+str(parsed[1]) if parsed else ('接触传感器（不计攻击）' if raw[4].startswith('9900621=') else raw[4])
        table.append('<tr>'+''.join('<td>'+esc(v)+'</td>' for v in row)+'</tr>')
    page='''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>茶杯头战斗记录</title><style>body{font:15px system-ui,sans-serif;margin:24px;background:#faf8ef;color:#272721}main{max-width:1250px;margin:auto}h1{font-size:28px}h2{font-size:20px;margin:0}p,li{line-height:1.7}article{background:white;border:1px solid #d9d9c9;border-radius:10px;padding:20px;margin:18px 0}summary{cursor:pointer;font-weight:600}li{margin:8px 0}table{border-collapse:collapse;background:white;font-size:13px}th,td{padding:8px;border:1px solid #ddd;vertical-align:top;white-space:nowrap}th{position:sticky;top:0;background:#e6ead9}tr:nth-child(even){background:#f4f5ee}.scroll{overflow:auto;max-height:70vh}.notice{background:#edeedd;padding:14px;border-radius:8px}.muted{color:#666}a{color:#245b58}</style><main><h1>茶杯头战斗记录</h1><p>F1 / F2：庇护 −1 / +1。F3 / F4：当前地面武器普攻倍率 −0.25 / +0.25。百分比伤害不参与任何倍率。</p><p class="notice">统计的是释放，不是命中或扣血。激光按伤害段、散射按齐射计数；飞机接触传感器不算攻击。多个 Boss 同屏时，记录仅表示这些血条存在期间释放了什么，不能证明打中了哪一个。</p><p>每项摘要对应一次血条出现至关闭的区间，不自动合并多阶段，不把血条关闭判成获胜，也不把区间时长当作完整击杀时间。只有“原生胜利回执”标记胜利；缺少结束记录表示尚未闭合。</p>'''
    page=page.replace('−0.25 / +0.25','降低 / 提高一个 1.5 幂次档位（1 → 1.5 → 2.25 → 3.375…）')
    page+='<p class="muted">'+str(len(rows))+' 条有效记录，'+str(len(fights))+' 个血条区间，'+str(bad)+' 条不完整记录未纳入。数据仅保存在本机；重新运行查看脚本可刷新。<a href="boss-combat64.csv">完整 CSV</a></p>'
    page+=''.join(cards) or '<article><h2>尚无新版 Boss 战记录</h2><p>正常游玩后重新运行 View-Cuphead-Combat-Log.cmd。这里不会用模拟数据代替你的试玩结果。</p></article>'
    page+='<details><summary>全部记录与倍率顺序</summary><p>'+esc('、'.join(TUNING))+'</p><div class="scroll"><table><thead><tr>'+''.join('<th>'+esc(h)+'</th>' for h in HEADERS)+'</tr></thead><tbody>'+''.join(table)+'</tbody></table></div></details></main></html>'
    if version!=64:page=page.replace('boss-combat64.csv',f'boss-combat{version}.csv')
    out=reports/f'boss-combat{version}.html';out.write_text(page,'utf8')
    return {'path':str(out),'rows':len(rows),'segments':len(fights),'incomplete_rows':bad}

if __name__=='__main__':
    print('COMBAT_REPORT',json.dumps(render(Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parents[1]),ensure_ascii=False))
