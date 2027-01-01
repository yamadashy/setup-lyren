# setup-lyren

A GitHub Action that puts `lyr`, the command of the language [Lyren](https://github.com/lyren-lang/lyren), on `PATH`.

This is a personal project and not part of Lyren.

## Usage

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: yamadashy/setup-lyren@<commit>
    with:
      version: nightly-2026-12-31.244
  - run: lyr test
```

`version` can also be a full commit ID of Lyren. The same commit works on Linux and macOS:

```yaml
jobs:
  test:
    strategy:
      matrix:
        os: [ubuntu-24.04, macos-15]
    runs-on: ${{ matrix.os }}
    steps:
      - uses: actions/checkout@v7
      - uses: yamadashy/setup-lyren@<commit>
        with:
          version: f77d4f5e14caac7ca4b54f7575b47b1267affd494c3089a07c9d167af5bb1850
      - run: lyr test
```

## Inputs

| Name | Required | Description |
| --- | --- | --- |
| `version` | yes | A tag `nightly-YYYY-MM-DD.N` or a commit ID of 64 hexadecimal digits |

There is no default and no `latest`, because Lyren changes many times a day.

Give only versions that you trust. Both kinds run code of Lyren on your runner, and a commit also runs its build script.

## Outputs

| Name | Description |
| --- | --- |
| `version` | The installed version, a tag or a commit ID |
| `path` | The absolute path of `lyr` |

## Supported runners

| Runner | Nightly | Commit |
| --- | --- | --- |
| Linux x86-64 | yes | yes |
| Linux arm64 | if the release has a package | no |
| macOS on Apple silicon | no | yes |

Everything else stops with an error.

- **A nightly** is downloaded from the [releases of Lyren](https://github.com/lyren-lang/lyren/releases) and compared with its SHA-256 file.
- **A commit** is built with `./x boot` and kept in the cache of GitHub Actions. It has to be on a branch or a tag of Lyren.

## Times

From the start of the step until `lyr run` has built and run a new project, on `ubuntu-24.04`, measured on 2027-01-02 (Japan time). Every row uses the same commit of Lyren.

| | Run 1 | Run 2 | Run 3 |
| --- | --- | --- | --- |
| Nightly | 1.7 s | 1.5 s | 1.3 s |
| Commit, first run | 33.4 s | 41.6 s | 33.6 s |
| Commit, from the cache | 1.6 s | 1.2 s | 1.7 s |
| `nix shell`, no cache | 52.3 s | 42.9 s | 42.4 s |

The row `nix shell` installs Nix with [nix-quick-install-action](https://github.com/nixbuild/nix-quick-install-action) and builds Lyren from source, as the README of Lyren shows. It includes the package's own install check, which this action does not have.

The first runs are older than the check for the branch or tag, which adds about 1.3 s. [bench.yml](.github/workflows/bench.yml) measures this again.

## Limits

- The checksum finds a damaged download. It comes from the same release, so it does not prove who made the package.
- GitHub also serves commits of forks and pull requests from the address of Lyren. The action refuses a commit that no branch or tag of Lyren contains. That does not make the others safe.
- No nightly had a package for Linux arm64 when this was written, so that path is not tested on such a machine.
- There is no nightly for macOS. The error for one says how to get the commit ID of the tag.
- Commits of Lyren from `e947f925e768` up to the one before `bddb733b5d12` (2026-12-30 21:25 to 2026-12-31 17:03 UTC) do not build with the Bash 3.2 of macOS. Use another commit, or install a newer Bash first.

## License

[MIT](LICENSE). Lyren has its own [license](https://github.com/lyren-lang/lyren/blob/main/LICENSE).
