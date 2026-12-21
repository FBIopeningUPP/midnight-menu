# Code-synthesized seamless BGM loops (numpy only, no samples, no AI models).
import numpy as np, scipy.io.wavfile as wf, json, os
SR=44100
def mtof(m): return 440*2**((m-69)/12)
def env(n,a,d,s,r):
    a,d,r=int(a*SR),int(d*SR),int(r*SR); e=np.full(n,s,float)
    a=min(a,n); e[:a]=np.linspace(0,1,a,endpoint=False)
    dd=min(d,n-a); e[a:a+dd]=np.linspace(1,s,dd,endpoint=False)
    r=min(r,n); e[n-r:]*=np.linspace(1,0,r); return e
class Song:
    def __init__(s,seed): s.rng=np.random.default_rng(seed)
    def pad(s,f,dur,vel,bright=0.35):
        n=int(dur*SR); t=np.arange(n)/SR; x=np.zeros(n)
        for dt in (-0.07,0,0.06):
            ff=f*2**(dt/12); ph=s.rng.random()*6.28
            x+=np.sin(2*np.pi*ff*t+ph)+bright*np.sin(4*np.pi*ff*t+ph)+0.15*np.sin(6*np.pi*ff*t)
        return x/3*env(n,1.0,0.5,0.8,0.9)*vel
    def pluck(s,f,dur,vel,damp=0.996):
        n=int(dur*SR); p=max(2,int(SR/f)); buf=s.rng.uniform(-1,1,p)
        reps=n//p+2; out=np.empty(reps*p)
        for k in range(reps):  # block-wise Karplus-Strong
            out[k*p:(k+1)*p]=buf; buf=0.5*(buf+np.roll(buf,-1))*damp
        return out[:n]*vel*env(n,0.002,0.1,0.9,0.05)
    def bell(s,f,dur,vel,ratio=3.5,idx=2.2):
        n=int(dur*SR); t=np.arange(n)/SR; I=idx*np.exp(-t*3)
        return np.sin(2*np.pi*f*t+I*np.sin(2*np.pi*f*ratio*t))*np.exp(-t*2.2)*vel*env(n,0.004,0.05,1,0.08)
    def marimba(s,f,dur,vel):
        n=int(dur*SR); t=np.arange(n)/SR
        return (np.sin(2*np.pi*f*t)+0.25*np.sin(2*np.pi*f*4*t)*np.exp(-t*25))*np.exp(-t*6)*vel*env(n,0.002,0.05,1,0.05)
    def bass(s,f,dur,vel):
        n=int(dur*SR); t=np.arange(n)/SR
        return (np.sin(2*np.pi*f*t)+0.3*np.tanh(3*np.sin(2*np.pi*f*t)))*vel*env(n,0.01,0.2,0.7,0.1)
    def kick(s,vel):
        n=int(0.35*SR); t=np.arange(n)/SR; f=45+90*np.exp(-t*30)
        return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*9)*vel
    def hat(s,vel):
        n=int(0.06*SR); x=np.diff(np.concatenate([[0],s.rng.uniform(-1,1,n)]))
        return x*np.exp(-np.arange(n)/SR*70)*vel
    def tick(s,vel):
        n=int(0.03*SR); t=np.arange(n)/SR
        return np.sin(2*np.pi*2400*t)*np.exp(-t*160)*vel
def verb(x,mix):
    y=x.copy()
    for d,g in ((0.031,0.5),(0.047,0.4),(0.071,0.33),(0.113,0.27),(0.173,0.2),(0.257,0.15),(0.36,0.1)):
        y+=np.roll(x,int(d*SR))*g   # circular = seamless
    return x+mix*(y-x)
