import array,sys,wave,os
def split(path,outdir,most=27.0,least=12.0):
    w=wave.open(path); a=array.array('h',w.readframes(w.getnframes())); F=320
    lv=[max(map(abs,a[i:i+F:4]),default=0) for i in range(0,len(a),F)]
    out=[];s=0;n=len(lv)
    while s<n:
        if n-s<=most*50: e=n
        else:
            lo,hi=int(s+least*50),int(s+most*50); W=15; best=None
            run=sum(lv[lo:lo+W])
            for i in range(lo,hi-W):
                if best is None or run<=best[0]: best=(run,i+W//2)
                run+=lv[i+W]-lv[i]
            e=best[1]
        p=os.path.join(outdir,f"p{len(out):03d}.wav"); o=wave.open(p,'wb'); o.setparams((1,2,16000,0,'NONE','')); o.writeframes(a[s*F:e*F].tobytes()); o.close(); out.append(p); s=e
    return out
if __name__=='__main__': print("\n".join(split(*sys.argv[1:3])))
