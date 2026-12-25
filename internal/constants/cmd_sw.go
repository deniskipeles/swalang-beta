//go:build sw

package constants

// cmd/interpreter/main.go
const (
	CmdInterpreterMainStdin                   = "<stdin>"
	CmdInterpreterMainErrorReadingFile        = "Kosa kusoma faili '%s': %v\n"
	CmdInterpreterMainParserErrorsEncountered = "Makosa ya mchanganuzi yametokea:"
	CmdInterpreterMainParserErrorFormat       = "\t%s\n"
	CmdInterpreterMainTracebackHeader         = "Njia ya kurudi nyuma (mwito wa mwisho uliopita):\n"
	CmdInterpreterMainFileAndLineFormat       = "  Faili \"%s\", mstari %d\n"
	CmdInterpreterMainErrorMessageFormat      = "%s\n"
)

// cmd/interpreter/main.go additions
const (
	CmdInterpreterMainGetCommand              = "get"
	CmdInterpreterMainInstallModule           = "install"
	CmdInterpreterMainMainProgramFunc         = "main_program"
	CmdInterpreterMainBootAsyncInfo           = "⚡ Imepata main_program ya sambamba. Inawasha injini ya asyncio ya Swalang..."
	CmdInterpreterMainBootCode                = "import asyncio\nasyncio.run(main_program())\n"
	CmdInterpreterMainAsyncCrashErr           = "Hitilafu ya Asyncio: %s\n"
	CmdInterpreterMainMainProgramNotAsyncWarn = "Imepata 'main_program' lakini si ya sambamba. Hati itatoka."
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
	CmdVMUsageFormat            = "Matumizi: %s <jina_la_faili.sw> [hoja...]\n"
	CmdVMCurrentDir             = "."
	CmdVMAbsolutePathWarning    = "Onyo: haikuweza kubaini njia kamili ya '%s': %v. Inatumia saraka ya njia ya karibu.\n"
	CmdVMReadFileError          = "Kosa kusoma faili '%s': %v\n"
	CmdVMCompilationFailed      = "Ukusanyaji umeshindwa:\n%s\n"
	CmdVMRuntimeError           = "Kosa la Wakati wa Uendeshaji la VM: %s\n"
	CmdVMExecutionFailed        = "Utekelezaji wa VM umeshindwa: %v\n"
	CmdVMFinalStackElementLabel = "Kipengele cha Mwisho cha Rundo:"
	CmdVMParserErrorsHeader     = "Makosa ya mchanganuzi yametokea:"
	CmdVMParserErrorFormat      = "\t%s\n"
)

