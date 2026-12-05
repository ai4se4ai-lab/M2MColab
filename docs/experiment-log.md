# Experiment log: Qwen2.5-Coder 7B

What changed in the code while the Qwen2.5-Coder 7B study ran, and which runs were redone. Raw data:
`results/raw/<bench>__qwen2.5-coder_7b.jsonl` (one row per run) and `results/runs/<bench>/qwen2.5-coder_7b/<condition>/`.
A run counts as done if its row is in the raw file; removing the row makes the schedule redo it.
Backups of every raw file before a purge are in `results/backup/` or were taken by hand before the purge.

## Fixes and the runs they invalidated

Fixes 1 to 13 were made in this order.

| # | Change | Where | Runs redone |
|---|---|---|---|
| 1 | Test runner serves the solution under any module name the tests import; public examples run in one namespace in docstring order | `src/autom2m/pywork.py` | Typed conditions and Single-Gate, ClassEval seed 1 |
| 2 | `test_valid` no longer counts tests stopped by a pending method as vacuous | `src/autom2m/vlib.py` | Typed conditions, ClassEval seed 1 |
| 3 | A list given to a single-valued feature becomes its element (or the joined text) instead of crashing | `src/agenthot/engine/binding.py` | Typed-NC, ClassEval seed 1 |
| 4 | Rules that write code or tests read the task outline (builder example and prompt) | `src/autom2m/examples.py`, `prompts.py` | AutoM2M, Typed-NC, ClassEval seed 1 |
| 5 | The `compiles` validator dedents a method before compiling it | `src/autom2m/vlib.py` | included in 4 and 6 |
| 6 | The Typed-Ref team reads the class outline in every footprint | `teams/make_fixtures.py` (`classeval_reference`) | Typed-Ref, ClassEval seed 1 |
| 7 | A many-valued `method` reference holding one goal Method locates the value | `src/autom2m/vlib.py`, `src/agenthot/session.py` | 3 Typed-NC runs; AutoM2M in 8 |
| 8 | Post-run builder repair uses localized pointer fixes instead of a full revised team | `src/autom2m/loop.py` (`_delta_v2`), `builder.py` | AutoM2M, Typed-Ref, ClassEval seed 1 |
| 9 | The third worked example asks only for documented behaviour, typed and prose alike | `src/autom2m/examples.py` (`TEAM_INV`, `PROSE_INV`) | see below |
| 10 | Lenient compilation (Typed-NC) drops a rule over undeclared classes instead of crashing the engine | `src/agenthot/compiler.py` | ClassEval seed-1 rows with status `error`, redone after the rerun of fix 9 |
| 11 | RQ4 injection: installing a fault keeps the clean run's escalations (no fresh budgets), and footprint and upstream faults count only on values the clean run accepted | `evaluation/rq4/inject.py` | RQ4 inject and transcript, both teams; old data in `results/backup/*.before_protocol_fix.jsonl` |
| 12 | The builder's decoding schema requires every property (`guard`, validator `args`, goal `anchors`, reference flags); before, constrained decoding never emitted an optional property, so no builder team had a guard | `src/autom2m/builder.py` (`TEAM_SCHEMA`) | see "Fix 12" |
| 13 | A structural binding of the wrong type (Typed-NC) goes into a collection as its one element or is dropped, instead of crashing the engine | `src/agenthot/engine/binding.py` | the ClassEval seed-1 `error` row, redone after the step that produced it |

Fix 8 is described in the paper's "Checked repair" paragraph. Fix 9 is reported under External validity.

## Fix 9: the worked-example wording

The third worked example's analyst asked for "edge cases and error conditions". Builder teams copied that rule
almost word for word. With Qwen 7B, their tests then demanded exceptions the task never specifies (`ValueError not
raised` was the most common rejection), and the developers' code had to raise them. On ClassEval, AutoM2M with the
three examples (13.0%) did worse than the one-example configuration (18.6%), which never sees that example.

The example now asks for the edge cases the docstring and examples state, never errors they do not mention, and
its tests assert only stated behaviour. The typed and prose renderings use the same wording, so every builder sees
equivalent examples.

