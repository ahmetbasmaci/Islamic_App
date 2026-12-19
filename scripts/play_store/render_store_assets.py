"""Render Play Store Feature Graphics (1024x500) & Framed Phone Screenshots (1080x1920)
for Arabic (ar), English (en-US), and Turkish (tr-TR) using Edge Headless HTML->PNG.
"""
import argparse
import base64
import os
import subprocess
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
EDGE_CANDIDATES = [
    r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
    r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
]


def find_edge() -> str:
    for p in EDGE_CANDIDATES:
        if os.path.exists(p):
            return p
    raise SystemExit('Microsoft Edge not found for headless rendering.')


def b64_file(path: str, mime: str) -> str:
    with open(path, 'rb') as fh:
        return f'data:{mime};base64,' + base64.b64encode(fh.read()).decode('ascii')


def render_html(html: str, out_png: str, width: int, height: int) -> None:
    edge = find_edge()
    os.makedirs(os.path.dirname(out_png), exist_ok=True)
    with tempfile.NamedTemporaryFile('w', suffix='.html', encoding='utf-8', delete=False) as tf:
        tf.write(html)
        html_path = tf.name
    try:
        file_url = 'file:///' + html_path.replace('\\', '/')
        cmd = [
            edge,
            '--headless=new',
            '--disable-gpu',
            '--hide-scrollbars',
            '--force-device-scale-factor=1',
            f'--window-size={width},{height}',
            f'--screenshot={out_png}',
            file_url,
        ]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        if os.path.exists(html_path):
            os.remove(html_path)


FEATURE_COPY = {
    'ar': {
        'dir': 'rtl',
        'badge': 'الإصدار الرئيسي 2.0',
        'title': 'زاد المؤمن',
        'subtitle': 'مصحف المدينة بروايتي حفص وشعبة، التحفيظ، التفسير، الأذكار ومواقيت الصلاة',
        'pills': ['مصحف ١٥ سطراً', 'حفص وشعبة', 'وضع التحفيظ', 'أوفلاين بالكامل'],
    },
    'en-US': {
        'dir': 'ltr',
        'badge': 'MAJOR UPDATE 2.0',
        'title': 'Zad Al-Mumin',
        'subtitle': "Madinah Mushaf (Hafs & Shu'bah), Hifz mode, offline Tafseer, Azkar & Prayer Times",
        'pills': ['15-Line Mushaf', "Hafs & Shu'bah", 'Hifz Mode', '100% Offline'],
    },
    'tr-TR': {
        'dir': 'ltr',
        'badge': 'BÜYÜK GÜNCELLEME 2.0',
        'title': 'Zad el-Mümin',
        'subtitle': 'Medine Mushafı (Hafs ve Şube), ezber modu, çevrimdışı tefsir, zikir ve vakitler',
        'pills': ['Medine Mushafı', 'Hafs ve Şube', 'Ezber Modu', 'Çevrimdışı'],
    },
}

SCREENSHOT_SLIDES = [
    {
        'raw': '01_mushaf.png',
        'ar': ('مصحف المدينة المنورة', '١٥ سطراً تفاعلياً مع المقارنة الفورية بين حفص وشعبة'),
        'en-US': ('Interactive Madinah Mushaf', "15-line layout with instant Hafs & Shu'bah comparison"),
        'tr-TR': ('Etkileşimli Medine Mushafı', 'Hafs ve Şube farklarıyla 15 satırlı özgün düzen'),
    },
    {
        'raw': '02_hifz.png',
        'ar': ('وضع التحفيظ الذكي', '٣ أنماط لإخفاء الآيات والكلمات والمراجعة بلمسة واحدة'),
        'en-US': ('Smart Hifz Memorization', '3 masking modes including Hide All Words — tap to reveal'),
        'tr-TR': ('Akıllı Ezber (Hıfz) Modu', 'Tüm kelimeleri gizleme dahil 3 etkileşimli ezber modu'),
    },
    {
        'raw': '03_feed.png',
        'ar': ('زاد اليوم المتجدد', 'آية قرآنية يومية وحديث شريف بتصميم هادئ ومريح'),
        'en-US': ('Daily Spiritual Feed', 'Daily Quran verse with instant audio & authentic Hadith'),
        'tr-TR': ('Günün Manevi Azığı', 'Sesli günlük ayet ve güvenilir kaynaklardan hadis-i şerif'),
    },
    {
        'raw': '04_azkar.png',
        'ar': ('حصن المسلم والمسبحة الذكية', '٢٥ قسماً موثقاً من الأذكار ببطاقات تفاعلية وعدّاد دائري'),
        'en-US': ('25 Hisn Al-Muslim Azkar', 'Interactive radial counters & tactile Smart Tasbih'),
        'tr-TR': ('25 Kategori Sahih Zikir', 'Dairesel sayaçlı zikir kartları ve Akıllı Tesbih'),
    },
    {
        'raw': '05_prayer.png',
        'ar': ('مواقيت الصلاة والأذان والقبلة', 'دقة عالية أوفلاين، ٥ أصوات أذان، وشريط دائم بالبرداية'),
        'en-US': ('Prayer Times, Adhan & Qibla', 'Offline accuracy, 5 Adhan voices & persistent notification bar'),
        'tr-TR': ('Namaz Vakitleri, Ezan ve Kıble', 'Çevrimdışı hassas vakitler, 5 ezan sesi ve bildirim çubuğu'),
    },
    {
        'raw': '06_more.png',
        'ar': ('موسوعة متكاملة بين يديك', 'اختبار القرآن، التقويم الهجري، كتاب الأصول، وتحميل التلاوات'),
        'en-US': ('All-in-One Islamic Suite', 'Quran Quiz, Hijri Calendar, Qira’at Guide & Offline Audio'),
        'tr-TR': ('Kapsamlı İslami Rehber', "Kur'an Testi, Hicri Takvim, Kıraat Rehberi ve Ses İndirme"),
    },
]


