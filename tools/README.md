# Tools

| Folder | Files | Run with |
|---|---|---|
| [`generate/`](#generate) | `01_generate_themes_json.py` … `10_generate_wcag_report.js` | `./tools/generate-run_local.sh`, or CI (`generate-on-push.yml`, `generate-manual.yml`) |
| [`validate/`](#validate) | `validate_colors.py`, `validate_theme_format.py`, `validate_pr.py` | CI (`validate-on-pr.yml`), or `task validate` locally |
| [`lib/`](#lib) | `theme_common.py` | imported, not run directly |
| [`legacy/`](#legacy) | `fortmat.py`, `generate.sh` | not run by anything |
| [`git-hooks/`](#git-hooks) | `pre-commit` | `git commit`, once enabled |

## `generate/`

Run in this order — the number prefix is the order:

| # | File | Reads | Writes |
|---|---|---|---|
| 1 | `01_generate_themes_json.py` | `themes/*.yml` | `data/themes.json`, `data/themes-min.json` |
| 2 | `02_split_themes_json.py` | `data/themes.json` | `data/json/<theme>.json` |
| 3 | `03_split_themes_txt.py` | `data/themes.json` | `data/txt/<theme>.txt` |
| 4 | `04_generate_themes_csv.py` | `data/themes.json` | `data/themes.csv` |
| 5 | `05_generate_themes_yaml.py` | `data/themes.json` | `data/themes.yaml` |
| 6 | `06_split_themes_yaml.py` | `data/themes.json` | `data/yaml/<theme>.yaml` |
| 7 | `07_generate_install_scripts.py` | `themes/*.yml` | `installs/<theme>.sh` |
| 8 | `08_update_gogh_sh_theme_list.py` | `data/themes.json` | `THEMES` array in `gogh.sh` |
| 9 | `09_write_run_timestamp.py` | — | `tools/run.txt` |
| 10 | `10_generate_wcag_report.js` | `data/themes.json` | `data/wcag.json`, `data/wcag-min.json` |

Run one script: `python tools/generate/01_generate_themes_json.py` (steps 1-9), `deno run --allow-all tools/generate/10_generate_wcag_report.js` (step 10).

Run all 10 locally: `./tools/generate-run_local.sh` (uses `uv run --with-requirements requirements.txt`, no venv to set up).

Run by CI: `.github/workflows/generate-on-push.yml` (push to `master`), `.github/workflows/generate-manual.yml` (`workflow_dispatch`).

## `validate/`

| File | Checks | Scope |
|---|---|---|
| `validate_colors.py` | every theme's hex color values are uppercase | all of `themes/*.yml` |
| `validate_theme_format.py` | filename matches `name:` (blocking); `name:` has no underscores (blocking); `variant:` is exactly `dark`/`light`/empty (blocking); the name doesn't collide with an existing theme's `gogh.sh`/`installs/`/`data/` file names (blocking); foreground/background contrast ≥ 2.5:1 (**recommended**, doesn't fail the check) | only themes newly *added* vs. a base ref, or all of `themes/*.yml` with no argument |
| `validate_pr.py` | a theme PR (title `theme:` or any change under `themes/`) has a `theme:` title and only touches `themes/`; any other PR leaves generated output alone (`data/`, `installs/`, `tools/run.txt`, the THEMES array in `gogh.sh`) | the files passed in (a changed-files list), plus `gogh.sh` vs. a base ref when given |
| `validate_readme_links.py` | `README.md`'s links to the apply functions (`apply-colors.sh#L<n>`) point at the line where each function is defined; `--fix` updates them | `README.md` |

Run one script: `python tools/validate/validate_colors.py`, `python tools/validate/validate_theme_format.py [base-ref]`, `python tools/validate/validate_pr.py <changed-files-list-path> [base-ref]`, `python tools/validate/validate_readme_links.py [--fix]`.

`validate_theme_format.py` deliberately doesn't enforce Title Case or any other casing style: Gogh accepts theme names as given by their original author/repo (e.g. mbadolato/iTerm2-Color-Schemes), and plenty of legitimate ones aren't Title Case (`iTerm2 Default`, `0x96f`, `branch`...). Underscores are the one thing it does reject, since a space or hyphen reads better and no real source repo's names need one.

Contrast is a recommendation, not a gate: it's a judgment call, not a hard fact like a filename mismatch, so a low ratio is reported but the check still exits 0 if that's the only issue.

Scoped to newly *added* theme files only (`git diff --diff-filter=A` against `base-ref`) -- not modified ones, and not the whole corpus: a pre-existing issue on a theme nobody is touching should never block an unrelated PR, and editing an existing theme for an unrelated reason shouldn't force fixing its old name/contrast either. CI passes the PR's base SHA; `task validate`/`task validate:format` pass `BASE` (default `origin/master`). Run with no argument for a full-repo audit.

Run by CI: `.github/workflows/validate-on-pr.yml`. Run them all locally: `task validate` (see [`CONTRIBUTING.md`](../docs/CONTRIBUTING.md)).

## `preview/`

`render_pr_preview.py` draws every theme a PR adds, changes, renames or removes as a sample terminal session (the same one the gogh-pr-preview web app shows) and writes the PR comment that embeds the pictures: one PNG per theme, a before/after pair when a change alters colors, the palette as hex codes, the variant and the foreground/background contrast. It only previews; the checks stay in `validate/`.

```sh
pip install pillow   # plus requirements.txt
python tools/preview/render_pr_preview.py origin/master my-branch \
  --out /tmp/preview --image-url-base https://example.com/previews
# -> /tmp/preview/images/*.png, /tmp/preview/comment.md, /tmp/preview/summary.json
```

The diff starts at the merge base of the two refs, like GitHub's "Files changed" tab. Theme files are read with `git cat-file` and `yaml.safe_load`, never checked out or run, which is what lets CI use it from the base branch on PRs from forks. Names are escaped before they go into the comment (no mentions, links or HTML from a theme name), files over 64 KB are skipped and at most 40 themes get pictures. Needs DejaVu Sans Mono (`fonts-dejavu-core`).

Run by CI: `.github/workflows/preview-on-pr.yml` (`pull_request_target`, so it can comment on fork PRs). It pushes the PNGs to the orphan branch `pr-previews` (`pr-<N>/<head sha>/`), then creates or edits one comment per PR, found by the `<!-- gogh-theme-preview -->` marker. Set the repository variable `THEME_PREVIEW_APP_URL` to add a link to the interactive web app. To (re)render any PR by hand, run the workflow from the Actions tab with its number (`workflow_dispatch`, optional `note` shown at the top of the comment).

## `lib/`

- `theme_common.py` — imported by `generate/` and `validate/`: `hash_palette`/`hash_background` (color hashing), `build_ordered_theme` (canonical field order), `slugify_theme_name`/`installer_slug`/`unique_path` (theme name → filename; `installer_slug` names both `installs/` and gogh.sh's THEMES entries; `theme_file_slugs` for all of them at once), `contrast_ratio` (WCAG contrast between two hex colors).

## `legacy/`

- `fortmat.py` — old-format YAML theme converter.
- `generate.sh` — old shell-based generator, pre-dates the Python/JS pipeline.

## `git-hooks/`

- `pre-commit` — blocks `git commit` if the commit touches `data/`, `installs/`, `gogh.sh`, or `tools/run.txt`.

Enable once per clone:

```bash
git config core.hooksPath tools/git-hooks
```

## Other files

- `run.txt` — output of `09_write_run_timestamp.py`, not a script.
