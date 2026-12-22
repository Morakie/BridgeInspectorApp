import re,sys,difflib
N={'nineteen ninety eight':'1998','two thousand twelve':'2012','two hundred':'200','fifty':'50','fourteen':'14','ten':'10','eighteen':'18','nine':'9','two':'2','three':'3','g f c i':'gfci','t and p':'t&p'}
def nm(t):
    t=re.sub(r"[^a-z0-9&' ]+",' ',t.lower().replace('-',' ')); t=re.sub(' +',' ',t)
    for a,b in N.items(): t=re.sub(rf'\b{a}\b',b,t)
    return t.split()
ref=open('test/long.txt',encoding='utf-8').read(); hyp=open(sys.argv[1],encoding='utf-8',errors='replace').read(); r,h=nm(ref),nm(hyp)
ops=difflib.SequenceMatcher(None,r,h,autojunk=False).get_opcodes(); bad=sum(max(b-a,d-c) for o,a,b,c,d in ops if o!='equal')
gaps=[' '.join(r[a:b]) for o,a,b,c,d in ops if o in('delete','replace') and (b-a)-(d-c)>=4]; adds=[' '.join(h[c:d]) for o,a,b,c,d in ops if o in('insert','replace') and (d-c)-(b-a)>=4]
print(f"{sys.argv[1]}: {100*bad/len(r):.1f}% of words differ; LOST: {gaps or 'nothing'}; ADDED: {adds or 'nothing'}")
print('   ',[(' '.join(r[a:b]),' '.join(h[c:d])) for o,a,b,c,d in ops if o!='equal'][:40])
