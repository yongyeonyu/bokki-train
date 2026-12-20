pairs=[(1,25),(4,22),(6,16),(9,13),(11,19)]
all_sites=set(sum(pairs,()))
layouts=[('base',all_sites)]
for i,pair in enumerate(pairs):
    eight=all_sites-set(pair)
    layouts.extend([(chr(65+i),eight),(chr(65+i),eight-set(pairs[(i+1)%5]))])
