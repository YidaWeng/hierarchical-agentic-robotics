# Hierarchical Agentic Robotics

A minimal, reproducible pattern for **hierarchical robot control**: a high-level planner decomposes a language instruction into skill calls, and specialist low-level policies execute them.

Four self-contained notebooks:

- **Phase 1** — a single-object pick-and-place task. Both the hierarchy and a flat behavior-cloning baseline saturate, so the honest result is a tie.
- **Phase 2** — a three-block, three-bin compositional task. The hierarchy generalizes to **unseen object-goal combinations**; a much stronger flat baseline masters the seen combinations but collapses on the unseen ones.
- **Phase 3** — two-step sequential instructions. The hierarchy executes **unseen sequences** of reach/move subtasks; the flat baselines are trained only on matching-bin sequences and fail on the mismatched ones.
- **Phase 4** — horizon scaling. The hierarchy stays stable from two to three steps, while the flat baselines still fail on unseen sequences at both horizons.

![Compositional generalization](results/phase2/seen_vs_unseen.png)

## What this demonstrates

- A clean **planner → skill → policy** interface.
- Specialized `reach_object` and `move_to_goal` skills that are target-conditioned, not task-specific.
- A rule-based planner with color-synonym grounding, plus a tool-calling planner interface and a deterministic fallback.
- A sequential executor that runs an ordered plan of `reach_object` / `move_to_goal` calls.
- Horizon scaling: the same skills and planner handle two- and three-step instructions.
- Matched-budget and deliberately stronger flat behavior-cloning baselines.
- Held-out evaluation with Wilson 95% confidence intervals.
- Trajectory plots, completion-depth analysis, BC loss curves, and machine-readable CSV metrics.

All four notebooks are self-contained and run on CPU. This is a starting point and a pattern demonstration, not a benchmark result.

## Results

### Phase 1: single-object task (saturated)

Executed on CPU with PyTorch 2.15.0, 200 held-out episodes with paired seeds. Evaluation seeds are disjoint from training seeds.

| Method | Success | 95% CI | Mean steps | Transitions | Params | Demos |
|---|---:|---:|---:|---:|---:|---:|
| Hierarchical | **99.5%** | 97.2–99.9% | 7.79 | 2,239 | 5,044 | 600 |
| Flat BC | **100.0%** | 98.1–100.0% | 7.69 | 4,526 | 4,802 | 600 |
| Reach-only (diagnostic) | 0.5% | 0.1–2.8% | 49.78 | 882 | 2,522 | 300 |

**Interpretation.** This task is intentionally easy, so both methods saturate. The hierarchical agent matches the flat baseline within confidence intervals. The reach-only diagnostic confirms that the skills are genuinely specialized: it grasps the object but essentially never places it. The interesting question is compositional generalization, which Phase 2 tests.

![Phase 1 success rates](results/hier_vs_flat.png)

### Phase 2: compositional task

Three blocks and three bins. The flat baselines are trained only on the diagonal combinations `(red, red)`, `(blue, blue)`, `(green, green)`. Evaluation covers those three seen combinations and the six unseen off-diagonal combinations. Each method is evaluated on 150 seen and 300 unseen episodes, using paired seeds `5000–5049` that are disjoint from training.

| Method | Seen | Unseen | Params | Demos | Transitions |
|---|---:|---:|---:|---:|---:|
| Hierarchical | **100.0%** (97.5–100) | **100.0%** (98.7–100) | 4,864 | 600 | 2,346 |
| Flat matched (instruction) | 56.0% (48.0–63.7) | 0.0% (0.0–1.3) | 6,018 | 600 | 4,649 |
| Flat matched (factorized) | 60.7% (52.7–68.1) | 0.7% (0.2–2.4) | 5,826 | 600 | 4,649 |
| Flat strong (instruction) | **100.0%** (97.5–100) | 0.0% (0.0–1.3) | 139,010 | 2,000 | 15,666 |
| Flat strong (factorized) | **100.0%** (97.5–100) | 0.0% (0.0–1.3) | 138,242 | 2,000 | 15,666 |

**Interpretation.** A flat policy with a matched demonstration budget underfits this task and is weak even on seen combinations. A deliberately stronger flat policy — 3.3× the demonstrations and 28× the parameters — masters the seen combinations but still collapses on unseen ones. That rules out the simple explanation that the flat baseline just needed more data or capacity. The factorized encoding does not rescue it either: seeing object and goal as separate one-hots is not enough when training only ever pairs them diagonally.

The hierarchy reaches the same success rate on unseen combinations as on seen ones because grounding is factored into the planner and the skills are target-conditioned. This is evidence for the **pattern**, not a benchmark victory. The unseen combinations are novel to the flat policy, but the hierarchy's skills were trained on every individual object and goal. The result says that factoring grounding from control makes compositional generalization straightforward in this environment. It does not say hierarchy always wins.

![Unseen trajectories](results/phase2/unseen_trajectories.png)

### Phase 3: sequential multi-step instructions

