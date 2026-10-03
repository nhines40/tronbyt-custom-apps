# NBA Game scoreboard for Tronbyt
# MLB-inspired 64x32 layout. Live panel shows only quarter and clock.

load("encoding/json.star", "json")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

WHITE="#ffffff"
BLACK="#000000"
YELLOW="#ffff00"

TEAM_BG={"ATL":"#E03A3E","BOS":"#007A33","BKN":"#202020","CHA":"#1D1160","CHI":"#CE1141","CLE":"#860038","DAL":"#00538C","DEN":"#0E2240","DET":"#C8102E","GS":"#1D428A","GSW":"#1D428A","HOU":"#CE1141","IND":"#002D62","LAC":"#C8102E","LAL":"#552583","MEM":"#5D76A9","MIA":"#98002E","MIL":"#00471B","MIN":"#0C2340","NO":"#0C2340","NOP":"#0C2340","NY":"#006BB6","NYK":"#006BB6","OKC":"#007AC1","ORL":"#0077C0","PHI":"#006BB6","PHX":"#1D1160","POR":"#E03A3E","SAC":"#5A2D81","SA":"#202020","SAS":"#202020","TOR":"#CE1141","UTA":"#002B5C","UTAH":"#002B5C","WSH":"#002B5C"}
TEAM_NAMES={"ATL":"Atlanta Hawks","BOS":"Boston Celtics","BKN":"Brooklyn Nets","CHA":"Charlotte Hornets","CHI":"Chicago Bulls","CLE":"Cleveland Cavaliers","DAL":"Dallas Mavericks","DEN":"Denver Nuggets","DET":"Detroit Pistons","GSW":"Golden State Warriors","HOU":"Houston Rockets","IND":"Indiana Pacers","LAC":"LA Clippers","LAL":"Los Angeles Lakers","MEM":"Memphis Grizzlies","MIA":"Miami Heat","MIL":"Milwaukee Bucks","MIN":"Minnesota Timberwolves","NOP":"New Orleans Pelicans","NYK":"New York Knicks","OKC":"Oklahoma City Thunder","ORL":"Orlando Magic","PHI":"Philadelphia 76ers","PHX":"Phoenix Suns","POR":"Portland Trail Blazers","SAC":"Sacramento Kings","SAS":"San Antonio Spurs","TOR":"Toronto Raptors","UTA":"Utah Jazz","WSH":"Washington Wizards"}

def spacer_w(w): return render.Box(width=w,height=1)
def spacer_h(h): return render.Box(width=1,height=h)
def s(v,d=""): return v if v!=None and type(v)=="string" else d
def i(v,d=0): return v if v!=None and type(v)=="int" else d

def fetch_json(url,ttl=30):
    r=http.get(url=url,ttl_seconds=ttl)
    if r.status_code!=200: return None
    b=r.body()
    if b==None or len(b)==0 or b[0]!="{": return None
    return json.decode(b)

def score_int(v):
    if type(v)=="int": return v
    if type(v)=="string":
        for n in range(0,200):
            if v==str(n): return n
    return 0

def logo_bytes(url):
    if url=="": return None
    r=http.get(url=url,ttl_seconds=36000)
    return r.body() if r.status_code==200 else None

def team_meta(team):
    if type(team)!="dict": return {"code":"NBA","bg":"#202020","logo":""}
    code=s(team.get("abbreviation"),"NBA")
    if code=="GS": code="GSW"
    elif code=="NO": code="NOP"
    elif code=="NY": code="NYK"
    elif code=="SA": code="SAS"
    elif code=="UTAH": code="UTA"
    col=s(team.get("color"),"")
    if col!="" and col[0]!="#": col="#"+col
    if col=="" or col=="#000000" or col=="#ffffff": col=TEAM_BG.get(code,"#202020")
    logo=s(team.get("logo"),"")
    if logo!="": logo=logo.replace("/500/","/500-dark/")
    return {"code":code,"bg":col,"logo":logo}

def record_text(c):
    records=c.get("records") if type(c)=="dict" else None
    if type(records)!="list": return "0-0"
    for r in records:
        if type(r)=="dict" and s(r.get("summary"),"")!="": return s(r.get("summary"),"")
    return "0-0"

def logo_node(meta):
    img=logo_bytes(meta["logo"])
    if img!=None: return render.Box(width=14,height=14,child=render.Row(children=[render.Image(img,width=14,height=14)],main_align="center",cross_align="center"))
    return render.Text(meta["code"][0],font="6x13",color=WHITE)

