"""
Package installer for Swalang.

Modules can be installed from a local file/directory, a git repository, or a
zip archive::

    swalang -m install ./my_module
    swalang -m install https://github.com/user/my_module
    swalang -m install my_module

Installed modules live in ``modules/`` and are recorded in ``pylearn.lock``.
``swalang get URL`` is kept as a compatibility alias for
``swalang -m install URL``.
"""

import os
import sys
import json
import time

MODULES_DIR = "modules"
LOCKFILE = "pylearn.lock"


class InstallError(Exception):
    pass


# ==============================================================================
#  Small helpers
# ==============================================================================

def _exists(path):
    return os.path.exists(path)


def _is_url(value):
    return value.startswith("http://") or value.startswith("https://") or value.startswith("git://") or value.startswith("file://")


def _split_url_parts(url):
    scheme = "https"
    rest = url
    if "://" in url:
        marker = url.find("://")
        scheme = url[:marker]
        rest = url[marker + 3:]
    rest = rest.split("#")[0].split("?")[0]
    if "/" in rest:
        slash = rest.find("/")
        return scheme, rest[:slash], rest[slash:]
    return scheme, rest, "/"


def _resolve_url(base, location):
    if location.startswith("http://") or location.startswith("https://"):
        return location
    if location.startswith("//"):
        scheme, _, _ = _split_url_parts(base)
        return scheme + ":" + location
    scheme, host, path = _split_url_parts(base)
    if location.startswith("/"):
        return scheme + "://" + host + location
    if "/" in path:
        prefix = path[:path.rfind("/") + 1]
    else:
        prefix = "/"
    return scheme + "://" + host + prefix + location


def _normalize_url(url):
    if url.startswith("git://"):
        return "https://" + url[6:]
    return url


def _strip_trailing_slash(value):
    while len(value) > 1 and value.endswith("/"):
        value = value[:-1]
    return value


def _basename(value):
    value = _strip_trailing_slash(value)
    if value == "":
        return ""
    return os.path.basename(value)


def _name_from_path(path):
    path = _strip_trailing_slash(path)
    base = _basename(path)
    if base == "__init__.py":
        return _basename(os.path.dirname(path))
    if base.endswith(".py") or base.endswith(".zip"):
        return base[:-3] if base.endswith(".py") else base[:-4]
    return base


def _name_from_url(url):
    clean = url.split("?")[0].split("#")[0]
    if "/-/archive/" in clean:
        clean = clean.split("/-/archive/")[0]
    elif "/archive/" in clean:
        clean = clean.split("/archive/")[0]
    elif "/get/" in clean:
        clean = clean.split("/get/")[0]
    clean = _strip_trailing_slash(clean)
    if clean.endswith(".git"):
        clean = clean[:-4]
    if clean.endswith(".zip"):
        clean = clean[:-4]
    name = _basename(clean)
    if name == "":
        name = "module"
    return name


def _temp_path():
    os.makedirs(MODULES_DIR, exist_ok=True)
    return os.path.join(MODULES_DIR, format_str(".install-{os.getpid()}-{int(time.time() * 1000000)}"))


def _remove_tree(path):
    if not _exists(path):
        return
    if not os.path.isdir(path):
        os.remove(path)
        return
    for entry in os.walk(path, topdown=False):
        dirpath = entry[0]
        filenames = entry[2]
        for filename in filenames:
            try:
                os.remove(os.path.join(dirpath, filename))
            except OSError:
                pass
        try:
            os.rmdir(dirpath)
        except OSError:
            pass


def _should_skip(name):
    return name in [".git", "__pycache__", ".DS_Store", ".pytest_cache"]


def _copy_tree(source, destination):
    os.makedirs(destination, exist_ok=True)
    for entry in os.walk(source):
        dirpath = entry[0]
        dirnames = entry[1]
        filenames = entry[2]

        relative = os.path.relpath(dirpath, source)
        target_dir = destination
        if relative != ".":
            target_dir = os.path.join(destination, relative)
        os.makedirs(target_dir, exist_ok=True)

        index = len(dirnames) - 1
        while index >= 0:
            if _should_skip(dirnames[index]):
                dirnames.pop(index)
            else:
                os.makedirs(os.path.join(target_dir, dirnames[index]), exist_ok=True)
            index = index - 1

        for filename in filenames:
            if _should_skip(filename):
                continue
            data = os.read_bytes(os.path.join(dirpath, filename))
            os.write_bytes(os.path.join(target_dir, filename), data)


def _copy_file(source, destination):
    parent = os.path.dirname(destination)
    if parent:
        os.makedirs(parent, exist_ok=True)
    os.write_bytes(destination, os.read_bytes(source))


