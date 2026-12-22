"""Synthesize original seamless stereo beds and transients. Run from the project root.
Requires numpy and ffmpeg. No downloaded assets or recorded samples are used here.
"""
from pathlib import Path
import subprocess
import numpy as np
OUT=Path('audio/plant')
OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(29061)
pi=np.pi
def timeline(d,rate=32000):
    global t,f,n,fs,dur
    fs=rate
    dur=d
    n=round(fs*d)
    t=np.arange(n)/fs
    f=np.fft.rfftfreq(n,1/fs)
def osc(hz,phase=0):
    return np.sin(2*pi*t*round(hz*dur)/dur+phase)
def noise(centres,fc=34):
    # Sample only complete Fourier bins. Shape the spectrum of both air and structure.
    z=rng.normal(size=len(f))+1j*rng.normal(size=len(f))
    a=np.zeros_like(f)
    for center,width,gain in centres:
        a+=gain*np.exp(-.5*((f-center)/width)**2)
    a*=1-np.exp(-(f/fc)**4)
    a[0]=a[-1]=0.
    out=np.fft.irfft(z*a,n=n)
    return out/np.std(out)
def field(env,spread=.4):
    lo=noise(env)
    return np.stack([lo+spread*noise(env) for i in range(2)],axis=-1)/(1+spread**2)**.5
def mono(y): return np.stack([y,y],axis=-1)
def dynamics(y): return (1+.056*osc(.28)+.036*osc(.71)+.018*osc(2.32))[:,None]*y
def write(name,y,rms=.147,peak=.86,q=4):
    y=y-y.mean(axis=0)
    y=np.tanh(y*min(rms/np.sqrt(np.mean(y*y)),1.34*peak/abs(y).max()))
    y*=min(1,peak/abs(y).max())
    p=OUT/(name+'.ogg')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ac',str(y.ndim),'-ar',str(fs),'-i','-','-c:a','libvorbis','-q:a',str(q),str(p)],input=y.astype('<f4').tobytes(),check=True)
    print(name,p.stat().st_size, 'RMS %.1f dB   Peak %.1f dB'%(20*np.log10(np.std(y)),20*np.log10(abs(y).max())))
# Irregular combustion and low jet plume mixing. Centre the bottom octave.
timeline(9.,24000)
bass=noise([(52,15,1),(84,33,.67),(149,41,.45),(220,76,.27)],28)
jet=field([(109,68,1),(246,114,.68),(480,210,.43),(930,486,.25),(1737,840,.15),(3480,1230,.074),(6050,1820,.026)],.56)
write('plume',dynamics(.63*mono(bass)+jet*(1+.05*osc(6.4))[:,None]),.176)
# Broadband inlet suction, compressor hiss and off-axis harmonics.
timeline(7.,32000)
intake=field([(202,116,.4),(650,263,.65),(1260,400,.68),(2410,612,.54),(3850,740,.36),(6011,1110,.18),(8150,1690,.075)],.50)
write('duct',dynamics(intake),.128)
timeline(6.,32000)
# A pressure signature with stable shaft orders and jittering side bands. This
# layer tracks the blade-passing frequency, at 1000 Hz before resampling.
edge=noise([(1000,11,1),(2000,21,.48),(2996,36,.26),(4004,53,.176),(5150,451,.035)])
sway=osc(.5)*.48+osc(1.83)*.144+osc(4.16)*.077
tone=sum(osc(1000*j,sway*j)*v for j,v in enumerate((0.,1.,.355,.145,.078,.034,.015)))
write('blades',edge*.63+tone*.36+noise([(788,240,.6),(1577,372,1.),(2802,602,.4)])*.86,.116)
# Near a fast fan, complete rotor orders form a metallic broadband growl.
# Each of these banks has a different spectrum, with irregular order amplitudes.
for name,base,peak in [('narrow',68.,17.),('wide',34.,20.)]:
    tone=0.
    for k in range(1,97):
        scale=(.83*np.exp(-.5*((k-peak)/(peak*.77))**2)+.24*np.exp(-k*.019))
        weight=rng.uniform(.04,1.3)*scale*(1.6 if k in [1,2,3,4,6,7] else 1.)
        fm=k*(.016*osc(.5)+.007*osc(1.17))+.13*osc(4.33)
        a=rng.uniform(-pi,pi)
        tone+=weight*osc(k*base,a+fm)
        tone+=weight*.392*osc(k*base+1.33,a+fm*.76)
    tone/=np.std(tone)
    growl=field([(182,111,.72),(502,281,.95),(1073,442,.51),(1880,503,.27),(3118,765,.13)],.48)
    write(name,dynamics(.84*mono(tone)+.76*growl),.152)
timeline(8.,32000)
v=noise([(368,68,.45),(728,250,.23),(1573,232,.166),(2127,44,.56),(2740,21,.83),(4365,160,.36),(5340,793,.17),(6720,1504,.085)])
high=osc(2740,osc(.375)*1.6)+.57*osc(2110,osc(1.125)*.73)+.25*osc(4365)
write('core',v+.127*high,.122)
timeline(7.,24000)
pulses=mono(noise([(43,14,1),(72,15,.63),(108,31,.57),(165,41,.83),(285,91,.41),(388,31,.14)]))
cabin=field([(321,221,1),(857,173,.31),(1330,472,.24),(2640,733,.074)],.53)
write('cabin',dynamics(.78*pulses+.59*cabin),.16)
timeline(8.,32000)
write('slipstream',dynamics(field([(156,81,.69),(345,201,1.),(808,260,.51),(1622,597,.32),(3248,850,.17),(7203,1850,.077)],.82)),.15)
timeline(6.,24000)
# Wheel contact, with several pitches and irregular runway joint spacing.
roll=field([(60,19,.99),(137,43,.82),(276,94,.56),(694,212,.31),(1917,843,.074)],.55)
for u in np.cumsum(rng.uniform(.31,.385,16)):
    z=np.mod(t-u,dur)
    tap=np.exp(-23*z)*(1.-np.exp(-590*z))
    roll+=1.9*mono((osc(79)+osc(121)+.41*osc(313))*tap)
write('wheels',roll,.157)
timeline(1.75,32000)
thud=field([(62,27,1),(132,52,.75),(531,317,.32),(1983,641,.055)])
skid=field([(945,190,1),(1590,242,.61),(2904,513,.35)],.78)
def pulse(delay,k):
    a=np.maximum(0,t-delay)
    return np.exp(-k*a)*(1-np.exp(-a*230))
touch=thud*(pulse(0,4.6)+.8*pulse(.12,6.4)+.48*pulse(.35,6.9))[:,None]
touch+=(skid+mono(osc(721,792*t*t))*.38)*pulse(.038,6.2)[:,None]*.63
write('touchdown',touch,.129)
timeline(1.5,24000)
spark=field([(77,27,1),(133,36,.7),(234,134,.66),(538,292,.34),(1910,680,.112)],.39)
write('lightoff',spark*((1.-np.exp(-t*9.5))*np.exp(-t*2.5))[:,None],.125)
