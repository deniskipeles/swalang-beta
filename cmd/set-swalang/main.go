package main

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"

	"github.com/deniskipeles/pylearn/internal/constants"
)

func main() {
	reader := bufio.NewReader(os.Stdin)

	fmt.Println(constants.CmdSetSwalangBannerLine)
	fmt.Println(constants.CmdSetSwalangTitle)
	fmt.Println(constants.CmdSetSwalangBannerLine)
	fmt.Println(constants.CmdSetSwalangMenuSetPath)
	fmt.Println(constants.CmdSetSwalangMenuRemovePath)
	fmt.Println(constants.CmdSetSwalangMenuExit)
	fmt.Print(constants.CmdSetSwalangSelectOptionPrompt)

	opt, _ := reader.ReadString('\n')
	opt = strings.TrimSpace(opt)

	switch opt {
	case constants.CmdSetSwalangOptionSetPath:
		setupPath(reader)
	case constants.CmdSetSwalangOptionRemovePath:
		removePath()
	case constants.CmdSetSwalangOptionExit:
		fmt.Println(constants.CmdSetSwalangExiting)
		os.Exit(0)
	default:
		fmt.Println(constants.CmdSetSwalangInvalidOption)
	}

	fmt.Println(constants.CmdSetSwalangPressEnterToExit)
	reader.ReadString('\n')
}

func setupPath(reader *bufio.Reader) {
	currentDir, _ := os.Getwd()
	fmt.Printf(constants.CmdSetSwalangEnterPathPrompt, currentDir)

	inputPath, _ := reader.ReadString('\n')
	inputPath = strings.TrimSpace(inputPath)

	targetPath := currentDir
	if inputPath != "" {
		targetPath = inputPath
	}

	targetPath, _ = filepath.Abs(targetPath)

	// Verify the executable exists in the target path
	exeName := constants.CmdSetSwalangExecutableName
	if runtime.GOOS == constants.CmdSetSwalangWindowsOS {
		exeName = constants.CmdSetSwalangExecutableNameWindows
	}

	if _, err := os.Stat(filepath.Join(targetPath, exeName)); os.IsNotExist(err) {
		fmt.Printf(constants.CmdSetSwalangExecutableMissingWarn, exeName, targetPath)
		fmt.Print(constants.CmdSetSwalangConfirmPathPrompt)
		ans, _ := reader.ReadString('\n')
		if strings.ToLower(strings.TrimSpace(ans)) != constants.CmdSetSwalangConfirmYes {
			fmt.Println(constants.CmdSetSwalangOperationCancelled)
			return
		}
	}

	if runtime.GOOS == constants.CmdSetSwalangWindowsOS {
		setWindowsEnv(targetPath)
	} else {
		setUnixEnv(targetPath)
	}
}

func removePath() {
	if runtime.GOOS == constants.CmdSetSwalangWindowsOS {
		removeWindowsEnv()
	} else {
		removeUnixEnv()
	}
}

// --- Windows Implementation ---

func setWindowsEnv(targetPath string) {
	fmt.Println(constants.CmdSetSwalangSettingWindowsPath)
	cmd := exec.Command(constants.CmdSetSwalangSetxCommand, constants.CmdSetSwalangPathVariable, targetPath)
	if err := cmd.Run(); err != nil {
		fmt.Println(constants.CmdSetSwalangSetWindowsPathFailed)
		return
	}

	// Add to PATH
	fmt.Println(constants.CmdSetSwalangAddingToUserPath)
	pathCmd := exec.Command(constants.CmdSetSwalangPowerShellCommand, constants.CmdSetSwalangPowerShellNoProfile, constants.CmdSetSwalangPowerShellCommandFlag,
		constants.CmdSetSwalangAppendUserPathScript+targetPath+constants.CmdSetSwalangAppendUserPathScriptMid+targetPath+constants.CmdSetSwalangAppendUserPathScriptEnd)

	if err := pathCmd.Run(); err != nil {
		fmt.Println(constants.CmdSetSwalangAppendUserPathWarn)
	} else {
		fmt.Println(constants.CmdSetSwalangWindowsSuccess)
	}
}

func removeWindowsEnv() {
	fmt.Println(constants.CmdSetSwalangRemovingWindowsPath)
	cmd := exec.Command(constants.CmdSetSwalangRegCommand, constants.CmdSetSwalangRegDeleteCommand, constants.CmdSetSwalangRegEnvironmentKey, constants.CmdSetSwalangRegForceFlag, constants.CmdSetSwalangRegValueFlag, constants.CmdSetSwalangPathVariable)
	if err := cmd.Run(); err != nil {
		fmt.Println(constants.CmdSetSwalangRemoveWindowsPathFailed)
	} else {
		fmt.Println(constants.CmdSetSwalangRemoveWindowsPathOK)
	}
}

// --- Unix (Linux/macOS) Implementation ---

func setUnixEnv(targetPath string) {
	home, _ := os.UserHomeDir()
	rcFiles := []string{constants.CmdSetSwalangBashProfile, constants.CmdSetSwalangZshProfile, constants.CmdSetSwalangProfile}

	success := false
	for _, file := range rcFiles {
		rcPath := filepath.Join(home, file)
		if _, err := os.Stat(rcPath); err == nil {
			appendUnixEnv(rcPath, targetPath)
			success = true
		}
	}

	if success {
		fmt.Println(constants.CmdSetSwalangUnixSuccess)
		fmt.Println(constants.CmdSetSwalangUnixSourceHint)
	} else {
		fmt.Println(constants.CmdSetSwalangUnixProfilesMissing)
	}
}

func appendUnixEnv(rcPath, targetPath string) {
	f, err := os.OpenFile(rcPath, os.O_APPEND|os.O_WRONLY, 0644)
	if err != nil {
		return
	}
	defer f.Close()

	f.WriteString(constants.CmdSetSwalangUnixEnvHeader)
	f.WriteString(fmt.Sprintf(constants.CmdSetSwalangUnixEnvPathFormat, targetPath))
	f.WriteString(constants.CmdSetSwalangUnixEnvPathLine)
}

func removeUnixEnv() {
	fmt.Println(constants.CmdSetSwalangUnixRemoveManual)
}
