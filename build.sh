#!/bin/sh
# Tạo index.html độc lập từ game.html: dùng cho trang web (GitHub Pages) và cho app iPhone.
cd "$(dirname "$0")"
SITE="https://vunguyenitcontact.github.io/quy-dao/"
DESC="Quỹ Đạo: Orbit Hop is a free one-tap space game. Sling your comet from planet to planet; one new map a day, the same map for everyone. Play in your browser or get the iPhone app."
{ printf '<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">\n'
  printf '<meta name="theme-color" content="#08091f">\n'
  printf '<meta property="og:type" content="website">\n<meta property="og:site_name" content="Quỹ Đạo: Orbit Hop">\n<meta property="og:title" content="Quỹ Đạo: Orbit Hop – how many planets can you clear?">\n'
  printf '<link rel="canonical" href="%s">\n<meta name="apple-itunes-app" content="app-id=6836128556">\n' "$SITE"
  cat <<'JSONLD'
<script type="application/ld+json">
{"@context":"https://schema.org","@type":"VideoGame","name":"Quỹ Đạo: Orbit Hop","alternateName":["Orbit Hop","Quỹ Đạo","Quy Dao"],"description":"One-tap arcade game: sling your comet from planet to planet before the countdown ring runs out. One new map a day, the same map for every player.","url":"https://vunguyenitcontact.github.io/quy-dao/","image":"https://vunguyenitcontact.github.io/quy-dao/og.png","genre":["Arcade","Casual"],"gamePlatform":["iOS","Web browser"],"applicationCategory":"Game","operatingSystem":"iOS, Web","inLanguage":["en","vi"],"author":{"@type":"Person","name":"Vu Nguyen"},"offers":{"@type":"Offer","price":"0","priceCurrency":"USD"},"sameAs":["https://apps.apple.com/app/id6836128556"]}
</script>
JSONLD
  printf '<meta property="og:description" content="%s">\n<meta property="og:url" content="%s">\n' "$DESC" "$SITE"
  printf '<meta property="og:image" content="%sog.png">\n<meta property="og:image:width" content="1200">\n<meta property="og:image:height" content="630">\n<meta name="twitter:card" content="summary_large_image">\n' "$SITE"
  printf '<link rel="icon" type="image/png" href="icon-192.png">\n<link rel="apple-touch-icon" href="icon-180.png">\n<link rel="manifest" href="manifest.webmanifest">\n'
  printf '<meta name="mobile-web-app-capable" content="yes">\n<meta name="apple-mobile-web-app-capable" content="yes">\n<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">\n<meta name="apple-mobile-web-app-title" content="Orbit Hop">\n'
  sed -n '1,/^<\/style>$/p' game.html
  printf '</head>\n<body>\n'
  sed -n '/^<\/style>$/,$p' game.html | tail -n +2
  printf '</body>\n</html>\n'; } > index.html
# bản cho app iPhone
if [ -d ios/QuyDao/QuyDao ]; then cp index.html ios/QuyDao/QuyDao/index.html; fi
echo "built index.html"
