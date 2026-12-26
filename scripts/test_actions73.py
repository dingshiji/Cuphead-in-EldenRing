"""Run existing interaction, plane, mounted, cards and native-weapon checks on 73."""
from pathlib import Path
import json
P=Path(__file__).resolve().parents[1]
s=(P/'scripts/test_actions72.py').read_text('utf8').split('# Confirm the same fixture')[0]
s=s.replace('feedback72','feedback73').replace('action-tests72','action-tests73')
ns={'__file__':__file__};exec(compile(s,'regression73','exec'),ns)
path=P/'reports/action-tests73.json';report=json.loads(path.read_text('utf8'))
report['native_weapon_checks']=ns['count'];path.write_text(json.dumps(report,indent=2),'utf8')
print('ACTIONS73_OK',sum(report['checks'].values()),'prior checks;',ns['count'],'native weapon checks')
