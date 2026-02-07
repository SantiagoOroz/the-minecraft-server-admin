import os

DIR = "Sprites/ImgStructures"

def get_image_type(file_path):
    with open(file_path, 'rb') as f:
        header = f.read(12)
        
    if header.startswith(b'\x89PNG\r\n\x1a\n'):
        return "PNG"
    elif header.startswith(b'\xff\xd8\xff'):
        return "JPEG"
    elif header.startswith(b'RIFF') and header[8:12] == b'WEBP':
        return "WEBP"
    elif header.startswith(b'GIF8'):
        return "GIF"
    else:
        return "UNKNOWN: " + str(header)

print(f"Checking files in {DIR}...")
for root, dirs, files in os.walk(DIR):
    for name in files:
        if name.endswith(".png"):
            path = os.path.join(root, name)
            ftype = get_image_type(path)
            if ftype != "PNG":
                print(f"MISMATCH: {name} is {ftype}")
