import numpy as np, wave
SR=22050
OUT='../assets/audio/'
rng=np.random.default_rng(3)
def save(name,x):
    x=np.clip(x,-1,1); d=(x*32000).astype(np.int16)
    w=wave.open(OUT+name+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes()); w.close()
def t(sec): return np.arange(int(SR*sec))/SR
def env(n,a=0.005,r=0.1):
    e=np.ones(n); ai=int(a*SR); ri=int(r*SR)
    if ai: e[:ai]=np.linspace(0,1,ai)
    if ri: e[-ri:]*=np.linspace(1,0,ri)
    return e
def sq(f,tt): return np.sign(np.sin(2*np.pi*f*tt))
tt=t(0.04); save('blip', 0.15*sq(660,tt)*env(len(tt),0.002,0.02))
tt=t(0.09); save('select', 0.2*sq(np.where(tt<0.045,880,1320),tt)*env(len(tt),0.002,0.03))
tt=t(0.25); n=rng.uniform(-1,1,len(tt)); save('hit', 0.6*n*np.exp(-tt*18)+0.4*np.sin(2*np.pi*90*tt)*np.exp(-tt*10))
tt=t(0.6); save('chime', 0.25*(np.sin(2*np.pi*784*tt)+0.6*np.sin(2*np.pi*1175*tt)*(tt>0.12)+0.5*np.sin(2*np.pi*1568*tt)*(tt>0.24))*np.exp(-tt*4))
tt=t(0.5); save('heal', 0.2*np.sin(2*np.pi*(400+600*tt)*tt)*env(len(tt),0.01,0.2))
tt=t(1.2); f=420*np.exp(-tt*1.2)+80; ph=2*np.cumsum(np.pi*f/SR)
save('scream', (0.35*np.sign(np.sin(ph))*0.5+0.3*np.sin(ph*1.5)+0.25*rng.uniform(-1,1,len(tt)))*env(len(tt),0.02,0.5))
tt=t(0.35); save('door', 0.4*rng.uniform(-1,1,len(tt))*np.exp(-tt*12)*np.sin(2*np.pi*60*tt)+0.3*np.sin(2*np.pi*70*tt)*np.exp(-tt*8))
tt=t(0.5); save('latin', 0.25*(np.sin(2*np.pi*523*tt)+np.sin(2*np.pi*659*tt)+np.sin(2*np.pi*784*tt))*env(len(tt),0.05,0.3)/2)
# ambient drone loop (8s)
tt=t(8.0)
lfo=0.5+0.5*np.sin(2*np.pi*tt/8)
x=0.12*np.sin(2*np.pi*55*tt)+0.08*np.sin(2*np.pi*55.7*tt)+0.05*np.sin(2*np.pi*82.4*tt)*lfo+0.04*np.sin(2*np.pi*116.5*tt)*(1-lfo)
noise=np.convolve(rng.uniform(-1,1,len(tt)),np.ones(200)/200,'same')*0.6
save('ambient', x+noise*0.5)
# battle loop (4s @ 120bpm) — low pulse + dissonant minor stabs
tt=t(4.0); x=np.zeros_like(tt)
beat=0.5
for k in range(8):
    s=int(k*beat*SR); seg=tt[:int(0.3*SR)]
    x[s:s+len(seg)]+=0.35*np.sin(2*np.pi*55*seg)*np.exp(-seg*10)
    notes=[220,207.6,233.1,196][k%4]
    s2=int((k*beat+0.25)*SR); seg2=tt[:int(0.2*SR)]
    x[s2:s2+len(seg2)]+=0.08*sq(notes,seg2)*np.exp(-seg2*8)
x+=0.05*np.sin(2*np.pi*110*tt)*np.sin(2*np.pi*0.25*tt)
save('battle', x)
print('ok')