Rerun with `evaluation/scripts/resume_after_examples.sh` (seed 1, both benchmarks):

- Free, Critic, Schema, Typed-NC and AutoM2M: their builders see the examples.
- Single-Gate, after AutoM2M: its budget is AutoM2M's median output tokens, so it must follow the new runs.
- The builder-admission ablation (40 ClassEval tasks). The old data is in `results/backup/`.

Kept:

- Single and Typed-Ref: no builder is involved.
- AutoM2M with one example: it only sees the meter example.

Phases 3 to 6 (RQ4, RQ1, RQ3, seeds 2 and 3, analysis) run after the reruns, so they read only the new runs.

## Fix 11: the RQ4 injection protocol

The first RQ4 pass classified 68% of injected faults correctly on reference teams and 44% on builder teams. On
builder teams, only 6 of 47 validator faults were classified correctly. The cause was the protocol, not attribution.
The fault was installed with `apply_delta`, which after a repair gives every escalated binding a fresh budget. Methods
that escalated in the clean run were therefore re-implemented during the faulted run. A method the clean run had
accepted is tested against the whole class, so it could now fail because a sibling changed. Attribution then found a
stable failure and correctly reported a specification fault, which did not match the injected label.

Two further problems surfaced while testing the fix:

- A value accepted early in the clean run can fail later. `passes_tests` checks a method inside the whole class,
  and sibling methods may change after the value is accepted. Such a value is invalid at the end of the clean run,
  so the injection cannot be blamed for its failure.
- Methods were found by substring (`Method#count` also matched `Method#count_all`). So the validator fault replayed
  the wrong method's accepted code.

The protocol now:

- keeps the clean run's escalations in the faulted run;
- replays every value the clean run accepted;
- counts a fault only on a value the clean run accepted and still held valid at its end (for upstream faults, the
  value downstream of the corrupted one);
- matches methods on name boundaries.

The paper's RQ4 setup paragraph states this.

## Fix 12: the builder schema dropped every guard

No team proposed by the schema-constrained builder had a guard. Constrained decoding never emitted an optional
property, and `guard` was optional. A rule that reads a `Contract` and a `Suite` then fired for every pair. Each method
got one implementation per test suite, including other methods' suites, and some were checked against the wrong
tests. This affected 86 of 89 admitted ClassEval teams and 85 of 107 admitted HumanEval+ teams, always on the rule
producing the deliverable. With every property required, 8 of 8 ClassEval sessions were admitted (7 at the first
proposal) and every implementation rule joins its inputs (`s.method = c.method`). On HumanEval+, 5 of 8 were admitted,
also with joins.

Rerun with `evaluation/scripts/resume_after_schema.sh`; everything removed is in `results/backup/before_schema/`.

- Seed 1, both benchmarks: Typed-NC and AutoM2M, then Single-Gate (its budget follows AutoM2M).
- ClassEval: AutoM2M with one example.
- The v2 half of the builder ablation.
- RQ2: the natural-mutant and independent-seeding studies on builder teams.
- RQ4, all of it, with the fix 11 protocol.
- Then phases 4 to 6.

Kept:

- Single, Free, Critic, Schema and Typed-Ref: none uses the typed-team schema.
- RQ2 mutation, scale and audit studies: they use the hand-written fixture teams.

## Runs kept by decision

The 100 Single runs (ClassEval seed 1) predate fix 1. Single runs the public examples once to decide whether it
stops, so it used an earlier version of the example runner. We kept these runs rather than redo them; seeds 2
and 3 use the current runner.

## Results before fix 9 (seed 1, success %, for the record)

| | ClassEval | HumanEval+ |
|---|---|---|
| Single | 34.0 | 86.0 |
| Single-Gate | 38.0 | 87.2 |
| Free | 23.0 | 68.3 |
| Critic | 18.0 | 64.0 |
| Schema | 25.0 | 74.4 |
| Typed-NC | 6.9 | 37.8 |
| AutoM2M | 13.0 | 56.1 |
| Typed-Ref | 16.0 | 66.5 |
| AutoM2M, one example | 18.6 (86 of 100 tasks) | not run |

