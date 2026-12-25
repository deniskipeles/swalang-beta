"""
Package installer for Swalang.

Modules can be installed from a local file/directory, a git repository, or a
zip archive::

    swalang -m install ./my_module
    swalang -m install https://github.com/user/my_module
    swalang -m install my_module

Installed modules live in ``modules/`` and are recorded in ``swalang.lock``.
``swalang get URL`` is kept as a compatibility alias for
``swalang -m install URL``.
"""

leta os
leta sys
leta json
leta time

MODULES_DIR = "modules"
LOCKFILE = "swalang.lock"


ainisha InstallError(Isipokuwa):
    pita


# ==============================================================================
#  Small helpers
# ==============================================================================

fafanua _exists(path):
    rudisha os.path.exists(path)


fafanua _is_url(value):
    rudisha value.startswith("http://") au value.startswith("https://") au value.startswith("git://") au value.startswith("file://")


fafanua _split_url_parts(url):
    scheme = "https"
    rest = url
    ikiwa "://" katika url:
        marker = url.find("://")
        scheme = url[:marker]
        rest = url[marker + 3:]
    rest = rest.gawa("#")[0].gawa("?")[0]
    ikiwa "/" katika rest:
        slash = rest.find("/")
        rudisha scheme, rest[:slash], rest[slash:]
    rudisha scheme, rest, "/"


fafanua _resolve_url(base, location):
    ikiwa location.startswith("http://") au location.startswith("https://"):
        rudisha location
    ikiwa location.startswith("//"):
        scheme, _, _ = _split_url_parts(base)
        rudisha scheme + ":" + location
    scheme, host, path = _split_url_parts(base)
    ikiwa location.startswith("/"):
        rudisha scheme + "://" + host + location
    ikiwa "/" katika path:
        prefix = path[:path.rfind("/") + 1]
    ingine:
        prefix = "/"
    rudisha scheme + "://" + host + prefix + location


fafanua _normalize_url(url):
    ikiwa url.startswith("git://"):
        rudisha "https://" + url[6:]
    rudisha url


fafanua _strip_trailing_slash(value):
    wakati urefu(value) > 1 na value.endswith("/"):
        value = value[:-1]
    rudisha value


fafanua _basename(value):
    value = _strip_trailing_slash(value)
    ikiwa value == "":
        rudisha ""
    rudisha os.path.basename(value)


fafanua _name_from_path(path):
    path = _strip_trailing_slash(path)
    base = _basename(path)
    ikiwa base == "__anza__.sw":
        rudisha _basename(os.path.dirname(path))
    ikiwa base.endswith(".sw") au base.endswith(".zip"):
        rudisha base[:-3] ikiwa base.endswith(".sw") ingine base[:-4]
    rudisha base


fafanua _name_from_url(url):
    clean = url.gawa("?")[0].gawa("#")[0]
    ikiwa "/-/archive/" katika clean:
        clean = clean.gawa("/-/archive/")[0]
    ikiwaingine "/archive/" katika clean:
        clean = clean.gawa("/archive/")[0]
    ikiwaingine "/get/" katika clean:
        clean = clean.gawa("/get/")[0]
    clean = _strip_trailing_slash(clean)
    ikiwa clean.endswith(".git"):
        clean = clean[:-4]
    ikiwa clean.endswith(".zip"):
        clean = clean[:-4]
    name = _basename(clean)
    ikiwa name == "":
        name = "module"
    rudisha name


fafanua _temp_path():
    os.makedirs(MODULES_DIR, exist_ok=Kweli)
    rudisha os.path.join(MODULES_DIR, umbiza_maneno(".install-{os.getpid()}-{nambakamili(time.time() * 1000000)}"))


