#!/usr/bin/env bash
# Exits (with a one-line reason) when the full study needs attention:
#   FAILED JOB, NEW ERROR KIND, or PHASE1 DONE <model> <bench> (all 4 shards complete for phase-1 conditions).
cd "$(dirname "$0")/../.."
known="unbound variable|Could not reach Ollama|NoneType. object is not callable|Read timed out|Connection aborted|list index out of range"
done_before=$(cat hpc/.phase1_done 2>/dev/null)
while true; do
  out=$(bash hpc/scripts/watch_full.sh 2>&1)
  echo "$out" | grep -q "badjobs=[1-9]" && { echo "FAILED JOB: $out" | tr '\n' ' '; exit 0; }
  status=""
  for s in fir narval rorqual nibi; do
    r=$(ssh -o ControlPath=hpc/.ssh/$s -o BatchMode=yes -o ConnectTimeout=20 mbabaei@$s.alliancecan.ca "
      unk=\$(grep -l '\"status\": \"error\"' /scratch/mbabaei/autom2m/results/full/runs/*/*/*/*.json 2>/dev/null | xargs -r grep -L -E '$known' | wc -l)
      echo UNK=\$unk
      cd /scratch/mbabaei/autom2m/results/full/raw 2>/dev/null && python3 -c '
import json,glob,collections as C
want={\"classeval\":25*8*3,\"humanevalplus\":41*8*3}
P1={\"single\",\"free\",\"critic\",\"schema\",\"typed_nc\",\"autom2m\",\"typed_ref\",\"autom2m_base\"}
g=C.defaultdict(int)
for f in glob.glob(\"*.jsonl\"):
    b,m=f.split(\"__\")[:2]
    ok={(r[\"task\"],r[\"condition\"],r[\"seed\"]) for r in map(json.loads,open(f)) if r[\"status\"]!=\"error\" and r[\"condition\"] in P1}
    g[(m,b)]+= (len(ok)>=want[b]-3)
for (m,b),n in g.items():
    if n==4: print(\"DONE\",m,b)
'" 2>/dev/null)
    u=$(echo "$r" | sed -n 's/^UNK=//p'); [ "${u:-0}" -ge 1 ] && { echo "NEW ERROR KIND on $s: $u run(s)"; exit 0; }
    status="$status$(echo "$r" | grep '^DONE')"$'\n'
  done
  now=$(echo "$status" | grep DONE | sort -u)
  new=$(comm -13 <(echo "$done_before" | sort -u) <(echo "$now"))
  if [ -n "$new" ]; then echo "$now" > hpc/.phase1_done; echo "PHASE1 DONE: $new" | tr '\n' ' '; exit 0; fi
  sleep 600
done
