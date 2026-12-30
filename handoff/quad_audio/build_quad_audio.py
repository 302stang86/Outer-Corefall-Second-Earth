import subprocess, numpy as np, wave, os
from scipy.signal import butter, sosfilt, resample_poly
SR=48000
OUT='/tmp/qs/out/'
def load(f):
    o=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(o,dtype=np.float32).copy()
A={n:load('/tmp/qs/audio/'+f) for n,f in {'eng':'01_ATV_Engine.mp3','drive':'02_ATV_Drive_and_Foley.mp3','tire':'04_Tires_Gravel_Start_Stop.mp3','thud':'05_Heavy_Metal_Thud.mp3','smash':'06_Metal_Smash.mp3','crash':'07_Heavy_Car_Crash.mp3'}.items()}
def seg(n,a,b): return A[n][int(a*SR):int(b*SR)].copy()
def lp(x,f,o=4): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=4): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def bp(x,a,b): return sosfilt(butter(3,[a,b],'band',fs=SR,output='sos'),x)
def rms_norm(x,db=-20.0):
    r=np.sqrt((x**2).mean())+1e-9; return x*(10**(db/20)/r)
def peak_norm(x,db=-1.0):
    p=np.abs(x).max()+1e-9; return x*(10**(db/20)/p)
def pitch(x,ratio):  # resample (changes length and pitch together)
    from fractions import Fraction
    fr=Fraction(ratio).limit_denominator(200)
    return resample_poly(x,fr.denominator,fr.numerator)
def fade(x,i=0.004,o=0.02):
    x=x.copy(); n=int(i*SR); m=int(o*SR)
    if n: x[:n]*=np.linspace(0,1,n)
    if m: x[-m:]*=np.linspace(1,0,m)
    return x
def loopify(x,xf=0.3):
    n=int(xf*SR); t=np.linspace(0,np.pi/2,n)
    head=x[:n]; tail=x[-n:]
    mix=tail*np.cos(t)+head*np.sin(t)
    return np.concatenate([x[n:-n],mix])
def dc(x): return x-x.mean()
def save(name,x):
    x=np.clip(x,-1,1); w=wave.open(OUT+name+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    print(name,round(len(x)/SR,2),'s peak',round(float(np.abs(x).max()),2),'rms dB',round(20*np.log10(np.sqrt((x**2).mean())+1e-9),1))
def mix(*parts):
    n=max(int(o*SR)+len(x) for x,o,g in parts); y=np.zeros(n)
    for x,o,g in parts: y[int(o*SR):int(o*SR)+len(x)]+=x*g
    return y
# ---------------- engine
save('engine_start', peak_norm(fade(hp(dc(seg('eng',0.0,1.7)),40),0.002,0.3),-3))
save('engine_idle', rms_norm(loopify(hp(dc(seg('eng',4.0,11.0)),35),0.35),-20))
save('engine_low_rpm', rms_norm(loopify(hp(dc(seg('drive',14.0,18.5)),35),0.3),-20))
save('engine_mid_rpm', rms_norm(loopify(hp(dc(seg('drive',90.0,96.0)),35),0.3),-20))
save('engine_high_rpm', rms_norm(loopify(hp(dc(seg('drive',42.0,50.0)),35),0.3),-20))
save('engine_stop', peak_norm(fade(hp(dc(seg('eng',19.6,21.4)),35),0.004,0.15),-3))
# ---------------- tires
save('tire_gravel_loop', rms_norm(loopify(dc(seg('tire',3.5,8.5)),0.4),-26))
save('tire_dirt_loop', rms_norm(loopify(lp(dc(seg('tire',5.0,9.0)),1500),0.4),-24))
save('tire_grass_loop', rms_norm(loopify(bp(dc(seg('tire',12.0,16.0)),600,6000),0.4),-30))
save('skid_loop', rms_norm(loopify(dc(seg('tire',28.0,30.3)),0.25),-22))
save('brake_friction', peak_norm(fade(dc(seg('tire',17.6,20.8)),0.01,0.4),-6))
# ---------------- impacts: a crash is a low thump + crumpling crunch + debris, not a ringing metal clang
thud=dc(seg('thud',0.12,0.66)); smash=dc(seg('smash',0.0,0.35)); crashraw=dc(seg('crash',0.12,3.0))
def thud_v(r,g=1.0): return fade(pitch(thud,r),0.001,0.05)*g
def crash_v(a,b,cut,r=1.0): 
    c=lp(crashraw[int(a*SR):int(b*SR)],cut); return fade(pitch(c,r),0.002,0.25)
for i,(r,cr,cut) in enumerate([(1.0,1.0,2200),(1.15,0.95,2600),(0.9,1.05,2000),(1.25,0.9,2400)],1):
    c=crash_v(0.13,0.45,cut,cr)
    save('impact_minor_%02d'%i, peak_norm(mix((lp(thud_v(r),2500),0,1.0),(c,0.01,0.5)),-8))
for i,(r,cr,off) in enumerate([(0.85,0.9,0.0),(0.8,0.85,0.03),(0.95,0.95,0.02),(0.75,0.9,0.05)],1):
    c=crash_v(0.1+0.03*i,1.5+0.1*i,5000,cr)
    sm=fade(lp(smash,5000),0.001,0.1)
    save('impact_moderate_%02d'%i, peak_norm(mix((thud_v(r),0,1.0),(c,0.0+off,0.9),(sm,off,0.12)),-3))
for i,(r,cr,off) in enumerate([(0.7,0.85,0.0),(0.65,0.8,0.04),(0.75,0.9,0.02),(0.6,0.82,0.06)],1):
    c1=crash_v(0.1,2.9,5500,cr)
    c2=crash_v(0.1+0.02*i,1.6,3500,cr*0.8)         # a heavier, lower copy underneath for mass
    sm=fade(lp(smash,4500),0.001,0.1)
    t2=thud_v(r*0.9)
    save('impact_severe_%02d'%i, peak_norm(mix((thud_v(r),0,1.0),(c2,0.02+off,0.7),(c1,0.04+off,0.8),(sm,off,0.1),(t2,0.28+off,0.45)),-1.5))
save('landing_heavy', peak_norm(lp(thud_v(0.7),2500),-5))
save('suspension_bump_a', peak_norm(lp(thud_v(1.3),900),-14))
save('suspension_bump_b', peak_norm(lp(thud_v(1.15),1200),-13))
save('suspension_bottom_out', peak_norm(lp(thud_v(0.85),1800),-8))
