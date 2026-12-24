import glob,re,os,sys
root='/home/claude/game/assets'
n=0
for f in glob.glob(root+'/**/*.import',recursive=True):
    s=open(f).read()
    if 'importer="texture"' not in s: continue
    if '/ui/' in f or '/fonts/' in f: continue
    o=s
    s=re.sub(r'compress/mode=\d','compress/mode=2',s); s=re.sub(r'mipmaps/generate=\w+','mipmaps/generate=true',s); s=re.sub(r'detect_3d/compress_to=\d','detect_3d/compress_to=0',s)
    b=os.path.basename(f)
    if re.search(r'normal|_n\.png|flakes|nor_gl',b,re.I): s=re.sub(r'compress/normal_map=\d','compress/normal_map=1',s)
    hq='true' if ('hdr' in b or b.endswith('_a.png.import')) and False else 'false'
    if '.hdr' in b and 'sky_' not in b: s=re.sub(r'compress/mode=\d','compress/mode=3',s)
    if s!=o: open(f,'w').write(s); n+=1
print('patched',n)
