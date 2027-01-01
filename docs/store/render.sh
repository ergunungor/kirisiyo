#!/bin/sh
# set.html'den mağaza görsellerini ve önizlemeleri üretir.
cd "$(dirname "$0")"
C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
shot(){ "$C" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --window-size="$1" --screenshot="$PWD/$2" "file://$PWD/$3" 2>/dev/null; }
for l in tr en; do
  mkdir -p $l
  for n in 1 2 3 4 5; do shot 1320,2868 $l/0$n.png "set.html?l=$l&n=$n"; done
  { echo '<body style="margin:0;background:#8b8d93;display:flex;gap:28px;padding:28px">'; for n in 1 2 3 4 5; do echo "<img src=\"$l/0$n.png\" width=\"360\">"; done; } > .s.html
  shot 1968,838 onizleme-$l.png .s.html
done
rm .s.html
