package main

import (
	"fmt"
	"os"

	"github.com/deniskipeles/swalang/internal/constants"
	"github.com/deniskipeles/swalang/internal/lsp"
)

func main() {
	if err := lsp.Run(os.Stdin, os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, constants.CmdLSPPrefix, err)
		os.Exit(1)
	}
}
