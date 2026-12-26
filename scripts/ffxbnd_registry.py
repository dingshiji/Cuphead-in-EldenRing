"""Elden Ring FFXBND file IDs are typed indices, not arbitrary unique IDs.

Verified against the installed native common-effects binder: FXR indices occupy
0..99999; the matching resource list uses the same index plus 400000.
Do not assign max(all file IDs)+1: that registers FXRs in the resource-list bank.
"""
from copy import deepcopy

def validate_effect_registry(binder):
    entries={e.name:e for e in binder.entries}
    assert len(entries)==len(binder.entries),'Duplicate binder names'
    assert len({e.entry_id for e in binder.entries})==len(binder.entries),'Duplicate binder file IDs'
    for e in binder.entries:
        if e.name.endswith('.fxr'):
            assert 0<=e.entry_id<100000,('FXR in wrong bank',e.name,e.entry_id)
            resources=entries.get(e.name[:-4]+'.ffxreslist')
            assert resources is not None,('Missing resource list',e.name)
            assert resources.entry_id==e.entry_id+400000,('Unpaired resource index',e.name,e.entry_id,resources.entry_id)
    return True

def set_effect_pair(binder, source, target, fxr_data, reslist_data):
    entries={e.name:e for e in binder.entries}
    target_name=f'f{target:09}'
    effect=entries.get(target_name+'.fxr')
    resources=entries.get(target_name+'.ffxreslist')
    # Remove these targets from allocation so reruns repair the old invalid IDs.
    others=[e for e in binder.entries if e not in (effect,resources)]
    used={e.entry_id for e in others}
    index=effect.entry_id if effect and 0<=effect.entry_id<100000 else None
    if index is None or index in used or index+400000 in used:
        index=max((e.entry_id for e in others if e.name.endswith('.fxr') and 0<=e.entry_id<100000),default=-1)+1
        while index in used or index+400000 in used:index+=1
    assert index<100000,'FXR index bank exhausted'
    for ext,entry,data,entry_id in [('.fxr',effect,fxr_data,index),('.ffxreslist',resources,reslist_data,index+400000)]:
        if entry is None:
            entry=deepcopy(entries[f'f{source:09}'+ext])
            entry.path=entry.path.replace(entry.name,target_name+ext)
            binder.entries.append(entry)
        entry.entry_id=entry_id
        entry.data=data
    return index
