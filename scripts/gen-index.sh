#!/usr/bin/env bash
# Generate an index.html listing the RPMs in a directory so the repo is
# browsable from a web browser (GitHub Pages does not auto-index).
#
# Usage: gen-index.sh <directory> <title>
set -euo pipefail

DIR="${1:?usage: gen-index.sh <directory> <title>}"
TITLE="${2:-$DIR}"
mkdir -p "$DIR"

{
cat <<HTML
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${TITLE}</title>
<style>
  :root { --ink:#14171a; --muted:#6b7280; --line:#e6e8eb; --accent:#0b66c3; }
  * { box-sizing: border-box; }
  body { margin:0; font:16px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif; color:var(--ink); background:#fff; }
  .wrap { max-width:780px; margin:0 auto; padding:40px 20px 80px; }
  h1 { font-size:24px; margin:0 0 6px; }
  .crumb { color:var(--muted); font-size:14px; margin:0 0 24px; }
  .crumb a { color:var(--accent); text-decoration:none; }
  table { width:100%; border-collapse:collapse; }
  th, td { text-align:left; padding:11px 12px; border-bottom:1px solid var(--line); }
  th { font-size:12px; text-transform:uppercase; letter-spacing:.06em; color:var(--muted); }
  td a { color:var(--accent); text-decoration:none; font-family:ui-monospace,SFMono-Regular,Menlo,monospace; font-size:14px; word-break:break-all; }
  td.size { color:var(--muted); font-family:ui-monospace,SFMono-Regular,Menlo,monospace; font-size:13px; white-space:nowrap; }
  .empty { color:var(--muted); padding:24px 12px; }
  .foot { margin-top:32px; font-size:13px; color:var(--muted); }
  .foot a { color:var(--accent); text-decoration:none; }
</style>
</head>
<body>
<div class="wrap">
<h1>${TITLE}</h1>
<p class="crumb"><a href="../..">sailfishosapps</a> / ${DIR##*/}</p>
<table>
<thead><tr><th>Package</th><th>Size</th></tr></thead>
<tbody>
HTML

found=0
for f in "$DIR"/*.rpm; do
  [ -e "$f" ] || continue
  found=1
  name="${f##*/}"
  size="$(du -h "$f" | cut -f1)"
  printf '<tr><td><a href="%s">%s</a></td><td class="size">%s</td></tr>\n' "$name" "$name" "$size"
done

if [ "$found" -eq 0 ]; then
  printf '<tr><td class="empty" colspan="2">No packages yet.</td></tr>\n'
fi

cat <<HTML
</tbody>
</table>
<p class="foot">
  <a href="repodata/repomd.xml">repomd.xml</a> &middot;
  <a href="repodata/repomd.xml.asc">signature</a> &middot;
  <a href="../../signing-key.gpg">signing key</a>
</p>
</div>
</body>
</html>
HTML
} > "$DIR/index.html"

echo "Wrote $DIR/index.html"