def render_feature_graphics() -> None:
    font_b64 = b64_file(os.path.join(ROOT, 'assets', 'fonts', 'NotoNaskhArabic-VariableFont_wght.ttf'), 'font/ttf')
    bg_b64 = b64_file(os.path.join(ROOT, 'docs', 'play_store', 'feature_bg_1024x500.png'), 'image/png')
    icon_b64 = b64_file(os.path.join(ROOT, 'docs', 'branding', 'play_store_icon_512.png'), 'image/png')

    for lang, copy in FEATURE_COPY.items():
        is_rtl = copy['dir'] == 'rtl'
        grad_dir = '270deg' if is_rtl else '90deg'
        bg_pos = '-220px center' if is_rtl else '220px center'
        pills_html = ''.join(f'<span class="pill">{p}</span>' for p in copy['pills'])
        font_family = "'NotoNaskh', 'Segoe UI', sans-serif" if is_rtl else "'Segoe UI', 'NotoNaskh', sans-serif"
        html = f"""<!doctype html>
<html dir="{copy['dir']}">
<head>
<meta charset="utf-8">
<style>
@font-face {{
  font-family: 'NotoNaskh';
  src: url('{font_b64}') format('truetype');
}}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{
  width: 1024px; height: 500px; overflow: hidden;
  font-family: {font_family};
  background: #0D3A29;
}}
.canvas {{
  position: relative; width: 1024px; height: 500px;
  background-color: #0D3A29;
  background-image: url('{bg_b64}');
  background-size: 1024px 500px;
  background-repeat: no-repeat;
  background-position: {bg_pos};
}}
.scrim {{
  position: absolute; inset: 0;
  background: linear-gradient({grad_dir},
    rgba(11, 51, 36, 0.98) 0%,
    rgba(15, 63, 45, 0.94) 44%,
    rgba(13, 55, 39, 0.45) 64%,
    rgba(13, 55, 39, 0.0) 80%);
}}
.content {{
  position: relative; z-index: 2;
  width: 575px; height: 500px;
  padding: 44px 48px;
  display: flex; flex-direction: column; justify-content: center; gap: 16px;
}}
.header-row {{
  display: flex; align-items: center; gap: 18px;
}}
.app-icon {{
  width: 88px; height: 88px; border-radius: 22px;
  box-shadow: 0 12px 28px rgba(0,0,0,0.42), 0 0 0 2px rgba(207, 169, 94, 0.55);
  flex-shrink: 0;
}}
.badge {{
  display: inline-block;
  font-size: 13px; font-weight: 700; letter-spacing: 0.4px;
  color: #E8C97E;
  background: rgba(207, 169, 94, 0.16);
  border: 1px solid rgba(207, 169, 94, 0.45);
  padding: 4px 12px; border-radius: 999px;
  margin-bottom: 6px;
}}
h1 {{
  font-size: {'52px' if is_rtl else '46px'};
  line-height: 1.12; font-weight: 800;
  color: #FAF6EE;
  text-shadow: 0 4px 18px rgba(0,0,0,0.35);
}}
.subtitle {{
  font-size: {'21px' if is_rtl else '19px'};
  line-height: 1.5; font-weight: 500;
  color: rgba(250, 246, 238, 0.90);
}}
.pills {{
  display: flex; flex-wrap: wrap; gap: 8px; margin-top: 4px;
}}
.pill {{
  font-size: 14px; font-weight: 700;
  color: #FAF6EE;
  background: rgba(250, 246, 238, 0.12);
  border: 1px solid rgba(207, 169, 94, 0.40);
  padding: 6px 14px; border-radius: 999px;
}}
.gold-bar {{
  position: absolute; bottom: 0; left: 0; right: 0; height: 5px;
  background: linear-gradient(90deg, #9A742E, #E6C47A, #9A742E);
  z-index: 3;
}}
</style>
</head>
<body>
  <div class="canvas">
    <div class="scrim"></div>
    <div class="content">
      <div class="header-row">
        <img class="app-icon" src="{icon_b64}">
        <div>
          <div class="badge">{copy['badge']}</div>
          <h1>{copy['title']}</h1>
        </div>
      </div>
      <p class="subtitle">{copy['subtitle']}</p>
      <div class="pills">{pills_html}</div>
    </div>
    <div class="gold-bar"></div>
  </div>
</body>
</html>"""
        out_path = os.path.join(ROOT, 'docs', 'play_store', 'metadata', lang, 'featureGraphic.png')
        render_html(html, out_path, 1024, 500)
        print('Rendered featureGraphic:', out_path)