SPECS=[ # name, bpm, prog [(root,[chord])], lead, drums, mood
 ("01_tide_pool",92,[(50,[62,66,69,73]),(47,[62,66,69,71]),(43,[62,67,71,74]),(45,[61,64,69,73])],"bell","soft","calm, menu"),
 ("02_quiet_gears",84,[(45,[60,64,67,71]),(41,[60,64,69,72]),(43,[59,62,67,71]),(40,[59,64,67,71])],"marimba","tick","thinking, clockwork puzzle"),
 ("03_paper_lanterns",76,[(48,[60,64,67,74]),(45,[60,64,69,72]),(41,[60,65,69,72]),(43,[59,62,67,74])],"bell","none","night, gentle"),
 ("04_glass_maze",100,[(52,[64,67,71,74]),(48,[64,67,72,76]),(50,[62,66,69,74]),(47,[62,66,71,74])],"pluck","soft","bright puzzle level"),
 ("05_moss_garden",70,[(43,[62,67,71,74]),(40,[59,64,67,71]),(36,[60,64,67,72]),(38,[62,66,69,72])],"marimba","none","cozy, idle"),
 ("06_rain_window",80,[(45,[60,64,67,72]),(41,[57,60,65,69]),(48,[60,64,67,71]),(43,[59,62,67,71])],"pluck","tick","rainy, focus"),
 ("07_star_chart",88,[(53,[65,69,72,76]),(50,[62,65,69,72]),(46,[62,65,70,74]),(48,[60,64,67,72])],"bell","soft","space, map screen"),
 ("08_tea_time",96,[(55,[67,71,74,78]),(52,[67,71,76,79]),(48,[64,67,72,76]),(50,[66,69,74,78])],"marimba","soft","cheerful, shop"),
 ("09_deep_library",66,[(40,[55,59,64,67]),(36,[55,60,64,67]),(38,[57,62,66,69]),(35,[54,59,62,66])],"bell","none","mystery, archive"),
 ("10_last_piece",104,[(50,[62,66,69,74]),(55,[62,67,71,74]),(52,[64,67,71,76]),(57,[61,64,69,73])],"pluck","full","final stage, upbeat"),
]
def render(i,name,bpm,prog,lead,drums,mood,bars=8):
    S=Song(100+i); BEAT=60/bpm; BAR=4*BEAT; n=int(round(bars*BAR*SR))
    L=np.zeros(n); R=np.zeros(n)
    def add(x,t,pan=0.5,g=1.0):
        st=int(round(t*SR))%n; idx=(st+np.arange(len(x)))%n   # wrap tails = seamless loop
        np.add.at(L,idx,x*g*np.cos(pan*np.pi/2)); np.add.at(R,idx,x*g*np.sin(pan*np.pi/2))
    allpcs=sorted({c%12 for _,ch in prog for c in ch}); scale=[m for m in range(60,86) if m%12 in allpcs]
    mn=len(scale)//2
    for b in range(bars):
        root,ch=prog[b%len(prog)]; t=b*BAR
        for m in ch: add(S.pad(mtof(m-12),BAR+0.8,0.07),t,0.3+0.4*S.rng.random())
        if drums!="none":
            for k in range(4): add(S.bass(mtof(root-12),BEAT*0.9,0.26),t+k*BEAT)
        arp=ch+[ch[1]+12,ch[2]+12]; pat=[0,2,1,3,2,4,3,5] if b%2==0 else [5,3,4,2,3,1,2,0]
        for k,sidx in enumerate(pat):
            add(S.pluck(mtof(arp[sidx]),BEAT*0.8,0.15),t+k*BEAT/2,0.25 if k%2 else 0.75)
        if drums in("soft","full"):
            for k in range(4):
                if k in(0,2) or (drums=="full" and k==3 and b%2): add(S.kick(0.45),t+k*BEAT)
                add(S.hat(0.07),t+k*BEAT+BEAT/2,0.6)
                if drums=="full": add(S.hat(0.04),t+k*BEAT+BEAT*0.75,0.4)
        if drums=="tick":
            for k in range(8): add(S.tick(0.05 if k%2 else 0.08),t+k*BEAT/2,0.35+0.3*(k%2))
        if b>=2 or bars<=4:
            rhythm=[(0,1.5),(1.5,0.5),(2,2)] if b%4!=3 else [(0,1),(1,1),(2,1),(3,1)]
            for off,d in rhythm:
                mn=int(np.clip(mn+S.rng.choice([-2,-1,-1,0,1,1,2]),0,len(scale)-1))
                if off==0:
                    c=[j for j,sv in enumerate(scale) if sv%12 in [x%12 for x in ch]]; mn=min(c,key=lambda j:abs(j-mn))
                f=mtof(scale[mn]); dur=d*BEAT+0.5
                x={"bell":S.bell,"marimba":S.marimba,"pluck":lambda f,du,v:S.pluck(f*2,du,v,0.998)}[lead](f,dur,0.15)
                add(x,t+off*BEAT,0.55)
    L2=verb(L,0.35); R2=verb(np.roll(R,int(0.011*SR)),0.35)
    st=np.stack([L2,R2],1); st=np.tanh(st/np.abs(st).max()*1.2)/np.tanh(1.2)*0.85
    os.makedirs("wav",exist_ok=True); wf.write(f"wav/{name}.wav",SR,(st*32767).astype(np.int16))
    return dict(file=f"{name}.wav",bpm=bpm,bars=bars,seconds=round(n/SR,2),lead=lead,drums=drums,mood=mood)
if __name__=="__main__":
    meta=[render(i,*s) for i,s in enumerate(SPECS)]
    json.dump(meta,open("loops.json","w"),indent=1); print(json.dumps(meta,indent=1))
