package vm

import (
	"path/filepath"
	"strings"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/object"
)

func init() {
	env := object.NewEnvironment()
	env.Set(constants.IMPORTLIB_LOAD_MODULE_METHOD_NAME, &object.Builtin{
		Name: constants.IMPORTLIB_LOAD_MODULE_BUILTIN_NAME,
		Fn: func(ctx object.ExecutionContext, args ...object.Object) object.Object {
			if len(args) != 1 {
				return object.NewError(constants.TypeError, constants.InterpreterDynamicLoaderLoadModulePathArgCountError, len(args))
			}
			pathObj, ok := args[0].(*object.String)
			if !ok {
				return object.NewError(constants.TypeError, constants.InterpreterDynamicLoaderLoadModulePathArgTypeError, args[0].Type())
			}
			vmCtx, ok := ctx.(*VMContext)
			if !ok || vmCtx.vm == nil || vmCtx.vm.importer == nil {
				return object.NewError(constants.InternalError, constants.IMPORTLIB_LOAD_MODULE_NOT_INIT_ERROR)
			}
			module, err := vmCtx.vm.importer.LoadModuleFromPath(pathObj.Value)
			if err != nil {
				return object.NewErrorFromGoErr(err)
			}
			return module
		},
	})
	object.RegisterNativeModule(constants.IMPORTLIB_MODULE_NAME, &object.Module{
		Name: constants.IMPORTLIB_MODULE_NAME,
		Path: constants.SYS_MODULE_BUILTIN_PATH,
		Env:  env,
	})
}

func (imp *Importer) LoadModuleFromPath(modulePath string) (object.Object, error) {
	resolved := modulePath
	if !filepath.IsAbs(resolved) {
		base := imp.vm.currentScriptDir
		if base == "" {
			cwd, err := filepath.Abs(".")
			if err != nil {
				return nil, object.NewError(constants.ImportError, constants.InterpreterDynamicLoaderRelativePathError, modulePath)
			}
			base = cwd
		}
		resolved = filepath.Join(base, resolved)
	}

	absPath, err := filepath.Abs(resolved)
	if err != nil {
		return nil, object.NewError(constants.ImportError, constants.InterpreterDynamicLoaderAbsPathError, resolved, err)
	}
	absPath = filepath.Clean(absPath)

	moduleName := strings.TrimSuffix(filepath.Base(absPath), filepath.Ext(absPath))
	if moduleName == "" {
		moduleName = constants.InterpreterDynamicLoaderDynamicModule
	}

	imp.cacheLock.RLock()
	cached, found := imp.moduleCache[absPath]
	imp.cacheLock.RUnlock()
	if found {
		return cached, nil
	}

	imp.importLock.Lock()
	if imp.currentlyImporting[absPath] {
		imp.importLock.Unlock()
		return nil, object.NewError(constants.ImportError, constants.InterpreterDynamicLoaderCircularImportPlaceholder, absPath)
	}
	imp.currentlyImporting[absPath] = true
	imp.importLock.Unlock()
	defer func() {
		imp.importLock.Lock()
		delete(imp.currentlyImporting, absPath)
		imp.importLock.Unlock()
	}()

	module, err := imp.loadAndExecModule(moduleName, absPath)
	if err != nil {
		return nil, err
	}

	imp.cacheLock.Lock()
	imp.moduleCache[absPath] = module
	imp.cacheLock.Unlock()
	return module, nil
}
