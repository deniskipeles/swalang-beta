package vm

import (
	"fmt"
	"os"
)

var debugEnabled = os.Getenv("SWALANG_VM_DEBUG") != ""

func debugf(format string, args ...interface{}) {
	if debugEnabled {
		fmt.Printf(format, args...)
	}
}

func debugln(args ...interface{}) {
	if debugEnabled {
		fmt.Println(args...)
	}
}
