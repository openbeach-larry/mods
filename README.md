# Community Mods

An unofficial community mod catalog for [OpenBeach](https://github.com/h4570/openbeach). It is **not** run, reviewed or endorsed by
the OpenBeach project. Anyone can propose a mod with a pull request; maintainers review it, and every merge to `main`
checks, packages and signs the catalog and publishes it here:

```text
https://openbeach-larry.github.io/mods/catalog.json
```

## Using it

In OpenBeach open **Mods → Catalogs → Add catalog**, paste the address above and confirm. The game pins the catalog's
signing key on first use:

```text
06a123bc3a0f9683d8b54f927973fbd0c61c71f11770554af8be675f07f6ea3c
```

If the game ever warns that this key changed, do not accept it unless this repository announced the change.

## Adding a mod

Read [CONTRIBUTING.md](CONTRIBUTING.md), then open a pull request that adds `mods/<your_mod_id>/`. The catalog workflow
checks and packages the catalog and runs the engine check on mods that support L0. The maintainer reviews the test results
for the packs a mod requires.

## Layout

| Path | What it is |
|---|---|
| `mods/` | One directory per mod, named after its `id`, with `mod.json` directly inside. |
| `.github/workflows/catalog.yml` | Checks, packages, signs and publishes the catalog. |

The repository's own files (workflow, documents) are under the [MIT license](LICENSE). Each mod carries its own license
in its `mod.json`.
