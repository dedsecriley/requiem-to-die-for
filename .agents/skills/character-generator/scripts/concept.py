"""Print a ComfyUI API graph for a reference-guided SDXL character study."""
import argparse
import json

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('image', help='Reference filename in local ComfyUI input')
parser.add_argument('prompt')
parser.add_argument('--crop', nargs=4, type=int, required=True, metavar=('X','Y','W','H'))
parser.add_argument('--size', nargs=2, type=int, default=[704,1408])
parser.add_argument('--seed', type=int, required=True)
parser.add_argument('--strength', type=float, default=.40)
args = parser.parse_args()
x, y, w, h = args.crop
width, height = args.size
if min(x,y)<0 or min(w,h,width,height)<=0 or width%8 or height%8 or not 0<args.strength<=1:
    parser.error('Check crop, output dimensions (multiples of eight), and strength (0,1].')

graph = {}
def node(kind, **inputs):
    key = str(len(graph)+1)
    graph[key] = dict(class_type=kind, inputs=inputs)
    return [key, 0]

model = node('CheckpointLoaderSimple', ckpt_name='sd_xl_base_1.0.safetensors')
clip, vae = [model[0],1], [model[0],2]
image = node('LoadImage', image=args.image)
crop = node('ImageCrop', image=image, x=x, y=y, width=w, height=h)
scaled = node('ImageScale', image=crop, upscale_method='lanczos', width=width, height=height, crop='disabled')
latent = node('VAEEncode', pixels=scaled, vae=vae)
pos = node('CLIPTextEncode', clip=clip, text=args.prompt)
neg = node('CLIPTextEncode', clip=clip, text='wig, doll, mannequin, CGI, plastic skin, glassy stare, crossed eyes, illustration, modern fashion, extra limbs, distorted hands, text, watermark, collage')
result = node('KSampler', model=model, positive=pos, negative=neg, latent_image=latent,
              seed=args.seed, steps=28, cfg=5.0, sampler_name='dpmpp_2m', scheduler='karras', denoise=args.strength)
node('SaveImage', images=node('VAEDecode', samples=result, vae=vae), filename_prefix=f'concept_{args.seed}')
print(json.dumps({'prompt': graph}, indent=2))