On HumanEval+, 42 of 164 AutoM2M sessions (26%) were not admitted. The builder made no progress over three
repair rounds, mostly because of unanchored goals, views without a writer and invented agent names.

## Full study on the Alliance clusters (AutoM2M-Lean), from 2026-11-25

Raw data: `hpc/raw/<site>/full/` (one raw file per benchmark, model and shard), merged into `hpc/processed/full/`.
Jobs: `hpc/jobs.jsonl`. Handled job failures: `hpc/known_failed.txt`.

| # | Change | Where | Effect on runs |
|---|---|---|---|
| 14 | Benchmark loaders read the exported JSONL first (nodes have no `datasets` package) | `evaluation/benchmarks/tasks.py` | smoke runs only; deployed before the full study |
| 15 | A guard that names a variable the rule does not declare is a W1 diagnostic, and wiring inference replaces it by the inferred join | `src/autom2m/checker.py`, `src/autom2m/wiring.py` | deployed 2026-11-25 during the full study. Before, such a guard passed admission and crashed the run (1 run: HumanEval/92, Typed-Ref, Qwen 7B, seed 2, status `error`), so the fix changes no completed run. Errored runs are redone on resubmission. |
| 16 | An unchecked (Typed-NC) team that crashes the engine at run time ends as `compile_error` (not executable), as an uncompilable one does; checked teams still raise. Error records now keep the running team | `src/autom2m/loop.py`, `evaluation/run_matrix.py` | deployed 2026-11-25 during the full study. 1 run before it: ClassEval_89, Typed-NC, Qwen 7B, seed 2 (`TypeError` in object creation), status `error`, redone on resubmission |
| 17 | CodeLlama 13B is served with 3 parallel requests and an 8k context (6 harness workers), because without grouped-query attention 12 x 16k contexts overflow a 40 GB A100 and the node's memory | `hpc/scripts/fleet.py` (`SERVE`) | the first 8 CodeLlama jobs were killed for memory while loading the model (no run recorded); resubmitted 2026-11-26. 8k covers every prompt plus the 4,096-token output cap |
| 18 | DeepSeek-Coder-V2 and StarCoder2 moved from rorqual (none of their jobs had started after a day in the queue) to narval. DeepSeek-Coder-V2 is served with 6 parallel requests and an 8k context (8 workers), because Ollama keeps its full keys and values and 12 x 16k contexts overflow a 40 GB A100; StarCoder2 keeps 12 x 16k | `hpc/scripts/fleet.py`, `hpc/scripts/launch_full.py` | no run had been recorded on rorqual; resubmitted 2026-11-26 |
| 19 | Harness workers equal Ollama's parallel slots for CodeLlama (3) and DeepSeek-Coder-V2 (6). With more workers than slots, queued requests waited behind 4,096-token generations and hit the 900 s read timeout | `hpc/scripts/fleet.py` (`SERVE`) | 30 baseline runs (Free, Critic, Schema) of the two models ended with status `error`; jobs cancelled and resubmitted 2026-11-26, completed runs kept, errored runs redone |
| 20 | Scoring treats a generated method body that contains no code (only comments or whitespace) as invalid generated code, as it already treated unparsable code | `src/autom2m/pywork.py` (`splice_class`) | deployed 2026-11-26; 1 run before it (ClassEval_7, Typed-NC, StarCoder2, seed 1) crashed in scoring with `IndexError`, status `error`, redone on resubmission. Also 6 runs ended with `Connection aborted` when the CodeLlama and DeepSeek jobs were cancelled for fix 19; they are redone |

### Fix 21: client context overrode the server context (CodeLlama, DeepSeek)

