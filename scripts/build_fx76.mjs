import {FXR,Game} from '../work/fxr-tools/node_modules/@cccode/fxr/dist/fxr.js';
import fs from 'node:fs/promises';
const w='@ROOT@/work/feedback76';
const data=JSON.parse(await fs.readFile(w+'/bomb-fx.json','utf8'));
const rows=[[497060,497060,1.9],...Object.entries(data.mapping).map(([s,d])=>[Number(s),d,.7])];
const reports=[];
for(const [src,dst,scale] of rows){
 const name=n=>`f${String(n).padStart(9,'0')}`;
 const fx=await FXR.read(w+'/fx/'+name(src)+'.fxr');const resources=fx.root.getResources();
 fx.id=dst;fx.root.scale(scale);
 await fx.saveAs(w+'/fx/'+name(dst)+'-new.fxr',Game.EldenRing);
 await fs.copyFile(w+'/fx/'+name(src)+'.ffxreslist',w+'/fx/'+name(dst)+'-new.ffxreslist');
 const check=await FXR.read(w+'/fx/'+name(dst)+'-new.fxr');
 if(check.id!==dst||JSON.stringify(resources)!==JSON.stringify(check.root.getResources()))throw Error('FX resource roundtrip mismatch');
 reports.push({source:src,destination:dst,spatial_scale:scale,resources_unchanged:true});
}
await fs.writeFile(w+'/fx-validation.json',JSON.stringify({passed:true,effects:reports,game_tested:false},null,2));
console.log('FX76',reports);