fafanua _remove_tree(path):
    ikiwa sio _exists(path):
        rudisha
    ikiwa sio os.path.isdir(path):
        os.remove(path)
        rudisha
    kwa entry katika os.walk(path, topdown=Uongo):
        dirpath = entry[0]
        filenames = entry[2]
        kwa filename katika filenames:
            jaribu:
                os.remove(os.path.join(dirpath, filename))
            isipokuwa KosaLaMfumo:
                pita
        jaribu:
            os.rmdir(dirpath)
        isipokuwa KosaLaMfumo:
            pita


fafanua _should_skip(name):
    rudisha name katika [".git", "__pycache__", ".DS_Store", ".pytest_cache"]


fafanua _copy_tree(source, destination):
    os.makedirs(destination, exist_ok=Kweli)
    kwa entry katika os.walk(source):
        dirpath = entry[0]
        dirnames = entry[1]
        filenames = entry[2]

        relative = os.path.relpath(dirpath, source)
        target_dir = destination
        ikiwa relative != ".":
            target_dir = os.path.join(destination, relative)
        os.makedirs(target_dir, exist_ok=Kweli)

        index = urefu(dirnames) - 1
        wakati index >= 0:
            ikiwa _should_skip(dirnames[index]):
                dirnames.pop(index)
            ingine:
                os.makedirs(os.path.join(target_dir, dirnames[index]), exist_ok=Kweli)
            index = index - 1

        kwa filename katika filenames:
            ikiwa _should_skip(filename):
                endelea
            data = os.read_bytes(os.path.join(dirpath, filename))
            os.write_bytes(os.path.join(target_dir, filename), data)


fafanua _copy_file(source, destination):
    parent = os.path.dirname(destination)
    ikiwa parent:
        os.makedirs(parent, exist_ok=Kweli)
    os.write_bytes(destination, os.read_bytes(source))


fafanua _unwrap_single_dir(path):
    jaribu:
        entries = os.listdir(path)
    isipokuwa KosaLaMfumo:
        rudisha path
    ikiwa urefu(entries) == 1:
        only = os.path.join(path, entries[0])
        ikiwa os.path.isdir(only):
            rudisha only
    rudisha path


# ==============================================================================
#  Lockfile
# ==============================================================================

fafanua _load_lock():
    ikiwa sio _exists(LOCKFILE):
        rudisha {"packages": []}
    jaribu:
        data = json.loads(os.read_text(LOCKFILE))
    isipokuwa Isipokuwa:
        rudisha {"packages": []}
    ikiwa sio ni_sampuli(data, kamusi):
        rudisha {"packages": []}
    ikiwa sio ni_sampuli(data.get("packages"), orodha):
        data["packages"] = []
    rudisha data


fafanua _save_lock(data):
    os.write_text(LOCKFILE, json.dumps(data, indent=2))


fafanua _record_package(name, url):
    data = _load_lock()
    packages = data.get("packages", [])
    replaced = Uongo
    kwa package katika packages:
        ikiwa package.get("name") == name:
            package["url"] = url
            replaced = Kweli
            vunja
    ikiwa sio replaced:
        packages.append({"name": name, "url": url})
    data["packages"] = packages
    _save_lock(data)


fafanua _remove_package(name):
    data = _load_lock()
    packages = []
    kwa package katika data.get("packages", []):
        ikiwa package.get("name") != name:
            packages.append(package)
    data["packages"] = packages
    _save_lock(data)


# ==============================================================================
#  Downloading / unpacking
# ==============================================================================

fafanua _file_url_path(url):
    path = url[7:]
    ikiwa path.startswith("//"):
        path = path[1:]
    ikiwa sys.platform == "windows" na urefu(path) > 2 na path[0] == "/" na path[2] == ":":
        path = path[1:]
    rudisha path


