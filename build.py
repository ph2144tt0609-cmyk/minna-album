"""index.html.tpl に Supabase の接続先（sizucu compass の .env）を差し込んで index.html を作る。"""
import pathlib, re

here = pathlib.Path(__file__).parent
env = (pathlib.Path(r"C:\dev\sizucu-compass\.env")).read_text(encoding="utf-8")
url = re.search(r"^VITE_SUPABASE_URL=(\S+)", env, re.M).group(1)
key = re.search(r"^VITE_SUPABASE_ANON_KEY=(\S+)", env, re.M).group(1)
html = (here / "index.html.tpl").read_text(encoding="utf-8")
html = html.replace("__SB_URL__", url).replace("__SB_KEY__", key)
(here / "index.html").write_text(html, encoding="utf-8")
print("ok", url, key[:12] + "…")
