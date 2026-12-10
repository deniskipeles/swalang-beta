# `install` — module installer

The `install` module installs Swalang packages into the project's `modules/`
directory and records them in `swalang.lock`. It is written in plain Swalang
and is runnable as a module:

```sh
swalang -m install ./my_module
swalang -m install single_file.py
swalang -m install https://github.com/user/repo
swalang -m install https://example.com/package.zip
swalang -m install owner/repo
swalang get https://github.com/user/repo
```

`swalang get URL` is a compatibility alias for `swalang -m install URL`.
The installer is implemented entirely in Swalang; the interpreter binary does
not contain a separate Go package manager.

## Sources

- A local directory: the whole directory is copied to `modules/<name>/`.
- A local `.py` file: copied to `modules/<name>.py`.
- A local `.zip` archive: extracted, with the single top-level directory
  unwrapped when present.
- An `http://`, `https://`, `git://`, or `file://` URL: downloaded with the
  `http` module and extracted with the `zlib` wrapper. Git host URLs are
  mapped to their archive ZIP URLs (GitHub, GitLab, and Bitbucket are
  supported directly; other hosts use the GitHub-style archive path).

The installer never invokes `python`, `curl`, `git`, `unzip`, or another
external process. Downloads use `http`, ZIP decompression uses `zlib`, and
filesystem work uses `os`.

When a bare package name is given, the installer looks for a local directory
or file first. Otherwise it uses `SWALANG_MODULE_REGISTRY`, appending
`/<name>.git` to the registry URL.

```sh
export SWALANG_MODULE_REGISTRY=https://github.com/example
swalang -m install my_module
```

## Options

| Option | Meaning |
| --- | --- |
| `-U`, `--upgrade` | Replace an existing installation. |
| `-f`, `--force` | Same as `--upgrade`. |
| `list` | Print installed module names. |
| `uninstall NAME` | Remove an installed module and its lockfile entry. |
| `-h`, `--help` | Show usage. |

## API

```python
import install

install.install("./my_module")
install.install("https://github.com/user/repo", upgrade=True)
install.list_installed()
install.is_installed("my_module")
install.uninstall("my_module")
```

`install.install()` returns the destination path. The lockfile format is:

```json
{
  "packages": [
    {"name": "my_module", "url": "https://github.com/user/repo"}
  ]
}
```