fafanua _http_get(url, redirects=5):
    leta http
    jaribu:
        response = http.get(url, headers={"User-Agent": "Swalang-Installer/1.0"}, timeout=60.0)
    isipokuwa Isipokuwa kama error:
        ibua InstallError(umbiza_maneno("could not download {url}: {error}"))

    status = response.status_code
    ikiwa status >= 300 na status < 400:
        location = response.header("Location", "")
        ikiwa location == "" au redirects <= 0:
            ibua InstallError(umbiza_maneno("HTTP {status} without a usable redirect for {url}"))
        rudisha _http_get(_resolve_url(url, location), redirects - 1)
    ikiwa status < 200 au status >= 300:
        ibua InstallError(umbiza_maneno("HTTP {status} while downloading {url}"))
    rudisha response


fafanua _download(url, destination):
    url = _normalize_url(url)
    ikiwa url.startswith("file://"):
        source = _file_url_path(url)
        ikiwa sio _exists(source):
            ibua InstallError(umbiza_maneno("could not download {url}: file not found"))
        _copy_file(source, destination)
        rudisha
    ikiwa url.startswith("http://") au url.startswith("https://"):
        response = _http_get(url)
        os.write_bytes(destination, response.content)
        rudisha
    ibua InstallError(umbiza_maneno("unsupported URL scheme in {url}"))


fafanua _u16(data, offset):
    rudisha data[offset] | (data[offset + 1] << 8)


fafanua _u32(data, offset):
    value = data[offset]
    value = value | (data[offset + 1] << 8)
    value = value | (data[offset + 2] << 16)
    value = value | (data[offset + 3] << 24)
    rudisha value


fafanua _find_zip_directory(data):
    position = urefu(data) - 22
    wakati position >= 0:
        ikiwa data[position] == 0x50 na data[position + 1] == 0x4b na data[position + 2] == 0x05 na data[position + 3] == 0x06:
            rudisha position
        position = position - 1
    rudisha -1


fafanua _decode_zip_name(raw):
    jaribu:
        rudisha raw.decode("utf-8")
    isipokuwa Isipokuwa:
        jaribu:
            rudisha raw.decode("latin-1")
        isipokuwa Isipokuwa:
            rudisha ""


fafanua _safe_zip_path(destination, name):
    name = name.replace("\\", "/")
    ikiwa name.startswith("/") au ":" katika name:
        rudisha Tupu
    parts = []
    kwa part katika name.gawa("/"):
        ikiwa part == "" au part == ".":
            endelea
        ikiwa part == "..":
            rudisha Tupu
        parts.append(part)
    ikiwa urefu(parts) == 0:
        rudisha Tupu
    target = destination
    kwa part katika parts:
        target = os.path.join(target, part)
    rudisha target


fafanua _extract_zip(source, destination):
    leta zlib

    os.makedirs(destination, exist_ok=Kweli)
    data = os.read_bytes(source)
    directory = _find_zip_directory(data)
    ikiwa directory < 0:
        ibua InstallError(umbiza_maneno("could not extract zip archive {source}: end record not found"))

    entry_count = _u16(data, directory + 10)
    position = _u32(data, directory + 16)

    kwa _ katika pengo(entry_count):
        ikiwa _u32(data, position) != 0x02014b50:
            ibua InstallError(umbiza_maneno("could not extract zip archive {source}: bad central directory"))

        flags = _u16(data, position + 8)
        method = _u16(data, position + 10)
        checksum = _u32(data, position + 16)
        compressed_size = _u32(data, position + 20)
        uncompressed_size = _u32(data, position + 24)
        name_length = _u16(data, position + 28)
        extra_length = _u16(data, position + 30)
        comment_length = _u16(data, position + 32)
        local_offset = _u32(data, position + 42)
        name = _decode_zip_name(data[position + 46:position + 46 + name_length])
        position = position + 46 + name_length + extra_length + comment_length

        ikiwa flags & 0x0001:
            ibua InstallError(umbiza_maneno("encrypted zip entry is not supported: {name}"))

        target = _safe_zip_path(destination, name)
        ikiwa target ni Tupu:
            ibua InstallError(umbiza_maneno("unsafe path in zip archive: {name}"))

        ikiwa name.endswith("/"):
            os.makedirs(target, exist_ok=Kweli)
            endelea

        ikiwa _u32(data, local_offset) != 0x04034b50:
            ibua InstallError(umbiza_maneno("could not extract zip archive {source}: bad local header"))
        local_name_length = _u16(data, local_offset + 26)
        local_extra_length = _u16(data, local_offset + 28)
        data_offset = local_offset + 30 + local_name_length + local_extra_length
        compressed = data[data_offset:data_offset + compressed_size]

        ikiwa method == 0:
            content = compressed
        ikiwaingine method == 8:
            content = zlib.inflate_raw(compressed, uncompressed_size)
        ingine:
            ibua InstallError(umbiza_maneno("unsupported zip compression method {method} for {name}"))

        ikiwa urefu(content) != uncompressed_size:
            ibua InstallError(umbiza_maneno("zip size mismatch for {name}"))
        ikiwa zlib.crc32(content) != checksum:
            ibua InstallError(umbiza_maneno("zip checksum mismatch for {name}"))

        parent = os.path.dirname(target)
        ikiwa parent:
            os.makedirs(parent, exist_ok=Kweli)
        os.write_bytes(target, content)


