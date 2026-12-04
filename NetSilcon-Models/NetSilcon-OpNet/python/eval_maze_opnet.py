"""LiDAR equation in the NetSilcon-64x6 maze test (80 mazes). Writes to stdout; result kept in results/maze_rover_opnet_k2.txt."""
import sys, json, time, numpy as np
import os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(H,'..','..','NetSilcon-64x6','python','maze_sim')); sys.path.insert(0,H)
import eval_maze as E
import opnet as O
from train_rover_opnet import EqChip
eq=O.Equation.from_json(json.load(open(os.path.join(H,'..','models','rover','rover_opnet_k2.json'))))
d=EqChip(eq,'rover equation k2')
tot=[0,0,0]
for nx,ny,cell,secs in E.SETS:
    t0=time.time()
    res=[E.run(d,*E.make_maze(nx,ny,cell,1000+s)[:1],nx,ny,cell,secs,s) for s in range(20)]
    ok=sum(r['ok'] for r in res); cr=sum(r['crash'] for r in res); tot[0]+=ok; tot[1]+=cr; tot[2]+=20
    print(f'{nx}x{ny} {cell} m: exit {ok}/20, crashes {cr}, cells {np.mean([r["cov"] for r in res])*100:.1f} % ({time.time()-t0:.0f} s)',flush=True)
print(f'TOTAL: exit {tot[0]}/{tot[2]}, crashes {tot[1]}')
