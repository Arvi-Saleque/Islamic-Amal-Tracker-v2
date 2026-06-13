from PIL import Image
import os
import glob

res_dir = r"android/app/src/main/res"

for path in glob.glob(os.path.join(res_dir, "drawable-*/ic_launcher_foreground.png")):
    img = Image.open(path).convert("RGBA")
    data = img.getdata()
    new_data = []
    for r, g, b, a in data:
        if a > 50:
            new_data.append((255, 255, 255, a))
        else:
            new_data.append((255, 255, 255, 0))
            
    img.putdata(new_data)
    
    output_path = os.path.join(os.path.dirname(path), "ic_stat_notification.png")
    img.save(output_path)
    print(f"Saved {output_path}")