fafanua _archive_candidates(url):
    url = _normalize_url(url)
    clean = url.gawa("?")[0].gawa("#")[0]
    lower = clean.lower()
    is_archive = lower.endswith(".zip")
    is_archive = is_archive au "/archive/" katika lower
    is_archive = is_archive au "/-/archive/" katika lower
    is_archive = is_archive au "/get/" katika lower
    ikiwa is_archive:
        rudisha [url]

    scheme, host, path = _split_url_parts(clean)
    ikiwa scheme == "file":
        rudisha [url]

    path = _strip_trailing_slash(path)
    ikiwa path.endswith(".git"):
        path = path[:-4]
    segments = []
    kwa part katika path.gawa("/"):
        ikiwa part != "":
            segments.append(part)
    ikiwa urefu(segments) < 2:
        rudisha [url]

    owner = segments[0]
    repo = segments[1]
    branch = ""
    ikiwa urefu(segments) >= 4 na segments[2] == "tree":
        branch = segments[3]

    ikiwa host == "github.com":
        base = "https://github.com/" + owner + "/" + repo + "/archive/refs/heads/"
        ikiwa branch != "":
            rudisha [base + branch + ".zip"]
        rudisha [base + "main.zip", base + "master.zip"]

    ikiwa host == "gitlab.com":
        base = "https://gitlab.com/" + owner + "/" + repo + "/-/archive/"
        ikiwa branch != "":
            rudisha [base + branch + "/" + repo + "-" + branch + ".zip"]
        rudisha [
            base + "main/" + repo + "-main.zip",
            base + "master/" + repo + "-master.zip",
        ]

    ikiwa host == "bitbucket.org":
        base = "https://bitbucket.org/" + owner + "/" + repo + "/get/"
        ikiwa branch != "":
            rudisha [base + branch + ".zip"]
        rudisha [base + "main.zip", base + "master.zip"]

    base = "https://" + host + "/" + owner + "/" + repo + "/archive/refs/heads/"
    ikiwa branch != "":
        rudisha [base + branch + ".zip"]
    rudisha [base + "main.zip", base + "master.zip"]


fafanua _stage_url(url, name):
    url = _normalize_url(url)
    candidates = _archive_candidates(url)
    last_error = Tupu

    kwa candidate katika candidates:
        temp = _temp_path()
        archive = temp + ".zip"
        jaribu:
            _download(candidate, archive)
            _extract_zip(archive, temp)
            jaribu:
                os.remove(archive)
            isipokuwa KosaLaMfumo:
                pita
            ikiwa name ni Tupu:
                name = _name_from_url(url)
            rudisha _unwrap_single_dir(temp), name, temp
        isipokuwa Isipokuwa kama error:
            last_error = error
            _remove_tree(temp)

    ibua InstallError(umbiza_maneno("could not download {url}: {last_error}"))