Two-step instructions such as *"put the red block in the blue bin, then put the green block in the red bin."* Seen sequences are the six matching-bin pairs (each block goes to its own bin); unseen sequences are the 48 remaining two-step sequences, each with at least one mismatched bin. Flat baselines are trained only on the seen sequences. Each sequence is evaluated on 50 held-out layouts (seeds `5000–5049`), disjoint from every training seed, for 300 seen and 2,400 unseen episodes.

| Method | Seen | Unseen | Params | Demos | Transitions |
|---|---:|---:|---:|---:|---:|
| Hierarchical | **99.7%** (98.1–99.9) | **99.8%** (99.5–99.9) | 4,864 | 600 | 2,581 |
| Flat matched | 8.3% (5.7–12.0) | 0.0% (0.0–0.2) | 6,274 | 600 | 9,913 |
| Flat strong | **100.0%** (98.7–100) | 0.1% (0.02–0.3) | 140,034 | 4,000 | 66,735 |

**Interpretation.** The stronger flat policy masters the seen sequences but still collapses on unseen ones: 2 successes out of 2,400 unseen episodes. That baseline gets 6.7× the demonstrations and 28.8× the parameters of the hierarchy, so the failure is not a simple underfitting story. The hierarchy reaches essentially the same success rate on unseen sequences as on seen ones; its small seen/unseen difference (1 failure in 300 vs 5 in 2,400) is not meaningful. As in Phase 2, this is evidence for the **pattern**, not a benchmark victory: the skills were trained on every individual block and bin, so the planner only has to choose targets. The hard parts of real long-horizon manipulation — perception, contact, recovery, and longer horizons — are not modeled here.

![Sequential seen vs unseen](results/phase3/seen_vs_unseen_sequences.png)

![Unseen sequence trajectories](results/phase3/unseen_sequence_trajectories.png)

### Phase 4: horizon scaling (two steps vs three)

Phase 3 asked whether the hierarchy can execute unseen sequences. Phase 4 asks whether that result survives a longer horizon. The task is the same three-block, three-bin environment, but instructions now have **two or three subtasks**. A three-step sequence uses all three blocks, so it is the longest horizon available without adding colors. Seen sequences send every block to its matching bin; unseen sequences have at least one mismatched bin. The flat baselines are trained on seen sequences of both lengths, with a padded observation so one policy handles either horizon. Each sequence is evaluated on 50 held-out layouts (seeds `5000–5049`), disjoint from every training seed.

| Horizon | Method | Seen | Unseen | Params | Demos |
|---|---:|---:|---:|---:|---:|
| 2-step | Hierarchical | **99.7%** (98.1–99.9) | **99.8%** (99.5–99.9) | 4,864 | 600 |
| 2-step | Flat matched | 6.0% (3.8–9.3) | 0.0% (0.0–0.2) | 6,658 | 600 |
| 2-step | Flat strong | **100.0%** (98.7–100) | 0.04% (0.01–0.24) | 141,570 | 6,000 |
| 3-step | Hierarchical | **99.3%** (97.6–99.8) | **99.6%** (99.4–99.7) | 4,864 | 600 |
| 3-step | Flat matched | 0.7% (0.2–2.4) | 0.0% (0.0–0.05) | 6,658 | 600 |
| 3-step | Flat strong | **99.7%** (98.1–99.9) | 0.1% (0.06–0.22) | 141,570 | 6,000 |

**Interpretation.** The hierarchy is stable across horizons: seen success moves from 99.7% to 99.3%, and unseen success from 99.8% to 99.6%, which is a handful of episodes and not meaningful. The strong flat baseline masters the seen sequences at both horizons but still collapses on the unseen ones: 1 success in 2,400 unseen 2-step episodes and 9 in 7,800 unseen 3-step episodes. That rules out the explanation that the flat baseline simply needed more demonstrations or capacity. The matched-budget baseline underfits, especially at three steps, because its 600 demonstrations are split across twelve sequences. The completion-depth plot shows where the flat policies stop: on unseen 3-step episodes, the strong flat policy completes at least one subtask in 28% of episodes and at least two in 7%, but never all three; the hierarchy completes all three in 99.6%.

As in the earlier phases, this is evidence for the **pattern**, not a benchmark victory. The skills were trained on every individual block and bin, so the planner only has to choose targets. Three steps is still a short horizon, and the environment remains a 2D abstraction.

![Horizon scaling](results/phase4/horizon_seen_vs_unseen.png)

![Completion depth](results/phase4/completion_depth.png)

## How it works

1. **Environment** — a 2D pick-and-place abstraction. Phase 2 has three blocks and three bins; Phase 3 adds two-step sequences; Phase 4 scales the same setup to three steps. The grasp is targeted and automatic.
2. **Skills** — small MLPs trained by behavior cloning on scripted experts:
   - `reach_object`: move to the target block and grasp.
   - `move_to_goal`: with the block held, move to the target bin.
   The skills receive the target position, not the language instruction.
3. **Planner** — maps an instruction such as “put the red block in the blue bin” to skill calls with target colors. For Phases 3 and 4 it emits an ordered list of `reach_object` / `move_to_goal` pairs. It includes a small synonym lexicon (`crimson`/`scarlet` → red, `azure`/`cobalt` → blue, `emerald`/`lime` → green). An `LLMPlanner` interface validates tool-call-shaped plans and falls back to the rule-based planner on invalid output.
4. **Executor** — validates skill preconditions, runs each skill in plan order, and records a trajectory.
5. **Evaluation** — held-out episodes with paired seeds and Wilson confidence intervals.

