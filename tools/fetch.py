import json,urllib.request,urllib.parse,time,sys
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,'tools')
from places import PLACES
H={'User-Agent':'EgyptDiscoverBuild/1.0 (educational app; contact via github.com/ahmed-essam-88/egypt-discover)'}
def get(u):
    for i in range(3):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=20))
        except Exception as e:
            err=str(e); time.sleep(1+i)
    return {'_err':err}
import os,hashlib
os.makedirs('/tmp/cache',exist_ok=True)
T0=time.time()
def one(p):
    t,g,c=p
    cf='/tmp/cache/'+hashlib.md5(t.encode()).hexdigest()
    if os.path.exists(cf): return json.load(open(cf))
    if time.time()-T0>85: return {'fail':t,'why':'skipped-time'}
    r=one2(p)
    if 'fail' not in r or 'nosummary' in r.get('why',''): json.dump(r,open(cf,'w'))
    return r
def one2(p):
    t,g,c=p
    q=urllib.parse.quote(t.replace(' ','_'),safe='')
    en=get(f'https://en.wikipedia.org/api/rest_v1/page/summary/{q}?redirect=true')
    if 'title' not in en or en.get('type')=='disambiguation': return {'fail':t,'why':en.get('_err','nosummary/disambig')}
    ll=get('https://en.wikipedia.org/w/api.php?action=query&prop=langlinks&lllang=ar&format=json&redirects=1&titles='+q)
    art=None
    try:
        pg=list(ll['query']['pages'].values())[0]; art=pg['langlinks'][0]['*']
    except Exception: pass
    ar={}
    if art: ar=get('https://ar.wikipedia.org/api/rest_v1/page/summary/'+urllib.parse.quote(art.replace(' ','_'),safe=''))
    co=en.get('coordinates')
    return {'src':t,'gov':g,'cat':c,'en':en.get('title'),'ar':ar.get('title') if ar and 'title' in ar else None,
     'lat':co['lat'] if co else None,'lon':co['lon'] if co else None,
     'desc_en':en.get('extract'),'desc_ar':ar.get('extract') if ar and 'extract' in ar else None,
     'short_en':en.get('description'),'short_ar':ar.get('description') if ar else None,
     'img':(en.get('thumbnail') or {}).get('source'),'img_orig':(en.get('originalimage') or {}).get('source'),
     'url_en':en.get('content_urls',{}).get('desktop',{}).get('page'),
     'url_ar':ar.get('content_urls',{}).get('desktop',{}).get('page') if ar and 'content_urls' in ar else None,
     'wikidata':en.get('wikibase_item')}
with ThreadPoolExecutor(12) as ex: R=list(ex.map(one,PLACES))
ok=[r for r in R if 'fail' not in r]; bad=[r for r in R if 'fail' in r]
json.dump(R,open('/tmp/raw.json','w'),ensure_ascii=False)
print(len(ok),'ok',len(bad),'fail'); print([b['fail'] for b in bad])
print('no coords:',[r['src'] for r in ok if r['lat'] is None]); print('no ar:',[r['src'] for r in ok if not r['ar']]); print('no img:',[r['src'] for r in ok if not r['img']])
