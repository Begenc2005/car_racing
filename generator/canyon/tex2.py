# close-up layers of the canyon (walls, soil, asphalt): real photographs, 2K of about two metres, colours kept apart from the mean
import tex,cv2,numpy as np
L=[('rock_wall_03',.9),('rock_face',.8,500),('dry_riverbed_rock',.9),('rock_face_03',.9),('excavated_soil_wall',.6),('rock_05',.9),('red_laterite_soil_stones',.8),('rocky_trail',.9),('sandy_gravel_02',.9),('gravelly_sand',.9),('red_sand',.7),('asphalt_01',.7),('asphalt_pit_lane',.7),('tarred_gravel',.7)]
import sys; tex.PRE='x'
for i,t in enumerate(L):
    if len(sys.argv)>1 and str(i) not in sys.argv[1:]: continue
    tex.layer(i,*t)
