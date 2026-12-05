"""
Small string helpers used by the standard-library tests.
"""

def reverse(s):
    """Return ``s`` reversed."""
    result = ""
    for ch in s:
        result = ch + result
    return result


def is_palindrome(s):
    """Return True when ``s`` reads the same forwards and backwards."""
    lowered = s.lower()
    return lowered == reverse(lowered)
