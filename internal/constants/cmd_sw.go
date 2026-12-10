//go:build sw

package constants

// cmd/interpreter/main.go
const (
	CmdInterpreterMainStdin                   = "<stdin>"
	CmdInterpreterMainErrorReadingFile        = "kosa kusoma faili '%s': %v\n"
	CmdInterpreterMainParserErrorsEncountered = "Makosa ya mchanganuzi yametokea:"
	CmdInterpreterMainParserErrorFormat       = "\t%s\n"
	CmdInterpreterMainTracebackHeader         = "Njia ya kurudi nyuma (mwito wa mwisho uliopita):\n"
	CmdInterpreterMainFileAndLineFormat       = "  File \"%s\", line %d\n"
	CmdInterpreterMainErrorMessageFormat      = "%s\n"
)

// cmd/interpreter/main.go additions
const (
	CmdInterpreterMainGetCommand              = "get"
	CmdInterpreterMainInstallModule           = "install"
	CmdInterpreterMainMainProgramFunc         = "main_program"
	CmdInterpreterMainBootAsyncInfo           = "⚡ Found async main_program. Booting Swalang asyncio engine..."
	CmdInterpreterMainBootCode                = "import asyncio\nasyncio.run(main_program())\n"
	CmdInterpreterMainAsyncCrashErr           = "Asyncio Crash: %s\n"
	CmdInterpreterMainMainProgramNotAsyncWarn = "Found 'main_program' but it's not async. Script will exit."
	CmdInterpreterReplWelcome                 = "Karibu kwenye Swalang REPL!"
	CmdInterpreterReplExitInfo                = "Weka msimbo wa kutathmini, au bonyeza Ctrl+D ili kutoka."
	CmdInterpreterReplPrompt                  = "swalang>>> "
	CmdInterpreterReplContinuationPrompt      = "swalang... "
	CmdInterpreterReplReadErr                 = "Kosa kusoma ingizo: %v\n"
	CmdInterpreterReplRuntimeErr              = "Kosa la Wakati wa Uendeshaji: %s\n"
	CmdInterpreterReplGoodbye                 = "\nKwaheri!"
)

// cmd/vm/main.go
const (
	CmdVMUsageFormat            = "Usage: %s <filename.py> [args...]\n"
	CmdVMCurrentDir             = "."
	CmdVMAbsolutePathWarning    = "Warning: could not determine absolute path for '%s': %v. Using directory of relative path.\n"
	CmdVMReadFileError          = "kosa kusoma faili '%s': %v\n"
	CmdVMCompilationFailed      = "ukusanyaji umeshindwa:\n%s\n"
	CmdVMKosa la Wakati wa Uendeshaji           = "VM Kosa la Wakati wa Uendeshaji: %s\n"
	CmdVMExecutionFailed        = "VM utekelezaji umeshindwa: %v\n"
	CmdVMFinalStackElementLabel = "Final Stack Elem:"
	CmdVMParserErrorsHeader     = "Makosa ya mchanganuzi yametokea:"
	CmdVMParserErrorFormat      = "\t%s\n"
)

// cmd/wasm/main.go
const (
	CmdWasmKosa la SintaksiaPrefix  = "Kosa la Sintaksia: "
	CmdWasmKosa la Wakati wa UendeshajiPrefix = "Kosa la Wakati wa Uendeshaji: "
	CmdWasmNewline            = "\n"
	CmdWasmRunFunctionName    = "runSwalang"
)

// cmd/lsp/main.go
const (
	CmdLSPPrefix = "swalang-lsp:"
)

