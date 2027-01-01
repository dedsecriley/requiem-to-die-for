"""python tools/build_viento_detail.py /path/to/Cosindra*.zip (Pillow, numpy)."""
import io
import sys
import zipfile
from PIL import Image, ImageFilter
import numpy as np

# Keep only local deviations at two wavelengths. Do not distribute source maps.
with zipfile.ZipFile(sys.argv[1]) as pack:
    detail = 0
    for region, scale in [('mountain-pass', 6), ('river-valley', 3)]:
        src = Image.open(io.BytesIO(pack.read(region+'/heightmap.png')))
        field = np.asarray(src.convert('F').resize((257,129)), dtype=float)
        field = Image.fromarray(((field-field.min())/np.ptp(field)*255).astype('uint8'))
        detail += np.asarray(field, dtype=float) - np.asarray(field.filter(ImageFilter.GaussianBlur(scale)))
    Image.fromarray(np.clip(128+detail*2,0,255).astype('uint8')).save('assets/environment/isla/viento_detail.png')