fafanua _registry_setting():
    kwa key katika ["SWALANG_MODULE_REGISTRY", "SWALANG_PACKAGE_REGISTRY"]:
        value = os.getenv(key, "")
        ikiwa value != "":
            rudisha _strip_trailing_slash(value)
    rudisha ""


fafanua _registry_url(name):
    registry = _registry_setting()
    ikiwa registry == "":
        rudisha Tupu
    rudisha registry + "/" + name + ".git"


fafanua _resolve_target(target, name):
    ikiwa target.startswith("file://"):
        local = _file_url_path(target)
        ikiwa _exists(local):
            rudisha _resolve_target(local, name)

    ikiwa _is_url(target):
        rudisha _stage_url(target, name)

    ikiwa _exists(target):
        ikiwa name ni Tupu:
            name = _name_from_path(target)
        ikiwa target.lower().endswith(".zip"):
            temp = _temp_path()
            _extract_zip(target, temp)
            rudisha _unwrap_single_dir(temp), name, temp
        rudisha target, name, Tupu

    ikiwa _exists(target + ".sw"):
        ikiwa name ni Tupu:
            name = _name_from_path(target + ".sw")
        rudisha target + ".sw", name, Tupu

    registry = _registry_setting()
    ikiwa registry != "" na os.path.isdir(registry):
        candidate = os.path.join(registry, target)
        ikiwa _exists(candidate):
            ikiwa name ni Tupu:
                name = _name_from_path(candidate)
            rudisha candidate, name, Tupu
        ikiwa _exists(candidate + ".sw"):
            ikiwa name ni Tupu:
                name = _name_from_path(candidate + ".sw")
            rudisha candidate + ".sw", name, Tupu

    ikiwa "/" katika target na sio target.startswith("./") na sio target.startswith("../"):
        rudisha _stage_url("https://github.com/" + target, name)

    url = _registry_url(target)
    ikiwa url ni sio Tupu:
        rudisha _stage_url(url, name)

    ibua InstallError(umbiza_maneno("package '{target}' was not found locally and no registry is configured"))


# ==============================================================================
#  Public API
# ==============================================================================

fafanua install(target, name=Tupu, upgrade=Uongo, force=Uongo):
    """Install a module and return its destination path."""
    source, module_name, temp = _resolve_target(target, name)
    ikiwa module_name ni Tupu au module_name == "":
        ibua InstallError(umbiza_maneno("could not determine a module name for '{target}'"))

    jaribu:
        os.makedirs(MODULES_DIR, exist_ok=Kweli)

        ikiwa os.path.isdir(source):
            destination = os.path.join(MODULES_DIR, module_name)
        ikiwaingine os.path.basename(source) == "__anza__.sw":
            destination = os.path.join(MODULES_DIR, module_name)
        ikiwaingine source.endswith(".sw"):
            destination = os.path.join(MODULES_DIR, module_name + ".sw")
        ingine:
            destination = os.path.join(MODULES_DIR, module_name)

        ikiwa _exists(destination):
            ikiwa sio (upgrade au force):
                ibua InstallError(umbiza_maneno("'{module_name}' is already installed (use --upgrade to replace it)"))
            _remove_tree(destination)

        ikiwa os.path.isdir(source):
            _copy_tree(source, destination)
        ingine:
            _copy_file(source, destination)

        _record_package(module_name, target)
        rudisha destination
    mwishowe:
        ikiwa temp ni sio Tupu:
            _remove_tree(temp)


fafanua uninstall(name):
    """Remove an installed module.  Returns True if something was removed."""
    removed = Uongo
    directory = os.path.join(MODULES_DIR, name)
    module_file = os.path.join(MODULES_DIR, name + ".sw")
    ikiwa _exists(directory):
        _remove_tree(directory)
        removed = Kweli
    ikiwa _exists(module_file):
        _remove_tree(module_file)
        removed = Kweli
    ikiwa removed:
        _remove_package(name)
    rudisha removed


