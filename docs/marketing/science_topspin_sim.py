import math
def fly(v0, deg, h0, rpm, model):
    th=math.radians(deg); x,y=0.0,h0; vx,vy=v0*math.cos(th),v0*math.sin(th)
    w=rpm*2*math.pi/60; dt=1/2000; t=0; net=None
    while y>0:
        v=math.hypot(vx,vy)
        if model=="game":   # scripts/ball.gd: drag Cd .47, Magnus 0.0003*w x v, both x0.79, m .024, r .0375
            m,r,cd,sc=0.024,0.0375,0.47,0.79; A=math.pi*r*r
            d=0.5*1.225*cd*A*v*v/m*sc; ax,ay=-d*vx/v,-d*vy/v
            # omega = -z (topspin for +x travel); (-w z) x (vx,vy) = (w*vy, -w*vx)
            ax+=0.0003*w*vy/m*sc; ay+=-0.0003*w*vx/m*sc
        else:               # Lindsey 2025 outdoor Cd .33; Steyn 2025 CL=.195*S; m .026, r .037
            m,r,cd=0.026,0.037,0.33; A=math.pi*r*r; S=r*w/v if v>0 else 0; cl=0.195*S
            q=0.5*1.21*A*v*v/m; ax,ay=-q*cd*vx/v,-q*cd*vy/v
            ax+=q*cl*vy/v; ay+=-q*cl*vx/v
        ay-=9.81; vx+=ax*dt; vy+=ay*dt; x+=vx*dt; y+=vy*dt; t+=dt
        if net is None and x>=6.705: net=y
    return x,net,t
for model in ("real","game"):  # 6 deg = into the net; the reel uses 14 deg
  for rpm in (0,430,1000,1500):
    rpm_g = rpm if model=="real" else rpm  # same rpm both
    x,n,t=fly(17.9,14,0.8,rpm,model)
    print(f"{model:4} {rpm:5} rpm  lands {x:5.2f} m  net height {n if n is None else round(n,2)} m  flight {t:.2f}s")
