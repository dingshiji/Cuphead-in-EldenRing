from pathlib import Path
import sys,unittest,json
P=Path(__file__).resolve().parents[1];sys.path.insert(0,str(P/'scripts'))
from combat_report65 import summarize,read_rows,render,ATTACKS

def row(time,kind,detail='',boss='0:1000',session='run1',shelter='4',mult='1',form='ground'):
    return [session,str(time),kind,boss,detail,'Peashooter',form,shelter,'4','4','0',','.join([mult]+['1']*17),'1','0','laser','1','1']

class Report(unittest.TestCase):
    def test_victory_and_release_keep_separate_snapshots(self):
        data=[row(0,'fight_start',shelter='12',mult='1.500000'),row(1,'last_emission','9901000@0.5',shelter='12',mult='1.500000'),row(1,'victory_settings',shelter='12',mult='2.250000'),row(1,'fight_end','native_victory',shelter='12',mult='2.250000'),row(2,'settings',boss='',shelter='13',mult='2.250000')]
        f=summarize(data)[0]
        self.assertIn('×1.500000',f['last_emission'][1]);self.assertIn('×2.250000',f['victory_settings'][1])
        self.assertNotIn('庇护 13',str(f));self.assertEqual(f['reason'],'native_victory')
    def test_attack_counts_and_native_victory(self):
        data=[row(10,'fight_start'),row(11,'attacks','9901001=6'),row(12,'attacks','9901300=10'),row(13,'fight_end','native_victory')]
        f=summarize(data)[0]
        self.assertEqual(f['attacks'],{'散射枪普攻（齐射）':6,'激光伤害段':10})
        self.assertEqual(f['end']-f['start'],3);self.assertEqual(f['reason'],'native_victory')
    def test_plane_sensor_excluded(self):
        data=[row(0,'fight_start'),row(1,'attacks','9900621=20',form='plane'),row(2,'attacks','9900600=7',form='plane')]
        f=summarize(data)[0]
        self.assertEqual(f['attacks'],{'飞机机枪':7});self.assertIsNone(f['end']);self.assertEqual(f['reason'],'unclosed')
    def test_phase_close_is_not_victory(self):
        data=[row(0,'fight_start'),row(20,'fight_end','bar_closed_or_phase_changed'),row(40,'fight_start'),row(60,'fight_end','native_victory')]
        fs=summarize(data);self.assertEqual(len(fs),2);self.assertNotEqual(fs[0]['reason'],'native_victory');self.assertEqual(fs[1]['end']-fs[1]['start'],20)
    def test_requests_and_actual_settings_separate(self):
        data=[row(0,'fight_start'),row(1,'adjust_request','normal 0 +0.25'),row(2,'settings',mult='1.25'),row(3,'settings',mult='1.25')]
        f=summarize(data)[0];self.assertEqual(len(f['requests']),1);self.assertEqual(len(f['settings']),2);self.assertIn('豆子枪普攻 ×1.25',f['settings'][1][1])
    def test_clock_reset_never_merges_previous_battle(self):
        fs=summarize([row(100,'fight_start'),row(101,'attacks','9901000=10'),row(1,'fight_start'),row(2,'attacks','9901000=3')])
        self.assertEqual(len(fs),2);self.assertEqual(fs[0]['reason'],'session_changed');self.assertEqual(fs[1]['attacks'],{'豆子枪普攻':3})
    def test_dual_boss_slots_are_separate(self):
        fs=summarize([row(0,'fight_start'),row(1,'fight_start',boss='1:1001'),row(2,'attacks','9901000=5',boss='0:1000,1:1001'),row(3,'fight_end','native_victory',boss='1:1001')])
        self.assertEqual(fs[0]['reason'],'unclosed');self.assertEqual(fs[1]['reason'],'native_victory')
    def test_truncation_and_html_escaping(self):
        folder=P/'work/report65-tests';reports=folder/'reports';reports.mkdir(parents=True,exist_ok=True)
        data=[row(0,'fight_start'),row(1,'attacks','9901000=3'),row(2,'settings',shelter='<script>bad</script>')]
        source=reports/'boss-combat64.tsv';source.write_text('\n'.join('\t'.join(x) for x in data)+'\npartial\n','utf8')
        (reports/'boss-names64.json').write_text(json.dumps({'1000':'测试样例 <Boss>'}),'utf8')
        good,bad=read_rows(source);self.assertEqual((len(good),bad),(3,1))
        result=render(folder);self.assertEqual(result['incomplete_rows'],1)
        page=Path(result['path']).read_text('utf8');self.assertNotIn('<script>bad',page);self.assertIn('&lt;Boss&gt;',page)
    def test_all_controller_ground_attacks_have_labels(self):
        for ammo in json.loads((P/'assets/ammo.json').read_text('utf8')):
            self.assertIn(ammo['effect'],ATTACKS);self.assertIn(ammo['ex_effect'],ATTACKS)

if __name__=='__main__':unittest.main()
