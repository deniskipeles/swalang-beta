# BLIS

[BLIS](https://github.com/flame/blis) is the native dense linear-algebra backend
shipped with the `full` Swalang flavour.  `build.sh` downloads BLIS `1.0` into
`.deps/` and builds shared libraries into `bin/<platform>/blis`.

```bash
bash 3rd-party/blis/build.sh
```

The script is idempotent.  Use `--force` to rebuild, or set `SWALANG_TARGETS` to
a space-separated list of Zig targets (for example
`SWALANG_TARGETS="x86_64-linux-gnu.2.17"`).  No `.so`, `.dll`, or `.dylib` files are
committed to this directory.
