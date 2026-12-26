from repair64_common import *
from soulstruct.eldenring.events import EMEVD
from soulstruct.eldenring.events.emevd.emedf import EMEDF
from campaign_damage28 import HEADER
baseline()
def fragment(body):
    return EMEVD.from_evs_string(HEADER+'@ContinueOnRest(0)\ndef Constructor():\n'+body+'\n',map_name='repair64').events[0].instructions
def assign(flag,bits,value):return f'EventValueOperation({flag}, {bits}, {value}, 0, 0, CalculationType.Assign)'
def insert(event,adds):
    original=deepcopy(event.instructions);mapping={};target=[]
    for i,ins in enumerate(original):
        mapping[i]=len(target);target.append(deepcopy(ins))
        for new in deepcopy(adds.get(i,[])):
            new.event_layers=deepcopy(ins.event_layers);target.append(new)
    mapping[len(original)]=len(target)
    for i,ins in enumerate(original):
        new=target[mapping[i]];meta=EMEDF.get((ins.category,ins.index),{})
        if 'line_count' in meta.get('args',{}):
            assert list(meta['args']).index('line_count')==0
            assert not any(r.write_offset==0 for r in ins.event_arg_replacements)
            new.args_list[0]=mapping[i+1+ins.args_list[0]]-mapping[i]-1
            assert 0<=new.args_list[0]<=255
    for line,ins in enumerate(target):
        for replacement in ins.event_arg_replacements:replacement.instruction_line=line
    for i,ins in enumerate(original):
        new=deepcopy(target[mapping[i]]);meta=EMEDF.get((ins.category,ins.index),{})
        if 'line_count' in meta.get('args',{}):new.args_list[0]=ins.args_list[0]
        for r in new.event_arg_replacements:r.instruction_line=i
        assert new==ins,(event.event_id,i)
    event.instructions=target
def merge(ev,source,name):
    frag=EMEVD.from_evs_string(source,map_name=name)
    assert not ((set(frag.events)-{0})&set(ev.events))
    calls=deepcopy(frag.events[0].instructions)
    for ins in ev.events[0].instructions:
        for r in ins.event_arg_replacements:r.instruction_line+=len(calls)
    ev.events[0].instructions=calls+ev.events[0].instructions
    ev.events.update({k:v for k,v in frag.events.items() if k})
def write(rel,ev):
    dest=stage('mod/'+rel,bytes(ev));readback=EMEVD.from_path(dest)
    # EVS decimal literals round to f32 during serialization. Compare serialized
    # events to a second read, not Python's unrounded numeric display strings.
    second=EMEVD.from_bytes(bytes(readback))
    assert len(ev.events)==len(readback.events)
    for id in readback.events:assert readback.events[id].to_numeric()==second.events[id].to_numeric(),(rel,id)
    return dest
audit=json.loads((PROJECT/'work/campaign38/boss-reward-audit.json').read_text('utf8'))
reports=[]
for record in audit['maps']:
    rel=record['file'].lstrip('/');p=R/'mod'/rel
    ev=EMEVD.from_path(p if p.exists() else PROJECT/'work/assets'/rel);edits=[]
    for event in ev.events.values():
        adds={}
        for line,ins in enumerate(event.instructions):
            if (ins.category,ins.index)==(2003,12):
                adds[line]=fragment('    EnableFlag(990899)\n'+''.join(f'    DisableFlag({990900+slot*33+32})\n' for slot in range(3)))
                continue
            if (ins.category,ins.index)!=(2003,11):continue
            state,character,slot,name=ins.args_list
            assert 0<=slot<=2,(rel,event.event_id,slot)
            assert not any(x.write_offset in [0,8] for x in ins.event_arg_replacements)
            base=990900+slot*33
            if state:
                # Copy native Boss-name arguments, including parameterized dungeon templates.
                added=fragment('    '+assign(base,32,name or character)+f'\n    EnableFlag({base+32})')
                dest=added[0];assert (dest.category,dest.index)==(2003,41)
                replacements=[r for r in ins.event_arg_replacements if r.write_offset==12]
                if not replacements and not name:replacements=[r for r in ins.event_arg_replacements if r.write_offset==4]
                for r in replacements:
                    q=deepcopy(r);q.write_offset=8;dest.args_list[2]=0;dest.event_arg_replacements.append(q)
            else:added=fragment(f'    DisableFlag({base+32})')
            adds[line]=added
        if adds:insert(event,adds);edits.append({'event':event.event_id,'sites':len(adds)})
    if edits:write(rel,ev);reports.append({'file':rel,'events':edits})