`run_matrix.make_llm` sent `num_ctx=16384` on every call, while fixes 17–18 started the Ollama
server at 8k for CodeLlama and DeepSeek. The startup residency check passed at 8k, then the first
call reloaded the model at 16k: CodeLlama (3 slots) spilled 7 of 41 layers and part of its KV cache
to the CPU and decoded at 0.16 tok/s, and DeepSeek (6 slots) decoded at 0.27 tok/s. In 11.5 h each shard
finished only 11–62 runs, and most Free/Critic/Schema runs hit the 900 s read timeout on their first
builder call. The client now takes its context from `AM2M_NUM_CTX` (set by the sbatch from
`NUM_CTX`), so server and client agree and the residency check sees the real configuration. Both
models keep the 16k context used by every other model, with fewer slots: CodeLlama 2, DeepSeek 3.
The 16 jobs were cancelled and resubmitted (48 h). The runs that had already finished are kept, since a
model's outputs do not depend on its slot count, and the timed-out runs are redone.

### Queue move to rorqual (2026-11-27)

The fair-share priority fell to 0.21–0.22 on fir and narval, and narval did not expect the CodeLlama jobs
to start before 2026-11-29. Rorqual (H100 80 GB, priority 0.29) was idle. The 44 pending jobs (CodeLlama,
DeepSeek and StarCoder2 phase 1, the Qwen-7B reruns, and the Qwen-7B/32B Single-Gate) were cancelled and
resubmitted on rorqual, with each shard's partial raw file copied there first so the jobs resume where
they stopped. CodeLlama and DeepSeek use 4 slots × 16k on the 80 GB GPU. Devstral stays on fir, because
rorqual has no copy of that model. `fleet.py merge` keeps one record per (task, condition, seed) across
sites, and a completed record replaces an errored one, so the copied rows are never counted twice.

### Nibi probe (2026-11-28)

Nibi was probed as a fifth cluster. Its GPU fair-share priority was 0.044, and `sbatch --test-only` for
one H100 put a 6 h job at about 22 h, a 24 h job at about 6 days and a 48 h job at about 17.5 days away,
against about 28 h for a 24 h job on rorqual. No jobs were moved. Nibi stays configured in
`hpc/config/clusters.json` and `ssh-session.sh` for later use.

### Fix 22: models replaced and jobs shortened (2026-11-29)

On 2026-11-28 no job longer than 6 h had started on rorqual or fir. `squeue --start` gave no start
time for the 20–24 h jobs. Most GPU nodes were held for higher-priority work (`mixed-`), and the
`ReqNodeNotAvail` reason only named drained nodes. Jobs of 6 h or less (StarCoder2, the Qwen reruns) were
backfilled and completed.

- **Code Llama 13B → Llama 3.1 8B** (weak group, same vendor, grouped-query attention, 128k context).
  **DeepSeek-Coder-V2 16B → Qwen3-Coder 30B-A3B** (strong group, mixture of experts, 3.3B active).
  Fewer than 5% of the two dropped models' runs were usable, because most of them were the 900 s timeouts
  before fix 21. Their rows stay in `hpc/processed/full/raw` but are not part of the study
  (`DROPPED` in `hpc/scripts/launch_full.py`). Gemma2 9B was not chosen because its 8k context is below the
  16k used by every model. Llama 3.1 8B and Qwen3-Coder 30B are served with 16 and 12 parallel 16k
  slots (`SERVE` in `hpc/scripts/fleet.py`).
- **StarCoder2 15B is kept.** It is about 85% complete. A run costs 9–15 min because the completion model
  writes up to the 4,096-token cap, but its 6 h jobs are scheduled.
- **Devstral 24B, Llama 3.1 8B and Qwen3-Coder 30B run as 8 shards of 6 h** (`hpc/shards/*of8.txt`).
  Devstral had no recorded run, so changing its sharding changes nothing. The Qwen-32B ClassEval
  Single-Gate shards (8 h) were resubmitted at 6 h with the same budget (11,151 tokens).
- Cancelled: 16 CodeLlama/DeepSeek and 4 Qwen-32B Single-Gate jobs on rorqual, and 8 Devstral jobs on fir.
  Submitted: 16 Devstral jobs (fir), and 16 Llama 3.1 8B, 16 Qwen3-Coder 30B and 4 Qwen-32B Single-Gate
  jobs (rorqual).
