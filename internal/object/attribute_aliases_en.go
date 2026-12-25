//go:build en

package object

// TranslateAttributeName returns the English method name for a localised
// alias. The English build has no aliases.
func TranslateAttributeName(name string) string {
	return name
}
