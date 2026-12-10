package main

import (
	"fmt"
	"os"

	"github.com/deniskipeles/pylearn/internal/constants"
	"github.com/deniskipeles/pylearn/internal/lsp"
)

func main() {
	if err := lsp.Run(os.Stdin, os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, constants.CmdLSPPrefix, err)
		os.Exit(1)
	}
}
