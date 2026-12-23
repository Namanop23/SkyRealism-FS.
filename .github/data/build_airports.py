"""Build assets/airports.json from OurAirports open data (public domain).
Usage: python .github/data/build_airports.py [airports.csv] [runways.csv]
"""
import csv, json, sys
from pathlib import Path

A=Path(sys.argv[1] if len(sys.argv)>1 else "/tmp/airports/airports.csv")
R=Path(sys.argv[2] if len(sys.argv)>2 else "/tmp/airports/runways.csv")

runways={}
with R.open(newline='',encoding='utf-8') as f:
    for r in csv.DictReader(f):
        if r.get('closed')=='1': continue
        try:
            ln=int(float(r['length_ft'] or 0)); wd=int(float(r['width_ft'] or 0))
        except ValueError:
            continue
        if ln<1800: continue
        le=r.get('le_ident') or ''; he=r.get('he_ident') or ''
        hdg=r.get('le_heading_degT') or ''
        try: h=round(float(hdg))
        except ValueError: h=0
        runways.setdefault(r['airport_ident'],[]).append([le,he,ln,wd,h,r.get('surface') or ''])
rows=[]
with A.open(newline='',encoding='utf-8') as f:
    for a in csv.DictReader(f):
        typ=a.get('type')
        if typ not in ('large_airport','medium_airport'): continue
        code=(a.get('icao_code') or '').strip().upper()
        if len(code)!=4: code=(a.get('ident') or '').strip().upper()
        if len(code)!=4: continue
        if typ=='medium_airport' and a.get('scheduled_service')!='yes': continue
        if a.get('iso_country')=='US' and typ=='medium_airport' and a.get('scheduled_service')!='yes': continue
        try:
            lat=round(float(a['latitude_deg']),4); lon=round(float(a['longitude_deg']),4)
            elev=int(float(a.get('elevation_ft') or 0))
        except ValueError:
            continue
        rw=runways.get(a['ident'],[]) or runways.get(code,[])
        if not rw and typ=='medium_airport': continue
        rw=sorted(rw,key=lambda x:-x[2])[:3]
        rows.append([code,a['name'][:60],lat,lon,elev,(a.get('municipality') or '')[:32],rw])
seen=set(); out=[]
for r in sorted(rows,key=lambda x:(x[0])):
    if r[0] in seen: continue
    seen.add(r[0]); out.append(r)
Path('assets/airports.json').write_text(json.dumps(out,separators=(',',':')),encoding='utf-8')
print(len(out),'airports',Path('assets/airports.json').stat().st_size,'bytes')
