import sys,re,glob
for p in glob.glob('/home/claude/game/scripts/**/*.gd',recursive=True)+glob.glob('/home/claude/game/tests/*.gd'):
    s=open(p).read(); t=re.sub(r'^(\t+) +',r'\1',s,flags=re.M)
    if t!=s: open(p,'w').write(t); print('tabs fixed',p)