// cmd/wasm/main.go
const (
	CmdWasmSyntaxErrorPrefix  = "Kosa la Sintaksia: "
	CmdWasmRuntimeErrorPrefix = "Kosa la Wakati wa Uendeshaji: "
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
	CmdSetSwalangTitle                   = "🌟 Zana ya Kuweka Mazingira ya Swalang 🌟"
	CmdSetSwalangMenuSetPath             = "1. Weka/Sasisha SWALANG_PATH (na ongeza kwenye System PATH)"
	CmdSetSwalangMenuRemovePath          = "2. Ondoa SWALANG_PATH"
	CmdSetSwalangMenuExit                = "3. Toka"
	CmdSetSwalangSelectOptionPrompt      = "\nChagua chaguo (1-3): "
	CmdSetSwalangOptionSetPath           = "1"
	CmdSetSwalangOptionRemovePath        = "2"
	CmdSetSwalangOptionExit              = "3"
	CmdSetSwalangExiting                 = "Inatoka..."
	CmdSetSwalangInvalidOption           = "Chaguo batili."
	CmdSetSwalangPressEnterToExit        = "\nBonyeza Enter ili kutoka..."
	CmdSetSwalangEnterPathPrompt         = "\nWeka njia kamili ya folda yako ya 'bin' ya Swalang.\n[Acha wazi kutumia saraka ya sasa: %s]: "
	CmdSetSwalangExecutableName          = "swalang"
	CmdSetSwalangExecutableNameWindows   = "swalang.exe"
	CmdSetSwalangWindowsOS               = "windows"
	CmdSetSwalangExecutableMissingWarn   = "⚠️  Onyo: Haikuweza kupata '%s' katika %s.\n"
	CmdSetSwalangConfirmPathPrompt       = "Una uhakika unataka kuweka njia hii? (y/n): "
	CmdSetSwalangConfirmYes              = "y"
	CmdSetSwalangOperationCancelled      = "Operesheni imeghairiwa."
	CmdSetSwalangSettingWindowsPath      = "\nInaweka SWALANG_PATH kupitia setx..."
	CmdSetSwalangSetxCommand             = "setx"
	CmdSetSwalangPathVariable            = "SWALANG_PATH"
	CmdSetSwalangSetWindowsPathFailed    = "❌ Imeshindwa kuweka SWALANG_PATH. Jaribu kuendesha kama Msimamizi (Administrator)."
	CmdSetSwalangAddingToUserPath        = "Inaongeza kwenye User PATH..."
	CmdSetSwalangPowerShellCommand       = "powershell"
	CmdSetSwalangPowerShellNoProfile     = "-NoProfile"
	CmdSetSwalangPowerShellCommandFlag   = "-Command"
	CmdSetSwalangAppendUserPathScript    = `$p = [Environment]::GetEnvironmentVariable("PATH", "User"); if ($p -notmatch [regex]::Escape("`
	CmdSetSwalangAppendUserPathScriptMid = `")) { [Environment]::SetEnvironmentVariable("PATH", $p + ";`
	CmdSetSwalangAppendUserPathScriptEnd = `", "User") }`
	CmdSetSwalangAppendUserPathWarn      = "⚠️  SWALANG_PATH iliwekwa, lakini ilishindwa kuongeza kwenye PATH ya kawaida."
	CmdSetSwalangWindowsSuccess          = "✅ Imefanikiwa! Huenda ukahitaji kuanzisha upya terminal au VSCode ili mabadiliko yaanze kufanya kazi."
	CmdSetSwalangRemovingWindowsPath     = "\nInaondoa SWALANG_PATH kutoka kwenye registry..."
	CmdSetSwalangRegCommand              = "REG"
	CmdSetSwalangRegDeleteCommand        = "delete"
	CmdSetSwalangRegEnvironmentKey       = "HKCU\\Environment"
	CmdSetSwalangRegForceFlag            = "/F"
	CmdSetSwalangRegValueFlag            = "/V"
	CmdSetSwalangRemoveWindowsPathFailed = "❌ Imeshindwa kuondoa SWALANG_PATH (huenda haipo)."
	CmdSetSwalangRemoveWindowsPathOK     = "✅ SWALANG_PATH imeondolewa kwa mafanikio."
	CmdSetSwalangBashProfile             = ".bashrc"
	CmdSetSwalangZshProfile              = ".zshrc"
	CmdSetSwalangProfile                 = ".profile"
	CmdSetSwalangUnixSuccess             = "✅ Imefanikiwa! SWALANG_PATH imeongezwa kwenye wasifu wako wa shell."
	CmdSetSwalangUnixSourceHint          = "Endesha 'source ~/.bashrc' (au usanidi wako husika) au anzisha upya terminal yako."
	CmdSetSwalangUnixProfilesMissing     = "❌ Haikuweza kupata .bashrc, .zshrc, au .profile katika saraka yako ya nyumbani."
	CmdSetSwalangUnixEnvHeader           = "\n# Vigezo vya Mazingira vya Swalang\n"
	CmdSetSwalangUnixEnvPathFormat       = "export SWALANG_PATH=\"%s\"\n"
	CmdSetSwalangUnixEnvPathLine         = "export PATH=\"$SWALANG_PATH:$PATH\"\n"
	CmdSetSwalangUnixRemoveManual        = "\n⚠️  Uondoaji wa kiotomatiki kwenye Unix ni mgumu. Tafadhali ondoa mistari ya Swalang mwenyewe kutoka ~/.bashrc au ~/.zshrc."
)

// cmd/interpreter/main.go additional strings
const (
	CmdInterpreterMainModuleFlag              = "-m"
	CmdInterpreterMainModuleNameRequiredError = "swalang: -m inahitaji jina la moduli"
)
