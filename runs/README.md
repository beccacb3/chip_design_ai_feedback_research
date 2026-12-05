# Experiment Runs

Run output directories mirror the subfolder structure of [`configs/experiments/`](../configs/experiments/):

| Subfolder | Contents |
| :--- | :--- |
| `single_file/` | Non-per-requirement (single-file testbench) E1–E4 runs (`e1_monolithic*` through `e4_functional_coverage*`) and overnight logs. |
| `per_requirement/` | Modular per-requirement-group E2–E4 runs (`e2/e3/e4_per_req_fixme30_deepseek`) and run logs. |
| `r3_cross_model/` | R3 cross-model FixMe-30 E4 runs (`gpt-4o-mini`, `deepseek-v4-pro`, etc.). |
| `pilots/` | 3-design pilot and head-to-head A/B runs (`pilot_e4_*`, `ab_pilot_*`, `ab_clean3_*`). |
| `smoke/` | 1-design smoke runs (`smoke_e4_per_req_deepseek`). |
| `exploratory_e5/` | Optional E5 black-box mutation feedback pilots and diagnostic case studies (when run locally). |
| `reference_validation/` | Validation results for all 30 `golden/tb/` reference testbenches. |

When running new experiments via `python3 -m framework.control_loop configs/experiments/<group>/<config>.yaml`, outputs are automatically written to `runs/<group>/<experiment_name>/<timestamp>_<git_sha>/`.

`make report` (`python3 -m evaluation.report runs/`) recursively scans all subfolders for experiment `summary.json` files.