- Qwen3-Coder was pulled into rorqual's model store. The model blob is the same as fir's
  (`sha256:1194192cf2a1…`).

### Fix 23: jobs moved to 40 GB MIG slices (2026-11-29)

After fix 22, none of the 71 jobs of 6 h or less had started in 21 h. At fair-share 0.32 (rorqual) and
0.24 (fir), the number of GPU jobs queued ahead of ours rose from 836 to 848 (rorqual) and from 1,011 to
1,053 (fir) in four hours. A 10-min probe on a 40 GB MIG slice (`nvidia_h100_80gb_hbm3_3g.40gb`) started
within 6 min on rorqual and 1 min on fir, while a full-H100 probe submitted at the same time had not
started. A pilot shard (Llama 3.1 8B, ClassEval 0/8) loaded its model entirely in GPU memory (22.3 GB)
and was on course to finish in 4.7 h.

Every job whose model and contexts fit in 40 GB was resubmitted on a slice with 6 CPUs and 48 GB:
Llama 3.1 8B (8 slots), Qwen3-Coder 30B (6), StarCoder2 15B (8, its remaining 4-shard jobs resume from
their partial files), the Qwen-7B Single-Gate shards (10, same budgets: 8,355 tokens on ClassEval and
1,389 on HumanEval+) and Devstral 24B (6, on fir). The 12 Qwen-32B Single-Gate jobs stay on full H100s,
because the model and four 16k contexts leave too little room in 40 GB. Slices have 3/7 of an H100's
compute, so runs are slower. Outputs depend on the model and its settings, not on the GPU, and the
sbatch still refuses to run unless the whole model is in GPU memory. `fleet.py submit` gained
`--gres`, `--cpus` and `--mem`, and `jobs.jsonl` records the `gres` of each such job.

### Fix 24: Devstral moved from fir MIG slices to rorqual (2026-11-29)

On fir's 40 GB MIG slices (driver 620.70.06), Ollama 0.32.14 needs about 24 s to initialise CUDA on
the slice. That is longer than its GPU-discovery watchdog allows, so it falls back to the CPU. The
first Devstral job (7180363, node fc10713) reported `vram=0` and exited after three attempts (exit code 3)
without recording a run. A debug job on another slice node (fc11005) showed the same timeout. On
rorqual the same step takes about 3 s, and the model loads completely. Devstral 24B was pulled into
rorqual's store (model blob `sha256:b3a2c9a8fef9…`, the same as fir's), and its 16 shards were
resubmitted there on 40 GB slices with 6 slots (31.5 GB in GPU memory). No job runs on fir any more.

### Fix 25: small models moved to narval MIG slices (2026-12-01)

On 2026-12-01 none of the 57 rorqual jobs had an estimated start before 2026-12-03, and the rorqual
40 GB-slice queue held 621 pending jobs for 95 running. Narval's A100 4g.20gb slices had 18 pending for
29 running, and narval keeps its own fair-share (0.24). A probe showed that Ollama detects a narval slice
at once (driver 580.178.04, `MIG 4g.20gb`, CUDA). On fir, keeping the driver initialised with
`nvidia-smi -l` before starting Ollama did not help: its GPU discovery still timed out (see fix 24).

The source files, the sbatch and the model blobs of Llama 3.1 8B, Qwen2.5-Coder 7B and StarCoder2 are
identical on narval and rorqual. Moved to narval `gpu:a100_4g.20gb` (6 CPUs, 32 GB):

- Llama 3.1 8B ClassEval shards 1 and 2 of 8 (12 and 2 runs left after a 6 h timeout), 4 slots. Their
  partial raw files were copied from rorqual first, so the shards resume.
- The 7 remaining Qwen-7B Single-Gate shards, 10 slots, same budgets (8,355 and 1,389 tokens).
- New: Llama 3.1 8B Single-Gate, 8 shards per benchmark, 4 slots. Budgets are the median AutoM2M output
  tokens: 9,991 on ClassEval (296 of 300 AutoM2M runs were complete) and 1,862 on HumanEval+ (492 of 492).