// cmd/set-swalang/main.go
const (
	CmdSetSwalangBannerLine              = "==========================================="
	CmdSetSwalangTitle                   = "🌟 Swalang Environment Setup Utility 🌟"
	CmdSetSwalangMenuSetPath             = "1. Set/Update SWALANG_PATH (and add to System PATH)"
	CmdSetSwalangMenuRemovePath          = "2. Remove SWALANG_PATH"
	CmdSetSwalangMenuExit                = "3. Exit"
	CmdSetSwalangSelectOptionPrompt      = "\nSelect an option (1-3): "
	CmdSetSwalangOptionSetPath           = "1"
	CmdSetSwalangOptionRemovePath        = "2"
	CmdSetSwalangOptionExit              = "3"
	CmdSetSwalangExiting                 = "Exiting..."
	CmdSetSwalangInvalidOption           = "Invalid option."
	CmdSetSwalangPressEnterToExit        = "\nPress Enter to exit..."
	CmdSetSwalangEnterPathPrompt         = "\nEnter the absolute path to your Swalang 'bin' folder.\n[Leave blank to use current directory: %s]: "
	CmdSetSwalangExecutableName          = "swalang"
	CmdSetSwalangExecutableNameWindows   = "swalang.exe"
	CmdSetSwalangWindowsOS               = "windows"
	CmdSetSwalangExecutableMissingWarn   = "⚠️  Warning: Could not find '%s' in %s.\n"
	CmdSetSwalangConfirmPathPrompt       = "Are you sure you want to set this path? (y/n): "
	CmdSetSwalangConfirmYes              = "y"
	CmdSetSwalangOperationCancelled      = "Operation cancelled."
	CmdSetSwalangSettingWindowsPath      = "\nSetting SWALANG_PATH via setx..."
	CmdSetSwalangSetxCommand             = "setx"
	CmdSetSwalangPathVariable            = "SWALANG_PATH"
	CmdSetSwalangSetWindowsPathFailed    = "❌ Failed to set SWALANG_PATH. Try running as Administrator."
	CmdSetSwalangAddingToUserPath        = "Adding to User PATH..."
	CmdSetSwalangPowerShellCommand       = "powershell"
	CmdSetSwalangPowerShellNoProfile     = "-NoProfile"
	CmdSetSwalangPowerShellCommandFlag   = "-Command"
	CmdSetSwalangAppendUserPathScript    = `$p = [Environment]::GetEnvironmentVariable("PATH", "User"); if ($p -notmatch [regex]::Escape("`
	CmdSetSwalangAppendUserPathScriptMid = `")) { [Environment]::SetEnvironmentVariable("PATH", $p + ";`
	CmdSetSwalangAppendUserPathScriptEnd = `", "User") }`
	CmdSetSwalangAppendUserPathWarn      = "⚠️  SWALANG_PATH was set, but failed to append to standard PATH."
	CmdSetSwalangWindowsSuccess          = "✅ Success! You may need to restart your terminal or VSCode for changes to take effect."
	CmdSetSwalangRemovingWindowsPath     = "\nRemoving SWALANG_PATH from registry..."
	CmdSetSwalangRegCommand              = "REG"
	CmdSetSwalangRegDeleteCommand        = "delete"
	CmdSetSwalangRegEnvironmentKey       = "HKCU\\Environment"
	CmdSetSwalangRegForceFlag            = "/F"
	CmdSetSwalangRegValueFlag            = "/V"
	CmdSetSwalangRemoveWindowsPathFailed = "❌ Failed to remove SWALANG_PATH (it might not exist)."
	CmdSetSwalangRemoveWindowsPathOK     = "✅ Successfully removed SWALANG_PATH."
	CmdSetSwalangBashProfile             = ".bashrc"
	CmdSetSwalangZshProfile              = ".zshrc"
	CmdSetSwalangProfile                 = ".profile"
	CmdSetSwalangUnixSuccess             = "✅ Success! SWALANG_PATH added to your shell profiles."
	CmdSetSwalangUnixSourceHint          = "Run 'source ~/.bashrc' (or your respective config) or restart your terminal."
	CmdSetSwalangUnixProfilesMissing     = "❌ Could not find .bashrc, .zshrc, or .profile in your home directory."
	CmdSetSwalangUnixEnvHeader           = "\n# Swalang Environment Variables\n"
	CmdSetSwalangUnixEnvPathFormat       = "export SWALANG_PATH=\"%s\"\n"
	CmdSetSwalangUnixEnvPathLine         = "export PATH=\"$SWALANG_PATH:$PATH\"\n"
	CmdSetSwalangUnixRemoveManual        = "\n⚠️  Automatic removal on Unix is complex. Please manually remove the Swalang lines from your ~/.bashrc or ~/.zshrc."
)

// cmd/interpreter/main.go additional strings
const (
	CmdInterpreterMainModuleFlag              = "-m"
	CmdInterpreterMainModuleNameRequiredError = "swalang: -m requires a module name"
)
