# Hierarchical Agentic Robotics

A minimal, reproducible pattern for **hierarchical robot control**: a high-level planner decomposes a language instruction into skill calls, and specialist low-level policies execute them.

![Example trajectories](results/trajectories.png)

## What this demonstrates

- A clean **planner → skill → policy** interface.
- Two behavior-cloned specialists: `reach_object` and `move_to_goal`.
- A flat behavior-cloning baseline trained on the full task.
- 200 held-out episodes with Wilson 95% confidence intervals.
- Trajectory plots, BC loss curves, and a machine-readable `results/metrics.csv`.

The notebook is self-contained and runs on CPU. It is designed as a starting point, not a benchmark result.

## Results

Executed on CPU with PyTorch 2.15.0, 200 held-out episodes with paired seeds. Evaluation seeds 5000–5199 are disjoint from the training seeds.

| Method | Success | 95% CI | Mean steps | Transitions | Params | Demos |
|---|---:|---:|---:|---:|---:|---:|
| Hierarchical | **99.5%** | 97.2–99.9% | 7.79 | 2,239 | 5,044 | 600 |
| Flat BC | **100.0%** | 98.1–100.0% | 7.69 | 4,526 | 4,802 | 600 |
| Reach-only (diagnostic) | 0.5% | 0.1–2.8% | 49.78 | 882 | 2,522 | 300 |

**Interpretation.** This task is intentionally easy, so both methods saturate. The hierarchical agent matches the flat baseline within confidence intervals while the flat baseline sees about twice as many environment transitions (full-task episodes are longer) with a similar parameter count. The reach-only diagnostic confirms that the skills are genuinely specialized: it grasps the object but essentially never places it (0.5% success). The interesting test is compositional generalization, not this single-object task.

![Success rates](results/hier_vs_flat.png)

## What this is — and is not

**This is:**
- A small, inspectable implementation of the hierarchical control pattern.
- A fair-ish toy comparison with matched demonstration counts and roughly matched parameters.
- A scaffold for swapping in an LLM planner or a real learned policy.

**This is not:**
- A real robot, a perception system, or a benchmark.
- Evidence that hierarchy beats flat control on this task. It does not; the task is saturated.
- An LLM planner yet. The planner is rule-based, but the interface is designed for replacement.

## How it works

1. **Environment** — a 2D pick-and-place abstraction. The grasp is automatic when the end-effector is close enough.
2. **Skills** — small MLPs trained by behavior cloning on scripted experts:
   - `reach_object`: move to the object and grasp.
   - `move_to_goal`: with the object held, move to the goal.
3. **Planner** — parses the instruction and checks the current state. If the instruction asks to place but the robot is not holding anything, it prepends `reach_object`.
4. **Executor** — validates skill preconditions, runs the policy, and records a trace.
5. **Evaluation** — 200 paired held-out episodes with confidence intervals.

The flat baseline is trained on 600 full-task demonstrations. The hierarchy uses 300 reach + 300 move demonstrations. The flat policy sees more transitions because full-task episodes are longer, which makes the comparison conservative for the hierarchy.

## Quickstart

### Run it

Open `hierarchical_agentic_robotics.ipynb` in Jupyter and run all cells. CPU is sufficient.

Or execute it from the command line:

```bash
uv venv
uv pip install numpy matplotlib torch --index-url https://download.pytorch.org/whl/cpu
uv pip install jupyter nbclient

uv run jupyter nbconvert --to notebook --execute --inplace \
  hierarchical_agentic_robotics.ipynb
```

The notebook writes `results/metrics.csv`, `results/hier_vs_flat.png`, `results/trajectories.png`, and `results/bc_loss.png`.

## Repository layout

```text
.
├── hierarchical_agentic_robotics.ipynb   # self-contained notebook (executed)
├── results/
│   ├── metrics.csv
│   ├── hier_vs_flat.png
│   ├── trajectories.png
│   └── bc_loss.png
├── kaggle/
│   └── kernel-metadata.json
├── scripts/
│   └── publish_kaggle.sh
├── pyproject.toml
├── LICENSE
└── README.md
```

## Roadmap

1. **Make it genuinely agentic.** A multi-object, language-conditioned task with seen/unseen combinations; an LLM planner with tool calling, schema validation, and a deterministic fallback.
2. **Use a real low-level policy.** Train ACT on `lerobot/pusht` with a Kaggle T4, evaluate it, and wrap the checkpoint in the same `Policy` interface. SmolVLA LoRA is a later, 24 GB+ GPU step.
3. **Scale the environment.** Move to MuJoCo / LIBERO and, eventually, a real robot.

## Limitations

- 2D point-mass abstraction with an automatic grasp; no vision or gripper.
- Synthetic scripted experts, not human demonstrations.
- One object and one goal; no compositional train/test split.
- Small MLPs; single training seed; 200 evaluation episodes.
- The hierarchical-vs-flat difference is not statistically meaningful here.

## License

MIT — see [LICENSE](LICENSE).
