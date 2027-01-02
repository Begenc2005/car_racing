import sys,json,urllib.request,urllib.parse
def q(ds,b): 
    u='https://tnmaccess.nationalmap.gov/api/v1/products?'+urllib.parse.urlencode(dict(datasets=ds,bbox=','.join(map(str,b)),max=60,outputFormat='JSON')); return json.load(urllib.request.urlopen(u,timeout=60))
import math
C=dict(shafer=(38.455,-109.79),zion=(37.213,-112.95),fire=(36.47,-114.52),page=(36.905,-111.49),fisher=(38.72,-109.33),sedona=(34.87,-111.76))
for n,(la,lo) in C.items():
    d=.045; b=(round(lo-d/math.cos(math.radians(la)),4),la-d,round(lo+d/math.cos(math.radians(la)),4),la+d)
    try: r=q('Digital Elevation Model (DEM) 1 meter',b); print(n,r.get('total'),[ (i['title'][-60:],i['publicationDate'],i['sizeInBytes']//1000000) for i in r['items'][:6]])
    except Exception as e: print(n,e)