def render_framed_screenshots(raw_dir: str) -> None:
    font_b64 = b64_file(os.path.join(ROOT, 'assets', 'fonts', 'NotoNaskhArabic-VariableFont_wght.ttf'), 'font/ttf')
    for lang in ['ar', 'en-US', 'tr-TR']:
        is_rtl = lang == 'ar'
        font_family = "'NotoNaskh', 'Segoe UI', sans-serif" if is_rtl else "'Segoe UI', 'NotoNaskh', sans-serif"
        for idx, slide in enumerate(SCREENSHOT_SLIDES, 1):
            raw_path = os.path.join(raw_dir, slide['raw'])
            if not os.path.exists(raw_path):
                print(f'Skipping missing raw screenshot: {raw_path}')
                continue
            shot_b64 = b64_file(raw_path, 'image/png')
            title, subtitle = slide[lang]
            html = f"""<!doctype html>
<html dir="{'rtl' if is_rtl else 'ltr'}">
<head>
<meta charset="utf-8">
<style>
@font-face {{
  font-family: 'NotoNaskh';
  src: url('{font_b64}') format('truetype');
}}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{
  width: 1080px; height: 1920px; overflow: hidden;
  font-family: {font_family};
  background: radial-gradient(circle at 50% 18%, #1C6B4E 0%, #14533C 45%, #0A2E20 100%);
}}
.page {{
  position: relative; width: 1080px; height: 1920px;
  display: flex; flex-direction: column; align-items: center;
  padding: 96px 64px 0 64px;
}}
.glow {{
  position: absolute; top: 380px; left: 50%; transform: translateX(-50%);
  width: 820px; height: 820px; border-radius: 50%;
  background: radial-gradient(circle, rgba(207, 169, 94, 0.24) 0%, rgba(207, 169, 94, 0) 68%);
  pointer-events: none;
}}
.header {{
  position: relative; z-index: 2;
  text-align: center; max-width: 940px; margin-bottom: 56px;
}}
.accent-line {{
  width: 72px; height: 5px; border-radius: 99px;
  background: linear-gradient(90deg, #9A742E, #E8C97E, #9A742E);
  margin: 0 auto 24px auto;
}}
h1 {{
  font-size: {'64px' if is_rtl else '56px'};
  line-height: 1.18; font-weight: 800;
  color: #FAF6EE; margin-bottom: 18px;
  text-shadow: 0 6px 24px rgba(0,0,0,0.28);
}}
p {{
  font-size: {'32px' if is_rtl else '29px'};
  line-height: 1.48; font-weight: 500;
  color: rgba(250, 246, 238, 0.88);
}}
.phone-frame {{
  position: relative; z-index: 2;
  width: 730px; flex: 1;
  background: #101614;
  border-radius: 58px 58px 0 0;
  padding: 20px 20px 0 20px;
  box-shadow: 0 -10px 60px rgba(0,0,0,0.45), 0 0 0 3px rgba(207, 169, 94, 0.42);
  overflow: hidden;
}}
.phone-screen {{
  width: 100%; height: 100%;
  border-radius: 42px 42px 0 0;
  overflow: hidden;
  background: #FAF6EE;
}}
.phone-screen img {{
  width: 100%; height: auto; display: block;
}}
</style>
</head>
<body>
  <div class="page">
    <div class="glow"></div>
    <div class="header">
      <div class="accent-line"></div>
      <h1>{title}</h1>
      <p>{subtitle}</p>
    </div>
    <div class="phone-frame">
      <div class="phone-screen">
        <img src="{shot_b64}">
      </div>
    </div>
  </div>
</body>
</html>"""
            out_path = os.path.join(
                ROOT, 'docs', 'play_store', 'metadata', lang, 'phoneScreenshots', f'{idx:02d}.png'
            )
            render_html(html, out_path, 1080, 1920)
        print(f'Rendered phoneScreenshots for {lang}')


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument('--feature', action='store_true')
    parser.add_argument('--screenshots', default='')
    args = parser.parse_args()
    if args.feature:
        render_feature_graphics()
    if args.screenshots:
        render_framed_screenshots(args.screenshots)


if __name__ == '__main__':
    main()
