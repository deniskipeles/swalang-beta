//go:build sw

package object

import "github.com/deniskipeles/swalang/internal/constants"

// Swahili exception class aliases. The English names remain available for
// compatibility with imported code.
func registerSwahiliExceptionAliases() {
	aliases := map[string]string{
		"IsipokuwaMsingi":                  constants.BaseException,
		"Isipokuwa":                        constants.Exception,
		"KosaLaNdani":                      constants.InternalError,
		"KosaLaSevaYaNdani":                constants.InternalServerError,
		"KosaLaMshughulikiajiHTTPSambamba": constants.AsyncHTTPHandlerError,
		"KosaLaMfumo":                      constants.OSError,
		"KosaLaKutotekelezwa":              constants.NotImplementedError,
		"KosaLaMwishoWaFaili":              constants.EOFError,
		"KosaLaKufurika":                   constants.OverflowError,
		"KosaLaKughairiwa":                 constants.CancelledError,
		"KosaLaKusimbuaJSON":               constants.JSONDecodeError,
		"KosaLaKusimbaJSON":                constants.JSONEncodeError,
		"KosaLaKiolezo":                    constants.TemplateError,
		"KomeshaMarudio":                   constants.StopIteration,
		"KosaLaMtejaHTTP":                  constants.HTTPClientError,
		"KosaLaSevaHTTP":                   constants.HTTPServerError,
		"KosaLaOmbi":                       constants.RequestError,
		"KosaLaMuda":                       constants.TimeoutError,
		"KosaLaWebSocketImefungwa":         constants.WebSocketClosedError,
		"KosaLaUandishiWebSocket":          constants.WebSocketWriteError,
		"KosaLaUsomajiWebSocket":           constants.WebSocketReadError,
	}

	for swahili, english := range aliases {
		if class, ok := BuiltinExceptionClasses[english]; ok {
			BuiltinExceptionClasses[swahili] = class
		}
	}
}
