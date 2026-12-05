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


def _quote(value):
    return "'" + value.replace("'", "'\\''") + "'"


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
    if "/archive/" in clean:
        clean = clean.split("/archive/")[0]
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

def _download(url, destination):
    if url.startswith("file://") or url.startswith("ftp://"):
        status = os.system("curl -sS -L --fail -o " + _quote(destination) + " " + _quote(url))
        if status != 0:
            raise InstallError(format_str("could not download {url}"))
        return
    try:
        import http
        response = http.get(url, timeout=60.0)
        if response.status_code < 200 or response.status_code >= 300:
            raise InstallError(format_str("HTTP {response.status_code} while downloading {url}"))
        os.write_bytes(destination, response.content)
        return
    except Exception as error:
        status = os.system("curl -sS -L --fail -o " + _quote(destination) + " " + _quote(url))
        if status != 0:
            raise InstallError(format_str("could not download {url}: {error}"))


def _extract_zip(source, destination):
    os.makedirs(destination, exist_ok=True)
    status = os.system("python3 -m zipfile -e " + _quote(source) + " " + _quote(destination))
    if status != 0:
        status = os.system("unzip -q " + _quote(source) + " -d " + _quote(destination))
    if status != 0:
        raise InstallError(format_str("could not extract zip archive {source}"))


def _git_clone(url, destination):
    status = os.system("git clone --depth 1 " + _quote(url) + " " + _quote(destination))
    if status != 0:
        _remove_tree(destination)
        raise InstallError(format_str("could not clone {url}"))


def _stage_url(url, name):
    temp = _temp_path()
    if url.lower().endswith(".zip") or "/archive/" in url:
        archive = temp + ".zip"
        _download(url, archive)
        _extract_zip(archive, temp)
        try:
            os.remove(archive)
        except OSError:
            pass
        source = _unwrap_single_dir(temp)
    else:
        _git_clone(url, temp)
        source = temp
    if name is None:
        name = _name_from_url(url)
    return source, name, temp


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