def _unwrap_single_dir(path):
    try:
        entries = os.listdir(path)
    except OSError:
        return path
    if len(entries) == 1:
        only = os.path.join(path, entries[0])
        if os.path.isdir(only):
            return only
    return path


# ==============================================================================
#  Lockfile
# ==============================================================================

def _load_lock():
    if not _exists(LOCKFILE):
        return {"packages": []}
    try:
        data = json.loads(os.read_text(LOCKFILE))
    except Exception:
        return {"packages": []}
    if not isinstance(data, dict):
        return {"packages": []}
    if not isinstance(data.get("packages"), list):
        data["packages"] = []
    return data


def _save_lock(data):
    os.write_text(LOCKFILE, json.dumps(data, indent=2))


def _record_package(name, url):
    data = _load_lock()
    packages = data.get("packages", [])
    replaced = False
    for package in packages:
        if package.get("name") == name:
            package["url"] = url
            replaced = True
            break
    if not replaced:
        packages.append({"name": name, "url": url})
    data["packages"] = packages
    _save_lock(data)


def _remove_package(name):
    data = _load_lock()
    packages = []
    for package in data.get("packages", []):
        if package.get("name") != name:
            packages.append(package)
    data["packages"] = packages
    _save_lock(data)


# ==============================================================================
#  Downloading / unpacking
# ==============================================================================

def _file_url_path(url):
    path = url[7:]
    if path.startswith("//"):
        path = path[1:]
    if sys.platform == "windows" and len(path) > 2 and path[0] == "/" and path[2] == ":":
        path = path[1:]
    return path


def _http_get(url, redirects=5):
    import http
    try:
        response = http.get(url, headers={"User-Agent": "Swalang-Installer/1.0"}, timeout=60.0)
    except Exception as error:
        raise InstallError(format_str("could not download {url}: {error}"))

    status = response.status_code
    if status >= 300 and status < 400:
        location = response.header("Location", "")
        if location == "" or redirects <= 0:
            raise InstallError(format_str("HTTP {status} without a usable redirect for {url}"))
        return _http_get(_resolve_url(url, location), redirects - 1)
    if status < 200 or status >= 300:
        raise InstallError(format_str("HTTP {status} while downloading {url}"))
    return response


def _download(url, destination):
    url = _normalize_url(url)
    if url.startswith("file://"):
        source = _file_url_path(url)
        if not _exists(source):
            raise InstallError(format_str("could not download {url}: file not found"))
        _copy_file(source, destination)
        return
    if url.startswith("http://") or url.startswith("https://"):
        response = _http_get(url)
        os.write_bytes(destination, response.content)
        return
    raise InstallError(format_str("unsupported URL scheme in {url}"))


def _u16(data, offset):
    return data[offset] | (data[offset + 1] << 8)


def _u32(data, offset):
    value = data[offset]
    value = value | (data[offset + 1] << 8)
    value = value | (data[offset + 2] << 16)
    value = value | (data[offset + 3] << 24)
    return value


def _find_zip_directory(data):
    position = len(data) - 22
    while position >= 0:
        if data[position] == 0x50 and data[position + 1] == 0x4b and data[position + 2] == 0x05 and data[position + 3] == 0x06:
            return position
        position = position - 1
    return -1


def _decode_zip_name(raw):
    try:
        return raw.decode("utf-8")
    except Exception:
        try:
            return raw.decode("latin-1")
        except Exception:
            return ""


def _safe_zip_path(destination, name):
    name = name.replace("\\", "/")
    if name.startswith("/") or ":" in name:
        return None
    parts = []
    for part in name.split("/"):
        if part == "" or part == ".":
            continue
        if part == "..":
            return None
        parts.append(part)
    if len(parts) == 0:
        return None
    target = destination
    for part in parts:
        target = os.path.join(target, part)
    return target


def _extract_zip(source, destination):
    import zlib

    os.makedirs(destination, exist_ok=True)
    data = os.read_bytes(source)
    directory = _find_zip_directory(data)
    if directory < 0:
        raise InstallError(format_str("could not extract zip archive {source}: end record not found"))

    entry_count = _u16(data, directory + 10)
    position = _u32(data, directory + 16)

    for _ in range(entry_count):
        if _u32(data, position) != 0x02014b50:
            raise InstallError(format_str("could not extract zip archive {source}: bad central directory"))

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

        if flags & 0x0001:
            raise InstallError(format_str("encrypted zip entry is not supported: {name}"))

        target = _safe_zip_path(destination, name)
        if target is None:
            raise InstallError(format_str("unsafe path in zip archive: {name}"))

        if name.endswith("/"):
            os.makedirs(target, exist_ok=True)
            continue

        if _u32(data, local_offset) != 0x04034b50:
            raise InstallError(format_str("could not extract zip archive {source}: bad local header"))
        local_name_length = _u16(data, local_offset + 26)
        local_extra_length = _u16(data, local_offset + 28)
        data_offset = local_offset + 30 + local_name_length + local_extra_length
        compressed = data[data_offset:data_offset + compressed_size]

        if method == 0:
            content = compressed
        elif method == 8:
            content = zlib.inflate_raw(compressed, uncompressed_size)
        else:
            raise InstallError(format_str("unsupported zip compression method {method} for {name}"))

        if len(content) != uncompressed_size:
            raise InstallError(format_str("zip size mismatch for {name}"))
        if zlib.crc32(content) != checksum:
            raise InstallError(format_str("zip checksum mismatch for {name}"))

        parent = os.path.dirname(target)
        if parent:
            os.makedirs(parent, exist_ok=True)
        os.write_bytes(target, content)


