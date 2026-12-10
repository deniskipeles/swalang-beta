# bliss

`bliss` is the pure-Swalang machine-learning toolkit.  `install.sh` copies the
bundled module from `modules/bliss` into the runtime module directory, or
downloads the repository tarball when the source is not present.

```bash
bash 3rd-party/bliss/install.sh
```

The module needs no compiled libraries.  The optional native BLIS backend is
built by `3rd-party/blis/build.sh`.