def team_tile(meta,value,preview):
    left=render.Box(width=14,height=14,child=render.Row(children=[logo_node(meta)],main_align="center",cross_align="center"))
    if preview:
        right=render.Box(width=19,height=14,child=render.Column(children=[
            render.Box(width=19,height=6,child=render.Row(children=[render.Text(meta["code"],font="tom-thumb",color=WHITE)],main_align="center",cross_align="center")),
            render.Box(width=19,height=8,child=render.Row(children=[render.Text(str(value),font="CG-pixel-3x5-mono",color=WHITE)],main_align="center",cross_align="center")),
        ]))
        return render.Box(color=meta["bg"],height=16,padding=1,child=render.Row(children=[left,spacer_w(1),right],main_align="start",cross_align="center"))
    right=render.Box(width=15,height=14,child=render.Column(children=[
        render.Box(width=15,height=6,child=render.Row(children=[render.Text(meta["code"],font="tom-thumb",color=WHITE)],main_align="center",cross_align="center")),
        render.Box(width=15,height=8,child=render.Row(children=[render.Text(str(value),font="5x8",color=WHITE)],main_align="center",cross_align="center")),
    ]))
    return render.Box(color=meta["bg"],height=16,padding=1,child=render.Row(children=[left,spacer_w(4),right],main_align="start",cross_align="center"))

def left_panel(g):
    preview=g["state"]=="pre"
    av=g["away_record"] if preview else g["away_score"]; hv=g["home_record"] if preview else g["home_score"]
    return render.Box(width=36,child=render.Column(children=[team_tile(g["away"],av,preview),team_tile(g["home"],hv,preview)]))

def centered(text,width,height,font,color=WHITE):
    return render.Box(width=width,height=height,child=render.Row(children=[render.Text(text,font=font,color=color)],main_align="center",cross_align="center"))

def date_tile(g):
    return render.Box(width=28,height=16,child=render.Column(children=[spacer_h(1),centered(g["weekday"],28,6,"tom-thumb"),render.Box(width=28,height=8,child=render.Row(children=[render.Text(g["month"],font="tom-thumb"),spacer_w(2),render.Text(g["day"],font="tom-thumb")],main_align="center",cross_align="center")),spacer_h(1)]))

def time_tile(g):
    parts=g["start"].split(":")
    if len(parts)!=2: return centered(g["start"],28,16,"5x8")
    colon=render.Box(width=1,height=8,child=render.Column(children=[spacer_h(1),render.Box(width=1,height=1,color=WHITE),spacer_h(2),render.Box(width=1,height=1,color=WHITE),spacer_h(3)]))
    return render.Box(width=28,height=16,child=render.Row(children=[render.Text(parts[0],font="5x8"),spacer_w(1),colon,spacer_w(1),render.Text(parts[1],font="5x8")],main_align="center",cross_align="center"))

def live_panel(g):
    return render.Box(width=28,height=32,child=render.Column(children=[spacer_h(7),centered(g["quarter"],28,6,"tom-thumb"),spacer_h(2),centered(g["clock"],28,10,"5x8"),spacer_h(7)]))

def right_panel(g):
    if g["state"]=="pre": return render.Box(width=28,child=render.Column(children=[date_tile(g),time_tile(g)]))
    if g["state"]=="final": return centered("FINAL",28,32,"5x8")
    return live_panel(g)

def parse_event(ev):
    comps=ev.get("competitions") if type(ev)=="dict" else None
    if type(comps)!="list" or len(comps)==0: return None
    comp=comps[0]; cs=comp.get("competitors")
    if type(cs)!="list": return None
    away=None; home=None; ascore=0; hscore=0; arec="0-0"; hrec="0-0"
    for c in cs:
        if type(c)!="dict": continue
        if s(c.get("homeAway"))=="away": away=team_meta(c.get("team")); ascore=score_int(c.get("score")); arec=record_text(c)
        elif s(c.get("homeAway"))=="home": home=team_meta(c.get("team")); hscore=score_int(c.get("score")); hrec=record_text(c)
    if away==None or home==None: return None
    status=ev.get("status"); st=status.get("type") if type(status)=="dict" else {}; raw=s(st.get("state"),"pre") if type(st)=="dict" else "pre"
    state="live" if raw=="in" else ("final" if raw=="post" else "pre")
    period=i(status.get("period"),0) if type(status)=="dict" else 0
    quarter="OT" if period>4 else ({1:"1st",2:"2nd",3:"3rd",4:"4th"}.get(period,""))
    clock=s(status.get("displayClock"),"") if type(status)=="dict" else ""
    date=s(ev.get("date"),""); wd="TBD"; mo=""; day=""; start="TBD"; et=None
    if date!="":
        p=date
        if len(p)==17 and p[16]=="Z": p=p[:16]+":00Z"
        et=time.parse_time(p).in_location("America/New_York"); wd=et.format("Mon").upper(); mo=et.format("Jan").upper(); day=et.format("2"); start=et.format("3:04")
    return {"away":away,"home":home,"away_score":ascore,"home_score":hscore,"away_record":arec,"home_record":hrec,"state":state,"quarter":quarter,"clock":clock,"weekday":wd,"month":mo,"day":day,"start":start,"event_time":et}