def _archive_candidates(url):
    url = _normalize_url(url)
    clean = url.split("?")[0].split("#")[0]
    lower = clean.lower()
    is_archive = lower.endswith(".zip")
    is_archive = is_archive or "/archive/" in lower
    is_archive = is_archive or "/-/archive/" in lower
    is_archive = is_archive or "/get/" in lower
    if is_archive:
        return [url]

    scheme, host, path = _split_url_parts(clean)
    if scheme == "file":
        return [url]

    path = _strip_trailing_slash(path)
    if path.endswith(".git"):
        path = path[:-4]
    segments = []
    for part in path.split("/"):
        if part != "":
            segments.append(part)
    if len(segments) < 2:
        return [url]

    owner = segments[0]
    repo = segments[1]
    branch = ""
    if len(segments) >= 4 and segments[2] == "tree":
        branch = segments[3]

    if host == "github.com":
        base = "https://github.com/" + owner + "/" + repo + "/archive/refs/heads/"
        if branch != "":
            return [base + branch + ".zip"]
        return [base + "main.zip", base + "master.zip"]

    if host == "gitlab.com":
        base = "https://gitlab.com/" + owner + "/" + repo + "/-/archive/"
        if branch != "":
            return [base + branch + "/" + repo + "-" + branch + ".zip"]
        return [
            base + "main/" + repo + "-main.zip",
            base + "master/" + repo + "-master.zip",
        ]

    if host == "bitbucket.org":
        base = "https://bitbucket.org/" + owner + "/" + repo + "/get/"
        if branch != "":
            return [base + branch + ".zip"]
        return [base + "main.zip", base + "master.zip"]

    base = "https://" + host + "/" + owner + "/" + repo + "/archive/refs/heads/"
    if branch != "":
        return [base + branch + ".zip"]
    return [base + "main.zip", base + "master.zip"]


def _stage_url(url, name):
    url = _normalize_url(url)
    candidates = _archive_candidates(url)
    last_error = None

    for candidate in candidates:
        temp = _temp_path()
        archive = temp + ".zip"
        try:
            _download(candidate, archive)
            _extract_zip(archive, temp)
            try:
                os.remove(archive)
            except OSError:
                pass
            if name is None:
                name = _name_from_url(url)
            return _unwrap_single_dir(temp), name, temp
        except Exception as error:
            last_error = error
            _remove_tree(temp)

    raise InstallError(format_str("could not download {url}: {last_error}"))


def _registry_setting():
    for key in ["SWALANG_MODULE_REGISTRY", "PYLEARN_MODULE_REGISTRY", "SWALANG_PACKAGE_REGISTRY", "PYLEARN_PACKAGE_REGISTRY"]:
        value = os.getenv(key, "")
        if value != "":
            return _strip_trailing_slash(value)
    return ""


def _registry_url(name):
    registry = _registry_setting()
    if registry == "":
        return None
    return registry + "/" + name + ".git"


def _resolve_target(target, name):
    if target.startswith("file://"):
        local = _file_url_path(target)
        if _exists(local):
            return _resolve_target(local, name)

    if _is_url(target):
        return _stage_url(target, name)

    if _exists(target):
        if name is None:
            name = _name_from_path(target)
        if target.lower().endswith(".zip"):
            temp = _temp_path()
            _extract_zip(target, temp)
            return _unwrap_single_dir(temp), name, temp
        return target, name, None

    if _exists(target + ".py"):
        if name is None:
            name = _name_from_path(target + ".py")
        return target + ".py", name, None

    registry = _registry_setting()
    if registry != "" and os.path.isdir(registry):
        candidate = os.path.join(registry, target)
        if _exists(candidate):
            if name is None:
                name = _name_from_path(candidate)
            return candidate, name, None
        if _exists(candidate + ".py"):
            if name is None:
                name = _name_from_path(candidate + ".py")
            return candidate + ".py", name, None

    if "/" in target and not target.startswith("./") and not target.startswith("../"):
        return _stage_url("https://github.com/" + target, name)

    url = _registry_url(target)
    if url is not None:
        return _stage_url(url, name)

    raise InstallError(format_str("package '{target}' was not found locally and no registry is configured"))