## Quickstart

Open any notebook in Jupyter and run all cells. CPU is sufficient. Phase 1 runs in seconds; Phase 2 takes a few minutes; Phase 3 trains a 4,000-demo baseline; Phase 4 trains a 6,000-demo baseline and evaluates both horizons, so it takes the longest.

- `hierarchical_agentic_robotics.ipynb`
- `02_compositional_agentic_robotics.ipynb`
- `03_sequential_agentic_robotics.ipynb`
- `04_horizon_scaling_agentic_robotics.ipynb`

Or execute from the command line:

```bash
uv venv
uv pip install numpy matplotlib torch --index-url https://download.pytorch.org/whl/cpu
uv pip install jupyter nbclient

uv run jupyter nbconvert --to notebook --execute --inplace \
  hierarchical_agentic_robotics.ipynb
uv run jupyter nbconvert --to notebook --execute --inplace \
  02_compositional_agentic_robotics.ipynb
uv run jupyter nbconvert --to notebook --execute --inplace \
  03_sequential_agentic_robotics.ipynb
uv run jupyter nbconvert --to notebook --execute --inplace \
  04_horizon_scaling_agentic_robotics.ipynb
```

Phase 1 writes `results/metrics.csv`, `results/hier_vs_flat.png`, `results/trajectories.png`, and `results/bc_loss.png`.

Phase 2 writes `results/phase2/compositional_metrics.csv`, `results/phase2/seen_vs_unseen.png`, `results/phase2/unseen_trajectories.png`, and `results/phase2/bc_losses.png`.

Phase 3 writes `results/phase3/sequential_metrics.csv`, `results/phase3/seen_vs_unseen_sequences.png`, `results/phase3/unseen_sequence_trajectories.png`, and `results/phase3/bc_losses.png`.

Phase 4 writes `results/phase4/horizon_metrics.csv`, `results/phase4/horizon_seen_vs_unseen.png`, `results/phase4/completion_depth.png`, `results/phase4/horizon_trajectories.png`, and `results/phase4/bc_losses.png`.

## Repository layout

```text
.
├── hierarchical_agentic_robotics.ipynb        # Phase 1 (executed)
├── 02_compositional_agentic_robotics.ipynb    # Phase 2 (executed)
├── 03_sequential_agentic_robotics.ipynb       # Phase 3 (executed)
├── 04_horizon_scaling_agentic_robotics.ipynb  # Phase 4 (executed)
├── results/
│   ├── metrics.csv
│   ├── hier_vs_flat.png
│   ├── trajectories.png
│   ├── bc_loss.png
│   ├── phase2/
│   │   ├── compositional_metrics.csv
│   │   ├── seen_vs_unseen.png
│   │   ├── unseen_trajectories.png
│   │   └── bc_losses.png
│   ├── phase3/
│   │   ├── sequential_metrics.csv
│   │   ├── seen_vs_unseen_sequences.png
│   │   ├── unseen_sequence_trajectories.png
│   │   └── bc_losses.png
│   └── phase4/
│       ├── horizon_metrics.csv
│       ├── horizon_seen_vs_unseen.png
│       ├── completion_depth.png
│       ├── horizon_trajectories.png
│       └── bc_losses.png
├── kaggle/
│   ├── kernel-metadata.json
│   ├── phase2-kernel-metadata.json
│   ├── phase3-kernel-metadata.json
│   └── phase4-kernel-metadata.json
├── scripts/
│   └── publish_kaggle.sh
├── pyproject.toml
├── LICENSE
└── README.md
```

## Roadmap

1. **Real LLM planner.** Replace the mock client with a real tool-calling model, evaluate grounding on paraphrases, and keep the schema validation and deterministic fallback.
2. **Real low-level policy.** Train ACT on `lerobot/pusht` with a Kaggle T4, evaluate it, and wrap the checkpoint in the same `Policy` interface. SmolVLA LoRA is a later, 24 GB+ GPU step.
3. **Harder environments.** Add more colors and longer horizons, then distractor objects and static obstacles, and finally move to MuJoCo / LIBERO.

## Limitations

- 2D point-mass abstraction with an automatic grasp; no vision, gripper, or collision avoidance.
- Synthetic scripted experts, not human demonstrations.
- Three blocks and three bins; two- and three-step sequences (three steps is the maximum with three colors); small MLPs; a single training seed per method.
- No explicit error recovery: if a skill misses, the episode continues from wherever the end-effector ended up.
- The strong flat baseline gets more demonstrations and parameters than the hierarchy. The comparison is deliberately conservative for the hierarchy, but it is not a compute-matched benchmark.
- The environment exposes object and bin positions directly. Real perception would make grounding harder.
- The planner grounding check exercises the rule-based planner and a deterministic mock client; it is not a measurement of a real LLM's accuracy.

## License

MIT — see [LICENSE](LICENSE).
