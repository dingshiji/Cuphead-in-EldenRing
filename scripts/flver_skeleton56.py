"""Preserve ER's SkeletonSet, omitted by the bundled Soulstruct 2.6 writer.

Layout source: SoulsFormatsNEXT/Formats/FLVER/FLVER2/SkeletonSet.cs.
The patch is process-local; shared tools and installed game files are not changed.
"""
from er_data import *
from soulstruct.flver import FLVER
from soulstruct.flver import core
from soulstruct.utilities.binary import BinaryReader
import inspect, textwrap

def skeleton_offset(raw):
    position=[]
    ns=dict(vars(core));ns['_record56']=lambda reader:position.append(reader.position)
    source=textwrap.dedent(inspect.getsource(FLVER._from_flver2_reader.__func__)).replace('@classmethod\n','')
    token='# TODO: Sekiro has an additional unknown structure here.'
    assert source.count(token)==1
    exec(source.replace(token,'_record56(reader)'),ns)
    ns['_from_flver2_reader'](FLVER,BinaryReader(raw))
    return position[0]

def read_skeleton(raw):
    pos=skeleton_offset(raw)
    a,b,x,y=struct.unpack_from('<hhII',raw,pos)
    assert 0<=a<=2048 and 0<=b<=2048,(a,b)
    assert raw[pos+12:pos+32]==bytes(20),('Invalid SkeletonSet header',pos,raw[pos:pos+32].hex())
    assert 0<=x<=len(raw)-a*16 and 0<=y<=len(raw)-b*16,(x,y,len(raw))
    sets=[]
    bone_count=struct.unpack_from('<I',raw,28)[0]
    for n,off in [(a,x),(b,y)]:
        data=raw[off:off+n*16]
        for i in range(n):
            links=struct.unpack_from('<hhhhii',data,i*16)
            assert all(-1<=v<n for v in links[:4]),links
            assert 0<=links[4]<bone_count and links[5]==0,links
        sets.append(data)
    return sets

def write_with_skeleton(f,sets):
    def insert(writer):
        a,b=sets;assert len(a)%16==len(b)%16==0
        off=writer.position
        writer.append(struct.pack('<hhII20x',len(a)//16,len(b)//16,off+32,off+32+len(a)))
        writer.append(a);writer.append(b)
    source=textwrap.dedent(inspect.getsource(FLVER.to_flver2_writer))
    token='# TODO: Write unknown Sekiro struct here.'
    assert source.count(token)==1
    ns=dict(vars(core));ns['_insert56']=insert
    exec(source.replace(token,'_insert56(writer)'),ns)
    raw=bytes(ns['to_flver2_writer'](f))
    assert read_skeleton(raw)==sets
    return raw

if __name__=='__main__':
    from soulstruct.dcx import oodle
    oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
    for rel in ['work/assets/parts/bd_m_1250.partsbnd.dcx','campaign-build/mod/parts/bd_m_9810.partsbnd.dcx','campaign-build/mod/parts/hd_m_1250.partsbnd.dcx']:
        raw=next(e.data for e in Binder.from_path(PROJECT/rel).entries if e.name.endswith('.flver'))
        try:
            sets=read_skeleton(raw)
            f=FLVER.from_bytes(raw)
            print(rel,'COUNTS',[len(x)//16 for x in sets],'ROOT_REGISTERED',[[f.bones[struct.unpack_from('<i',x,i+8)[0]].name for i in range(0,len(x),16) if f.bones[struct.unpack_from('<i',x,i+8)[0]].name in ['RootPos','Pelvis','Spine2']] for x in sets])
        except AssertionError as e:print(rel,'INVALID_SKELETON',str(e))
