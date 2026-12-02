"""레슨요정 아이콘 생성 스크립트 (핵심 자산, 삭제 금지)

2026-12-03 새 디자인: 'B. 날개 요정' — 보라 배경 + 흰 둥근 요정 + 연보라 날개 + 머리 위 노란 별.
부기 '캐릭터 로고' 가이드 원칙(둥근 굵은 실루엣 하나, 색 3개, 크게 채움, 얇은 선·그림자 없음)을 따름.
시안 비교: docs/assets/icon_drafts/compare.html. 예전 지팡이 아이콘은 git 기록(cc36c5a 이전)에 있음.

실행: python3 build_icons.py  → icons/ 폴더의 SVG·PNG를 모두 다시 만든다 (macOS sips 사용).
"""
import math
import os
import subprocess

BG = '#7C3AED'      # 배경 보라 (violet-600)
BODY = '#FFFFFF'    # 요정 몸
WING = '#DDD6FE'    # 날개 (violet-200)
STAR = '#FBBF24'    # 머리 위 별 (amber-400)
INK = '#1F2937'     # 눈·입
BLUSH = '#F9A8D4'   # 볼 (pink-300)


def star5(cx, cy, outer, inner, rot=-90):
    pts = []
    for i in range(10):
        a = math.radians(rot + i * 36)
        rr = outer if i % 2 == 0 else inner
        pts.append(f"{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}")
    return "M " + " L ".join(pts) + " Z"


def artwork():
    """1024×1024 좌표의 캐릭터 (배경 제외)."""
    ex, ey, gap = 462, 600, 190
    x1, x2 = ex - gap / 2, ex + gap / 2
    return f'''<ellipse cx="770" cy="360" rx="210" ry="135" transform="rotate(-32 770 360)" fill="{WING}"/>
    <ellipse cx="850" cy="590" rx="160" ry="100" transform="rotate(18 850 590)" fill="{WING}"/>
    <rect x="430" y="140" width="64" height="160" rx="32" fill="{BODY}"/>
    <path d="{star5(462, 150, 120, 58)}" fill="{STAR}" stroke="{STAR}" stroke-width="36" stroke-linejoin="round"/>
    <path d="M 70 1024 L 70 640 C 70 400 250 270 462 270 C 674 270 850 400 850 640 L 850 1024 Z" fill="{BODY}"/>
    <ellipse cx="{x1}" cy="{ey}" rx="34" ry="44" fill="{INK}"/>
    <ellipse cx="{x2}" cy="{ey}" rx="34" ry="44" fill="{INK}"/>
    <ellipse cx="{x1 - 70}" cy="{ey + 80}" rx="44" ry="30" fill="{BLUSH}"/>
    <ellipse cx="{x2 + 70}" cy="{ey + 80}" rx="44" ry="30" fill="{BLUSH}"/>
    <path d="M {ex - 40} {ey + 70} Q {ex} {ey + 112} {ex + 40} {ey + 70}" stroke="{INK}" stroke-width="24" fill="none" stroke-linecap="round"/>'''


def create_svg(kind='standard'):
    """kind:
    - standard: 모서리 둥근 아이콘 (파비콘, PWA any, 앱 안 로고)
    - square:   모서리 없는 꽉 찬 정사각형 (애플 홈 화면·앱스토어 — OS가 직접 모서리를 깎음)
    - maskable: 안드로이드 마스크용. 캐릭터를 아래 가운데 기준 80%로 줄여 안전 영역(가운데 원) 안에 둠
    """
    rx = 225 if kind == 'standard' else 0
    if kind == 'maskable':
        art = f'<g transform="translate(512 1024) scale(0.8) translate(-512 -1024)">{artwork()}</g>'
    else:
        art = artwork()
    clip_open = '<clipPath id="r"><rect width="1024" height="1024" rx="%d"/></clipPath>' % rx
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>{clip_open}</defs>
  <g clip-path="url(#r)">
    <rect width="1024" height="1024" fill="{BG}"/>
    {art}
  </g>
</svg>
'''


def main():
    os.makedirs('icons', exist_ok=True)
    svgs = {
        'icons/icon.svg': create_svg('standard'),
        'icons/icon-square.svg': create_svg('square'),
        'icons/icon-maskable.svg': create_svg('maskable'),
    }
    for path, svg in svgs.items():
        with open(path, 'w', encoding='utf-8') as f:
            f.write(svg)
        print(f"Created {path}")

    targets = [
        ('icons/icon.svg', 'icons/icon-512.png', 512),
        ('icons/icon.svg', 'icons/icon-192.png', 192),
        ('icons/icon.svg', 'icons/favicon.png', 32),
        ('icons/icon-square.svg', 'icons/apple-touch-icon.png', 180),
        ('icons/icon-square.svg', 'icons/icon-1024-appstore.png', 1024),
        ('icons/icon-maskable.svg', 'icons/icon-maskable-512.png', 512),
        ('icons/icon-maskable.svg', 'icons/icon-maskable-192.png', 192),
    ]
    for src, dst, size in targets:
        cmd = ['sips', '-s', 'format', 'png', '-z', str(size), str(size), src, '--out', dst]
        res = subprocess.run(cmd, capture_output=True, text=True)
        print(f"Generated {dst} ({size}x{size})" if res.returncode == 0 else f"Failed {dst}: {res.stderr}")

    # 애플 홈 화면·앱스토어 아이콘은 투명 영역(알파)이 있으면 안 됨 → JPEG를 거쳐 알파를 없앤 PNG로 다시 저장
    for dst in ('icons/apple-touch-icon.png', 'icons/icon-1024-appstore.png'):
        tmp = dst + '.tmp.jpg'
        subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '100', dst, '--out', tmp], capture_output=True)
        subprocess.run(['sips', '-s', 'format', 'png', tmp, '--out', dst], capture_output=True)
        os.remove(tmp)
        print(f"Flattened {dst} (no alpha)")


if __name__ == '__main__':
    main()