StarCoder2 (slow, 9–15 min per run), Qwen3-Coder 30B and Devstral 24B (too large for 20 GB) stay on
rorqual's 40 GB slices, and the Qwen-32B Single-Gate jobs on full H100s.

Later on 2026-12-01: all 25 narval jobs completed in at most 1.4 h, while the rorqual queue grew (317 of 672
40 GB-slice jobs ahead of ours, against 85 of 529 a day earlier). The 4 remaining StarCoder2 shards
(ClassEval 2–3 and HumanEval+ 2–3 of 4, 519 runs left) were moved to narval `a100_4g.20gb` with 4 slots.
Narval's partial raw files held the same completed runs as rorqual's, so nothing was copied. One Llama
Single-Gate run (ClassEval_28, seed 3) hit the 900 s Ollama read timeout on the slice and is redone by
resubmitting that shard.

### Fix 26: rorqual abandoned, large models moved to nibi (2026-12-01)

Rorqual started no job of ours in two days, and its 40 GB-slice queue held 317 jobs ahead of ours.
The three groups left there need more than narval's 20 GB slices hold: Qwen3-Coder 30B (about 28 GB
with 6 slots), Devstral 24B (31.5 GB with 6 slots) and the Qwen-32B Single-Gate (about 35 GB with
3 slots). Fir's slices cannot run Ollama (fix 24). Restricting Ollama to one CUDA library with
`OLLAMA_LLM_LIBRARY=cuda_v13` or `cuda_v12` did not help: discovery still timed out. A narval full-A100
probe had no start estimate after 30 min. A probe on a nibi H100 3g.40gb slice started after 32 min
(driver 580.196.07, the same family as narval's).

Nibi was set up so that it matches the clusters that produced the earlier runs: the code and the sbatch
were copied from rorqual (same hashes), Ollama 0.32.14 was copied from narval (nibi's own binary is
0.30.6 and is not used), and both venvs were built from rorqual's `pip freeze` and checked to be
identical. The three models were pulled into `/scratch/mbabaei/autom2m/models`, with the same model
blobs as fir and rorqual: Qwen3-Coder `1194192cf2a1`, Devstral `b3a2c9a8fef9`, Qwen-32B `ac3d1ba8aa77`.

All 44 rorqual jobs were cancelled; none had started. 40 were submitted on nibi `3g.40gb` slices (6 CPUs,
48 GB, 6 h): Qwen3-Coder and Devstral as 8 shards per benchmark with 6 slots, and the Qwen-32B
Single-Gate as 4 shards per benchmark with 3 slots and the same budgets (11,151 and 1,710 tokens). The
other 4 were duplicate HumanEval+ Single-Gate jobs, submitted twice by mistake on 2026-11-29, which never
ran. No job remains on rorqual or fir.

### StarCoder2 HumanEval+ shards split (2026-12-01)

On narval's 20 GB slices (4 slots) StarCoder2 finished about 10 HumanEval+ runs per hour per job, so
shards 2 and 3 of 4 (208 and 244 runs left when they started) would have needed 3–4 consecutive 6 h
jobs each. Both jobs were cancelled after about 3 h, losing at most 4 runs each that were still in
progress. The tasks that still had unfinished runs were split into sub-shards, balanced by runs left
(`hpc/shards/humanevalplus_<i>of4s2.txt`: 6 groups, 175 runs; `..._<i>of4s3.txt`: 7 groups, 218 runs). Each
sub-shard's raw file was seeded with a copy of its parent shard's raw file, so completed runs are
skipped. `fleet.py merge` keeps one record per (task, condition, seed), so the seeded copies are not
double-counted. The 13 sub-shards run in parallel on narval `a100_4g.20gb` slices.

### Fix 27 (2026-12-02): StarCoder2 Single-Gate, Qwen3-Coder half-shards

- StarCoder2 phase 1 is complete except ClassEval_98 seed 3 (autom2m, typed_ref, autom2m_base). These runs take about 40 min on an H100 slice and over 1 h on an A100 4g.20gb slice, so the 1 h job timed out. Resubmitted with 3 h (job 11250338). The earlier "missing shards 0 and 1" were only a stale local copy of rorqual's results, now re-fetched.
- StarCoder2 HumanEval+ Single-Gate submitted on narval as 16 shards (`humanevalplus_<i>of16.txt`), budget 48214 (median AutoM2M out_tokens over 492 runs). The ClassEval Single-Gate waits for ClassEval_98 so the median covers all 300 AutoM2M runs.
- Qwen3-Coder phase-1 shards on nibi reach the 6 h limit about half done for ClassEval. Each unfinished shard i/8 is resubmitted as two halves `j/8h<i>` (task files `<bench>_<j>of8h<i>.txt`, odd and even lines of the parent list), with raw files seeded from the parent shard's raw file. The 5 h jobs resume where the parent stopped.
- Correction: the automatic resubmission of the Qwen3-Coder halves failed (nibi submits need `--ollama-bin /scratch/mbabaei/autom2m/ollama/bin/ollama --models-dir /scratch/mbabaei/autom2m/models`), which cost about 2 h. Resubmitted by hand at 03:45 UTC: ClassEval as 16 halves (5 h each), and HumanEval+ shards 0-4, 6 and 7 whole (3 h, 1-120 runs left each). HumanEval+ shard 5 was complete.
- StarCoder2 ClassEval_98 finished (job 11250338), so StarCoder2 phase 1 is complete (2400/2400 ClassEval, 3936/3936 HumanEval+). ClassEval Single-Gate submitted as 16 shards with budget 61803 (median over all 300 AutoM2M runs).

### Fix 28 (2026-12-02): Devstral moved to narval

- Nibi ran none of our jobs for about 20 h: fair-share 0.166 and 181 higher-priority jobs waiting for 3g.40gb slices. Rorqual (596 waiting) and fir (728 waiting) were no better.
- Devstral (no runs yet anywhere) fits a narval A100 4g.20gb slice: same blob b3a2c9a8fef9, fully GPU resident with 2 slots (19.56 GB) or 1 slot (16.88 GB) at num_ctx 16384 (probe jobs 11344174/11344175, tags probe-p2/probe-p1). It now runs on narval as 16 shards per benchmark (`<bench>_<i>of16.txt`), 2 slots, 6 h. Its 16 nibi jobs were cancelled before they ran, so all Devstral runs use the same hardware (A100).
- Nibi keeps Qwen3-Coder (phase 1 remainder) and Qwen2.5-Coder 32B Single-Gate, which need 40 GB slices. A MI300A probe (job 29297059, Ollama ROCm build in `ollama-rocm/`) is still waiting in the queue; the job script now tolerates nodes without nvidia-smi.

### Fix 29 (2026-12-04): Qwen3-Coder stays on nibi, HumanEval+ Single-Gate

- Qwen3-Coder does not fit a narval A100 4g.20gb slice: with 1 slot it needs 20.45 GB (ratio 0.957), with 2 slots 22.07 GB (ratio 0.877). Both probes (11379003, 11379004) stopped at the residency check, so no partly-CPU runs were produced. Qwen3-Coder stays on nibi 3g.40gb slices.
- Nibi ran Qwen3-Coder's HumanEval+ remainder: 3936/3936. Single-Gate submitted as 8 shards of 2 h, budget 4148 (median AutoM2M out_tokens over 492 runs). ClassEval stands at 1242/2400; its 16 half-shards (`j/8h<i>`) still wait on nibi.
- Devstral on narval: HumanEval+ 3901/3936, ClassEval 1897/2400. The narval resubmit watcher died on an unhandled ssh timeout while the session was expired; three orphaned shards (3, 4, 6 of 16, 1-8 runs left) were resubmitted with 2 h and the watcher restarted with timeouts handled.

### Fix 30 (2026-12-04): checker rejects feature names of the form `__x__`

- One Llama 3.1 8B run (ClassEval_44, autom2m, seed 3) ended with status error. The admitted team declared a feature named `__init__`; the compiled pyecore class then breaks (`TypeError: 'NoneType' object is not callable`). Reproduced in isolation: `__init__`, `__eq__`, `__hash__`, `__repr__` and `__class__` fail as feature names, `eClass`, `_init`, `init__` and Python keywords work.
- W1 now rejects any attribute or reference whose name starts and ends with `__`, with the hint to rename it (`src/autom2m/checker.py`, test `test_dunder_feature_names_rejected`). Only teams that would crash at run time are affected, so completed runs stay valid. Deployed to narval and nibi; all later jobs use it.
- The Llama run was rerun alone on narval (job 11516775, task file `classeval_0of1c44.txt`, raw file `classeval__llama3.1_8b__sh0of1c44.jsonl`); `fleet.py merge` keeps the completed record over the errored one.
- Rerun result: completed and admitted at the first round (test pass rate 0.43), so Llama 3.1 8B is complete.

### Fix 31 (2026-12-05): runs that finish after a job is killed are no longer recorded

- At a job's time limit, Slurm sends SIGTERM and the batch trap stops Ollama. The runner kept collecting the runs that were still in flight. Their LLM calls failed, and the baselines map every `LLMError` to `status="budget"`, so these runs were written as finished outcomes (`budget`, and `not_admitted` / `failed` / `compile_error` for the typed conditions) and never rerun. Example: Qwen-32B Single-Gate ClassEval_84 seed 3, 1 call, 1 output token, written one second after the kill of job 29231935.
- Found by scanning every job log for result lines written after Slurm's `CANCELLED ... DUE TO TIME LIMIT` line. In the study models: 31 non-error records (Devstral 6, StarCoder2 14, Qwen3-Coder 9, Qwen-32B 1, Llama 3.1 8B 2). Each matched one stored record; all 31 were removed (backups `*.bak-fix31` on narval, nibi and rorqual). Post-kill records of the dropped models were left as they are.
- `evaluation/run_matrix.py` now catches SIGTERM and stops writing, and before writing a non-error run checks that Ollama still answers; a run that fails either check is dropped, so the next job of its shard runs it again (tests in `tests/test_run_matrix_shutdown.py`). Deployed to narval and nibi.
- Reruns: Devstral via the narval watcher and its queued shards; StarCoder2 Single-Gate shards 1, 2, 4, 8, 11 of 16 (11558872, 11558912, 11558934, 11558953, 11558973) and its phase-1 runs alone (`humanevalplus_0of1fx31{a,b,c}.txt`, 11559038-11559040; the whole-shard resubmits 11558996 and 11559002 were cancelled because shards 2/4 and 3/4 had been completed under a different sharding and would have repeated 397 runs); Llama (`classeval_0of1fx31.txt`, 11559005); Qwen-32B Single-Gate shard 0/4 with its 5 unfinished runs (29556576); Qwen3-Coder HumanEval+ shard 1/8 (29556577). The 7 Qwen3-Coder ClassEval runs are resubmitted on their original `j/8` shards once the pending half-shards have finished.
- Fix 31 reruns landed: StarCoder2 (13 runs) and Llama (2 runs) are complete again. The narval watcher drops a shard once it is complete, so it did not see the runs removed from Devstral ClassEval shards 0, 4 and 15; these were resubmitted by hand (11583516, 11583521, 11583522, 1 h each).

### Fix 32 (2026-12-05): longer Ollama load timeout

- Qwen-32B HumanEval+ Single-Gate shard 1/4 (job 29231998, node g30) never started: Ollama's load of the 19 GB model timed out at 10 min three times (`timed out waiting for llama-server to start`), so the residency check stopped the job (exit 3). The same model loaded on the other nibi nodes; the slow part is reading the model from /scratch on that node.
- `OLLAMA_LOAD_TIMEOUT` raised from 10 to 25 min in `hpc/slurm/am2m_matrix.sbatch`. This only gives a slow node more time and does not change any run. Deployed to narval and nibi; the shard was resubmitted (29586567, 2 h).
