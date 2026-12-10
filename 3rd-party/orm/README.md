# ORM

The Swalang ORM is a pure-Swalang module in `modules/orm`.  Its only native
dependency is SQLite, which is exposed through the `sqlite` standard-library
wrapper.  `build.sh` downloads the SQLite amalgamation, builds shared libraries
into `bin/<platform>/sqlite3`, and refreshes the ORM module in `modules/orm`.

```bash
bash 3rd-party/orm/build.sh
```

Use `--force` to rebuild SQLite and `--no-module` to skip the module copy.  To
install only the pure-Swalang module (for example when SQLite is provided by the
platform), run:

```bash
bash 3rd-party/orm/install.sh
```

No compiled libraries are committed to this directory.
