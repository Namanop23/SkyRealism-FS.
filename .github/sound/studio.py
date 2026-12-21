"""Build sound assets for the APK. The game itself makes no downloads."""
import json, subprocess as sp, tempfile, wave, os, traceback, hashlib
from pathlib import Path
import numpy as np
import imageio_ffmpeg
from piper import PiperVoice
import concurrent.futures

FF=imageio_ffmpeg.get_ffmpeg_exe()
WORK=Path(tempfile.mkdtemp())
OUT=Path("audio")
OUT.mkdir(exist_ok=True)
RATE=24000
FILES={
 "airbus":"c/c5/Start_einer_Airbus_A320_%28Air_Berlin%29.oga",
 "boeing":"7/70/Boeing_737%2C_stationair%2C_taxi%C3%ABn_en_vliegen_-_SoundCloud_-_Beeld_en_Geluid.ogg",
 "cargo":"a/ab/UPS_N309UP_767-300ER_Takeoff_Portland_Airport_%28PDX%29.ogv"
}
def get(url,path):
    sp.run(["curl","--fail","--silent","--show-error","-L","--max-time","100","--retry","2","--user-agent","SkyRealismFS/0.2 (https://github.com/Namanop23/SkyRealism-FS.)",url,"-o",str(path)],check=True)
    print(path.name, path.stat().st_size,hashlib.sha256(path.read_bytes()).hexdigest(),flush=True)
def ff(*args, data=None):
    return sp.run([FF,"-v","error","-y",*map(str,args)],input=data,stdout=sp.PIPE,check=True).stdout
def loop(name):
    p=WORK/name
    get("https://upload.wikimedia.org/wikipedia/commons/"+FILES[name],p)
    vals=np.frombuffer(ff("-i",p,"-vn","-ac",1,"-af","highpass=f=42,lowpass=f=7600","-ar",RATE,"-f","f32le","-"),dtype="<f4")
    # Choose a loud section with stable spectral shape and even levels. Avoid fly-by tails.
    n=RATE//4
    x=vals[:len(vals)//n*n].reshape((-1,n))
    levels=np.log(np.mean(x*x,axis=1)+1e-10)
    spec=np.abs(np.fft.rfft(x[:,::2]*np.hanning(n//2),axis=1))[:,:1200].reshape(len(x),40,-1).mean(2)
    spec=np.log(spec+1e-5)
    def score(i):
        part=slice(i,i+28)
        return levels[part].mean()-.95*levels[part].std()-1.3*spec[part].std(0).mean()
    i=max(range(4,len(x)-32),key=score)
    print(name,"start",i/4,"duration",len(vals)/RATE)
    part=x[i:i+28].ravel().copy()
    # Make a phase-continuous circular buffer with a one-second equal-power overlap.
    a=np.linspace(0,np.pi/2,RATE)
    part[:RATE]=part[:RATE]*np.sin(a)+part[-RATE:]*np.cos(a)
    part=part[:-RATE]
    part=np.tanh(part*.16/(np.sqrt(np.mean(part**2))+.000001))
    ff("-f","f32le","-ar",RATE,"-ac",1,"-i","-","-c:a","libvorbis","-q:a","5",OUT/(name+".ogg"),data=part.astype("<f4").tobytes())

lines=json.loads(Path(".github/sound/lines.json").read_text())
def voices(model):
    base=f"en_US-{model}-medium.onnx"
    for ext in ["",".json"]:
        get(f"https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/{model}/medium/{base}{ext}",WORK/(base+ext))
    v=PiperVoice.load(str(WORK/base))
    for key,message in lines.items():
        if (model=="john")!=key.startswith(("pilot","jet","alt","stall","pull")): continue
        p=WORK/(key+".wav")
        with wave.open(str(p),"wb") as f:
            v.synthesize_wav(message,f)
        fx="silenceremove=start_periods=1:start_threshold=-49dB:start_silence=0.03,atempo=1.13,highpass=f=290,lowpass=f=3250,acompressor=threshold=0.07:ratio=4:makeup=2.5,volume=1.6,alimiter=limit=0.92"
        if key.startswith(("alt","stall","pull")): fx="highpass=f=130,atempo=1.05,volume=1.5,alimiter=limit=0.92"
        ff("-i",p,"-af",fx,"-ar",16000,"-ac",1,"-c:a","libvorbis","-q:a","3",OUT/(key+".ogg"))
errors=0
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
    tasks=[pool.submit(loop,name) for name in FILES]+[pool.submit(voices,m) for m in ("john","ljspeech")]
    for task in tasks:
        try: task.result()
        except Exception: errors+=1; traceback.print_exc()
if errors: raise SystemExit(1)
