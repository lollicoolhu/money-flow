from PIL import Image

src = Image.open('assets/icons/app_icon.png').convert('RGBA')

# favicon 32x32
src.resize((32, 32), Image.LANCZOS).save('web/favicon.png')

# web/icons
for size in [192, 512]:
    img = src.resize((size, size), Image.LANCZOS)
    img.save(f'web/icons/Icon-{size}.png')
    img.save(f'web/icons/Icon-maskable-{size}.png')

print('favicon + web/icons 全部替换完成')