# ==============================================================================
#  Public API
# ==============================================================================

def install(target, name=None, upgrade=False, force=False):
    """Install a module and return its destination path."""
    source, module_name, temp = _resolve_target(target, name)
    if module_name is None or module_name == "":
        raise InstallError(format_str("could not determine a module name for '{target}'"))

    try:
        os.makedirs(MODULES_DIR, exist_ok=True)

        if os.path.isdir(source):
            destination = os.path.join(MODULES_DIR, module_name)
        elif os.path.basename(source) == "__init__.py":
            destination = os.path.join(MODULES_DIR, module_name)
        elif source.endswith(".py"):
            destination = os.path.join(MODULES_DIR, module_name + ".py")
        else:
            destination = os.path.join(MODULES_DIR, module_name)

        if _exists(destination):
            if not (upgrade or force):
                raise InstallError(format_str("'{module_name}' is already installed (use --upgrade to replace it)"))
            _remove_tree(destination)

        if os.path.isdir(source):
            _copy_tree(source, destination)
        else:
            _copy_file(source, destination)

        _record_package(module_name, target)
        return destination
    finally:
        if temp is not None:
            _remove_tree(temp)


def uninstall(name):
    """Remove an installed module.  Returns True if something was removed."""
    removed = False
    directory = os.path.join(MODULES_DIR, name)
    module_file = os.path.join(MODULES_DIR, name + ".py")
    if _exists(directory):
        _remove_tree(directory)
        removed = True
    if _exists(module_file):
        _remove_tree(module_file)
        removed = True
    if removed:
        _remove_package(name)
    return removed


def installed_packages():
    """Return the package entries recorded in ``pylearn.lock``."""
    return _load_lock().get("packages", [])


def list_installed():
    """Return the names of installed modules."""
    names = []
    for package in installed_packages():
        package_name = package.get("name")
        if package_name is not None and package_name not in names:
            names.append(package_name)

    if os.path.isdir(MODULES_DIR):
        for entry in os.listdir(MODULES_DIR):
            if entry.startswith("."):
                continue
            if entry.endswith(".py"):
                module_name = entry[:-3]
            else:
                module_name = entry
            if module_name not in names:
                names.append(module_name)
    return names


def is_installed(name):
    return _exists(os.path.join(MODULES_DIR, name)) or _exists(os.path.join(MODULES_DIR, name + ".py"))


def install_module(target, name=None, upgrade=False, force=False):
    return install(target, name, upgrade, force)


def uninstall_module(name):
    return uninstall(name)


def list_modules():
    return list_installed()


# ==============================================================================
#  Command line
# ==============================================================================

def _usage():
    print("usage: swalang -m install [options] PACKAGE ...")
    print("")
    print("Install Swalang modules from a local path, git URL, or zip archive.")
    print("")
    print("Options:")
    print("  -U, --upgrade      replace an existing installation")
    print("  -f, --force        replace an existing installation")
    print("  list               list installed modules")
    print("  uninstall NAME     remove an installed module")
    print("  -h, --help         show this help")


def _cli_list():
    names = list_installed()
    for name in names:
        print(name)
    return 0


def _cli_uninstall(names):
    failed = 0
    for name in names:
        try:
            if uninstall(name):
                print(format_str("Uninstalled {name}"))
            else:
                print(format_str("install: '{name}' is not installed"))
                failed = failed + 1
        except Exception as error:
            print(format_str("install: {error}"))
            failed = failed + 1
    return 0 if failed == 0 else 1


def main(args=None):
    if args is None:
        args = sys.argv[1:]

    if len(args) == 0:
        _usage()
        return 1

    upgrade = False
    force = False
    targets = []
    index = 0
    while index < len(args):
        arg = args[index]
        if arg in ["-h", "--help"]:
            _usage()
            return 0
        elif arg in ["-U", "--upgrade"]:
            upgrade = True
        elif arg in ["-f", "--force"]:
            force = True
        elif arg in ["list", "--list"]:
            return _cli_list()
        elif arg in ["uninstall", "remove", "--uninstall"]:
            if index + 1 >= len(args):
                print("install: uninstall requires a module name")
                return 1
            return _cli_uninstall(args[index + 1:])
        elif arg.startswith("-"):
            print(format_str("install: unrecognized option '{arg}'"))
            _usage()
            return 1
        else:
            targets.append(arg)
        index = index + 1

    if len(targets) == 0:
        _usage()
        return 1

    failed = 0
    for target in targets:
        try:
            destination = install(target, upgrade=upgrade, force=force)
            print(format_str("Installed {target} -> {destination}"))
        except Exception as error:
            print(format_str("install: {error}"))
            failed = failed + 1
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
