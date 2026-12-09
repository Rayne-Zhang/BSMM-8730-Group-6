"""Export every analytical SQL view in kidney_transplant_analytics to data/views.js and data/views.json.

Usage (after restoring 02_database/backup/Beyond_the_Wait_Final_DB_20261206.sql):
    pip install pymysql
    python 07_web_app/scripts/export_views.py --user root --password <pw>
"""
import argparse, datetime, decimal, json
from pathlib import Path
import pymysql

p = argparse.ArgumentParser()
p.add_argument("--host", default="localhost"); p.add_argument("--port", type=int, default=3306)
p.add_argument("--user", default="root"); p.add_argument("--password", default="")
p.add_argument("--socket", default=None)
a = p.parse_args()
kw = dict(user=a.user, password=a.password, db="kidney_transplant_analytics")
kw.update(unix_socket=a.socket) if a.socket else kw.update(host=a.host, port=a.port)
conn = pymysql.connect(**kw); cur = conn.cursor()
cur.execute("SELECT table_name FROM information_schema.tables WHERE table_schema='kidney_transplant_analytics' AND table_type='VIEW' ORDER BY table_name")
views = [r[0] for r in cur.fetchall()]

def conv(v):
    if isinstance(v, decimal.Decimal): return float(v)
    if isinstance(v, (datetime.date, datetime.datetime)): return v.isoformat()
    return v

data = {}
for v in views:
    cur.execute(f"SELECT * FROM `{v}`")
    data[v] = {"columns": [d[0] for d in cur.description], "rows": [[conv(x) for x in r] for r in cur.fetchall()]}
meta = {"database": "kidney_transplant_analytics", "source_backup": "Beyond_the_Wait_Final_DB_20261206.sql",
        "exported_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC"), "view_count": len(views)}
out = Path(__file__).resolve().parents[1] / "data"
out.mkdir(exist_ok=True)
payload = {"meta": meta, "views": data}
(out / "views.json").write_text(json.dumps(payload), encoding="utf-8")
(out / "views.js").write_text("window.BTW_DATA = " + json.dumps(payload) + ";\n", encoding="utf-8")
print(f"Exported {len(views)} views to {out}")
