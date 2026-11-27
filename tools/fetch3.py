import json,urllib.request,urllib.parse,time,sys
sys.path.insert(0,'tools')
from places2 import PLACES
H={'User-Agent':'EgyptDiscoverBuild/1.0 (educational app; github.com/ahmed-essam-88/egypt-discover)'}
def api(host,params):
    u=f'https://{host}/w/api.php?'+urllib.parse.urlencode(dict(params,format='json',formatversion='2',redirects='1'))
    for i in range(6):
        try: return json.load(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=25))
        except Exception as e:
            print('retry',e,file=sys.stderr); time.sleep(4+3*i)
    return None
def batch(host,titles,props):
    out={}; 
    for i in range(0,len(titles),20):
        ch=titles[i:i+20]
        d=api(host,dict(action='query',titles='|'.join(ch),**props))
        if not d: continue
        q=d['query']; norm={n['from']:n['to'] for n in q.get('normalized',[])}; red={r['from']:r['to'] for r in q.get('redirects',[])}
        pages={p['title']:p for p in q['pages']}
        for t in ch:
            n=norm.get(t,t); n=red.get(n,n); 
            if n in pages and not pages[n].get('missing'): out[t]=pages[n]
        time.sleep(1)
    return out
titles=[p[0] for p in PLACES]
en=batch('en.wikipedia.org',titles,dict(prop='extracts|coordinates|pageimages|langlinks|pageprops|description',exintro='1',explaintext='1',exlimit='max',pithumbsize='900',piprop='thumbnail|name',lllang='ar',lllimit='max',colimit='max',ppprop='wikibase_item'))
artitles=[]; 
for t,p in en.items():
    if p.get('langlinks'): artitles.append(p['langlinks'][0]['title'])
ar=batch('ar.wikipedia.org',artitles,dict(prop='extracts|description',exintro='1',explaintext='1',exlimit='max'))
R=[]; miss=[]
for t,g,c in PLACES:
    p=en.get(t)
    if not p: miss.append(t); continue
    at=p['langlinks'][0]['title'] if p.get('langlinks') else None
    a=ar.get(at) if at else None
    co=(p.get('coordinates') or [None])[0]
    R.append(dict(src=t,gov=g,cat=c,en=p['title'],ar=at,lat=co['lat'] if co else None,lon=co['lon'] if co else None,
      desc_en=(p.get('extract') or '').strip(),desc_ar=((a or {}).get('extract') or '').strip() or None,
      short_en=p.get('description'),short_ar=(a or {}).get('description'),
      img=(p.get('thumbnail') or {}).get('source'),
      url_en='https://en.wikipedia.org/wiki/'+urllib.parse.quote(p['title'].replace(' ','_')),
      url_ar=('https://ar.wikipedia.org/wiki/'+urllib.parse.quote(at.replace(' ','_'))) if at else None,
      wikidata=(p.get('pageprops') or {}).get('wikibase_item')))
json.dump(R,open('/tmp/raw3.json','w'),ensure_ascii=False)
print(len(R),'ok; missing',miss)
print('no coords',[r['src'] for r in R if r['lat'] is None]);print('no ar',[r['src'] for r in R if not r['ar']]);print('no ar desc',len([r for r in R if not r['desc_ar']]));print('no img',[r['src'] for r in R if not r['img']])