def scoreboard(date_key=""):
    url="https://site.api.espn.com/apis/site/v2/sports/basketball/nba/scoreboard?limit=100"
    if date_key!="": url=url+"&dates="+date_key
    data=fetch_json(url,30); out=[]
    if type(data)!="dict" or type(data.get("events"))!="list": return out
    for ev in data.get("events"):
        g=parse_event(ev)
        if g!=None: out.append(g)
    return out

def game_has_team(g,team):
    return g["away"]["code"]==team or g["home"]["code"]==team

def selected_game(config):
    team=s(config.get("team"),"PHI"); now=time.now().in_location("America/New_York")
    # Search yesterday through the next 7 days. Prefer live, then today's final,
    # then the next scheduled game.
    games=[]
    for off in [-1,0,1,2,3,4,5,6,7]:
        d=now+time.parse_duration(str(off*24)+"h"); key=d.format("20060102")
        for g in scoreboard(key):
            if game_has_team(g,team): games.append(g)
    for g in games:
        if g["state"]=="live": return g
    today=now.format("20060102")
    for g in games:
        if g["state"]=="final" and g["event_time"]!=None and g["event_time"].format("20060102")==today: return g
    best=None
    for g in games:
        if g["state"]!="pre" or g["event_time"]==None or g["event_time"]<now: continue
        if best==None or g["event_time"]<best["event_time"]: best=g
    if best!=None: return best
    latest=None
    for g in games:
        if g["state"]=="final" and g["event_time"]!=None and (latest==None or g["event_time"]>latest["event_time"]): latest=g
    return latest

def main(config):
    g=selected_game(config)
    if g==None: return []
    return render.Root(child=render.Box(color=BLACK,width=64,height=32,child=render.Row(children=[left_panel(g),right_panel(g)],main_align="start",cross_align="start")))

def get_schema():
    return schema.Schema(version="1",fields=[
        schema.Dropdown(id="team",name="Team Focus",desc="NBA team to follow.",icon="gear",default="PHI",options=teamOptions),
    ])

teamOptions=[
schema.Option(display="Atlanta Hawks",value="ATL"),schema.Option(display="Boston Celtics",value="BOS"),schema.Option(display="Brooklyn Nets",value="BKN"),schema.Option(display="Charlotte Hornets",value="CHA"),schema.Option(display="Chicago Bulls",value="CHI"),schema.Option(display="Cleveland Cavaliers",value="CLE"),schema.Option(display="Dallas Mavericks",value="DAL"),schema.Option(display="Denver Nuggets",value="DEN"),schema.Option(display="Detroit Pistons",value="DET"),schema.Option(display="Golden State Warriors",value="GSW"),schema.Option(display="Houston Rockets",value="HOU"),schema.Option(display="Indiana Pacers",value="IND"),schema.Option(display="LA Clippers",value="LAC"),schema.Option(display="Los Angeles Lakers",value="LAL"),schema.Option(display="Memphis Grizzlies",value="MEM"),schema.Option(display="Miami Heat",value="MIA"),schema.Option(display="Milwaukee Bucks",value="MIL"),schema.Option(display="Minnesota Timberwolves",value="MIN"),schema.Option(display="New Orleans Pelicans",value="NOP"),schema.Option(display="New York Knicks",value="NYK"),schema.Option(display="Oklahoma City Thunder",value="OKC"),schema.Option(display="Orlando Magic",value="ORL"),schema.Option(display="Philadelphia 76ers",value="PHI"),schema.Option(display="Phoenix Suns",value="PHX"),schema.Option(display="Portland Trail Blazers",value="POR"),schema.Option(display="Sacramento Kings",value="SAC"),schema.Option(display="San Antonio Spurs",value="SAS"),schema.Option(display="Toronto Raptors",value="TOR"),schema.Option(display="Utah Jazz",value="UTA"),schema.Option(display="Washington Wizards",value="WSH")]
