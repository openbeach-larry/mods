# Contributing a mod

How to write a mod: the [OpenBeach modding docs](https://github.com/h4570/openbeach/tree/main/docs/modding).

## Rules

1. **Your own work only.** No graphics, music, sound, video, texts, maps or scenario data from the original Beach Life
   game or from any other game, and nothing extracted or converted from them. Mods that need original data must take it
   from the player's own converted copy at run time, never ship it.
2. **A license** in `mod.json` (`"license"`, an SPDX identifier such as `MIT` or `CC-BY-4.0`) that lets the catalog
   redistribute the mod.
3. **One directory per mod:** `mods/<id>/` with `mod.json` directly inside, the directory name equal to the `id`
   (lowercase letters, digits, `_`, `-`). Pick an id that is unlikely to clash with others, for example with your name as
   a prefix.
4. **List and test the supported packs.** The catalog workflow checks mods that list `l0` against the free pack. For a
   mod that uses the converted `base` pack, run the engine check and play the mod on an imported copy. Include the result
   in the pull request.
5. **No hidden behavior:** no network access, no obfuscated scripts, nothing the description does not mention.
6. **Updates:** raise `mod_version` in `mod.json`. The catalog lists one version per mod.

## Pull request

Before you open it, run the engine's check on your machine:

```text
OpenBeach --check-mods mods/<id>
```

The pull request says what the mod does and how you tested it. A maintainer reviews the files, the `catalog` check must
pass, and the maintainers merge. A mod that breaks the rules above can be removed from the catalog at any time.