fafanua installed_packages():
    """Return the package entries recorded in ``swalang.lock``."""
    rudisha _load_lock().get("packages", [])


fafanua list_installed():
    """Return the names of installed modules."""
    names = []
    kwa package katika installed_packages():
        package_name = package.get("name")
        ikiwa package_name ni sio Tupu na package_name sio katika names:
            names.append(package_name)

    ikiwa os.path.isdir(MODULES_DIR):
        kwa entry katika os.listdir(MODULES_DIR):
            ikiwa entry.startswith("."):
                endelea
            ikiwa entry.endswith(".sw"):
                module_name = entry[:-3]
            ingine:
                module_name = entry
            ikiwa module_name sio katika names:
                names.append(module_name)
    rudisha names


fafanua is_installed(name):
    rudisha _exists(os.path.join(MODULES_DIR, name)) au _exists(os.path.join(MODULES_DIR, name + ".sw"))


fafanua install_module(target, name=Tupu, upgrade=Uongo, force=Uongo):
    rudisha install(target, name, upgrade, force)


fafanua uninstall_module(name):
    rudisha uninstall(name)


fafanua list_modules():
    rudisha list_installed()


# ==============================================================================
#  Command line
# ==============================================================================

fafanua _usage():
    andika("usage: swalang -m install [options] PACKAGE ...")
    andika("")
    andika("Install Swalang modules from a local path, git URL, or zip archive.")
    andika("")
    andika("Options:")
    andika("  -U, --upgrade      replace an existing installation")
    andika("  -f, --force        replace an existing installation")
    andika("  list               list installed modules")
    andika("  uninstall NAME     remove an installed module")
    andika("  -h, --help         show this help")


fafanua _cli_list():
    names = list_installed()
    kwa name katika names:
        andika(name)
    rudisha 0


fafanua _cli_uninstall(names):
    failed = 0
    kwa name katika names:
        jaribu:
            ikiwa uninstall(name):
                andika(umbiza_maneno("Uninstalled {name}"))
            ingine:
                andika(umbiza_maneno("install: '{name}' is not installed"))
                failed = failed + 1
        isipokuwa Isipokuwa kama error:
            andika(umbiza_maneno("install: {error}"))
            failed = failed + 1
    rudisha 0 ikiwa failed == 0 ingine 1


fafanua main(args=Tupu):
    ikiwa args ni Tupu:
        args = sys.argv[1:]

    ikiwa urefu(args) == 0:
        _usage()
        rudisha 1

    upgrade = Uongo
    force = Uongo
    targets = []
    index = 0
    wakati index < urefu(args):
        arg = args[index]
        ikiwa arg katika ["-h", "--help"]:
            _usage()
            rudisha 0
        ikiwaingine arg katika ["-U", "--upgrade"]:
            upgrade = Kweli
        ikiwaingine arg katika ["-f", "--force"]:
            force = Kweli
        ikiwaingine arg katika ["list", "--list"]:
            rudisha _cli_list()
        ikiwaingine arg katika ["uninstall", "remove", "--uninstall"]:
            ikiwa index + 1 >= urefu(args):
                andika("install: uninstall requires a module name")
                rudisha 1
            rudisha _cli_uninstall(args[index + 1:])
        ikiwaingine arg.startswith("-"):
            andika(umbiza_maneno("install: unrecognized option '{arg}'"))
            _usage()
            rudisha 1
        ingine:
            targets.append(arg)
        index = index + 1

    ikiwa urefu(targets) == 0:
        _usage()
        rudisha 1

    failed = 0
    kwa target katika targets:
        jaribu:
            destination = install(target, upgrade=upgrade, force=force)
            andika(umbiza_maneno("Installed {target} -> {destination}"))
        isipokuwa Isipokuwa kama error:
            andika(umbiza_maneno("install: {error}"))
            failed = failed + 1
    rudisha 0 ikiwa failed == 0 ingine 1


ikiwa __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