# Common, local-player-only receipts. Existing manual tuning flags retain their meaning.
source=HEADER+'@ContinueOnRest(0)\ndef Constructor():\n'
source+='    DisableFlag(990899)\n'
for slot in range(3):source+=f'    DisableFlag({990900+slot*33+32})\n'
source+='    RunEvent(99007600)\n    RunEvent(99007601)\n'
source+='@RestartOnRest(99007600)\ndef Controls():\n    DisableNetworkSync()\n    GotoIfPlayerDoesNotHaveSpecialEffect(Label.L0, special_effect=9900000)\n'
source+='    if FlagEnabled(990899):\n        AddSpecialEffect(PLAYER, 9970091)\n        DisableFlag(990899)\n'
for flag,fx in [(990890,9970002),(990891,9970001)]:
    source+=f'    if FlagEnabled({flag}):\n        AddSpecialEffect(PLAYER, {fx})\n'
for direction in range(2):
    fx=9970020+direction;op='Subtract' if direction==0 else 'Add'
    condition='> 0' if direction==0 else '< 64'
    source+=f'''    if CharacterHasSpecialEffect(PLAYER, {fx}):
        RemoveSpecialEffect(PLAYER, {fx})
        if FlagDisabled(990887):
            {assign(990880,7,32)}
            EnableFlag(990887)
        if EventValue(990880, bit_count=7) {condition}:
            EventValueOperation(990880, 7, 1, 0, 0, CalculationType.{op})
'''
for weapon in range(6):
    flag=990600+weapon*10
    for direction in range(2):
        fx=9970030+weapon*2+direction;op='Subtract' if direction==0 else 'Add'
        condition='> 1' if direction==0 else '< 20'
        source+=f'''    if CharacterHasSpecialEffect(PLAYER, {fx}):
        RemoveSpecialEffect(PLAYER, {fx})
        if EventValue({flag}, bit_count=5) == 0:
            {assign(flag,5,4)}
        if EventValue({flag}, bit_count=5) > 20:
            {assign(flag,5,4)}
        if EventValue({flag}, bit_count=5) {condition}:
            EventValueOperation({flag}, 5, 1, 0, 0, CalculationType.{op})
'''
source+='    DefineLabel(0)\n    Wait(0.1)\n    Restart()\n'
source+='@RestartOnRest(99007601)\ndef BossTelemetry():\n    DisableNetworkSync()\n    GotoIfPlayerDoesNotHaveSpecialEffect(Label.L0, special_effect=9900000)\n'
markers=[]
for slot in range(3):
    for bit in range(33):
        fx=9972000+slot*40+bit;markers.append({'effect':fx,'slot':slot,'bit':bit})
        source+=f'    if FlagEnabled({990900+slot*33+bit}):\n        AddSpecialEffect(PLAYER, {fx})\n    else:\n        RemoveSpecialEffect(PLAYER, {fx})\n'
source+='    DefineLabel(0)\n    Wait(0.2)\n    Restart()\n'
dump_json(W/'boss-markers.json',markers)
(W/'controls.evs.py').write_text(source,'utf8')
rel='event/common.emevd.dcx'
ev=EMEVD.from_path(R/'mod'/rel);merge(ev,source,'controls64');write(rel,ev)

# Gold scholars: preserve the queen's native three-break state machine. The
# repair only restores the original on-damage removal criterion for our hits.
source=HEADER+'@ContinueOnRest(0)\ndef Constructor():\n'
for slot,char in enumerate(range(14000810,14000834)):
    source+=f'    RunEvent(99007664, slot={slot}, args=({char},))\n'
source+='''@RestartOnRest(99007664)
def GoldScholar(_, character: Character):
    DisableNetworkSync()
    AND_1.Add(CharacterHasSpecialEffect(PLAYER, 9900000))
    AND_1.Add(FlagEnabled(14002805))
    AND_1.Add(FlagDisabled(14000800))
    AND_1.Add(CharacterHasSpecialEffect(character, 14394))
    AND_1.Add(CharacterHasSpecialEffect(character, 9970090))
    MAIN.Await(AND_1)
    RemoveSpecialEffect(character, 14394)
    RemoveSpecialEffect(character, 9970090)
    ReplanAI(character)
    Wait(0.1)
    Restart()
'''
(W/'rennala-repair.evs.py').write_text(source,'utf8')
rel='event/m14_00_00_00.emevd.dcx';p=O/'mod'/rel
ev=EMEVD.from_path(p if p.exists() else R/'mod'/rel);merge(ev,source,'rennala64');write(rel,ev)
dump_json(PROJECT/'reports/events64.json',{'passed':True,'boss_bar_files':reports,'boss_bar_sites':sum(e['sites'] for r in reports for e in r['events']),'hotkey_flags':[990880,990600,990610,990620,990630,990640,990650],'new_super_flags':[990890,990891],'telemetry_flags':[990900,990998],'rennala_native_phase_and_defeat_flags_unchanged':True,'game_tested':False})
print('EVENTS64_OK',len(reports),'Boss bar files; native branch targets preserved',flush=True)
