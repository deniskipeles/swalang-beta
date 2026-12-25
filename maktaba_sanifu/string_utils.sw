"""
Small string helpers used by the standard-library tests.
"""

fafanua reverse(s):
    """Return ``s`` reversed."""
    result = ""
    kwa ch katika s:
        result = ch + result
    rudisha result


fafanua is_palindrome(s):
    """Return True when ``s`` reads the same forwards and backwards."""
    lowered = s.lower()
    rudisha lowered == reverse(lowered)
