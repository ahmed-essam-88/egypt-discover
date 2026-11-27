import subprocess,time,sys
from playwright.sync_api import sync_playwright
srv=subprocess.Popen(['python3','-m','http.server','8099','-d','build/web'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
time.sleep(1)
lang=sys.argv[1] if len(sys.argv)>1 else 'en'
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox'])
    ctx=b.new_context(viewport={'width':390,'height':844},device_scale_factor=2)
    pg=ctx.new_page()
    pg.add_init_script(f"localStorage.setItem('flutter.onb','true');localStorage.setItem('flutter.lang','\"{lang}\"');")
    pg.goto('http://localhost:8099/',wait_until='load')
    time.sleep(7)
    pg.screenshot(path=f'/tmp/s_home_{lang}.png')
    W=390
    for i,name in enumerate(['explore','map','trips','more']):
        pg.mouse.click(W*(i+1.5)/5+0,810); time.sleep(4); pg.screenshot(path=f'/tmp/s_{name}_{lang}.png')
    b.close()
srv.terminate()
