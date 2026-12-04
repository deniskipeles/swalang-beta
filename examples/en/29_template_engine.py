"""
29 - Template Engine
====================

Goal
----
Render HTML with the built-in ``template`` module, which implements a Jinja-like
syntax:

* ``template.DictLoader`` supplies templates from a dictionary
* ``template.Environment`` configures auto-escaping and error handling
* ``{% extends %}`` and ``{% block %}`` compose layouts
* ``{{ value }}`` interpolates data
* filters such as ``upper``, ``title``, ``join``, ``default``, and ``safe``
* ``template.render_string`` renders a one-off template

Requirement
-----------
The template module uses the cJSON library for its JSON helpers, so the cJSON
shared library must be available.

Run it with::

    ./bin/swalang examples/en/29_template_engine.py
"""

import template

print("--- defining templates ---")

template_store = {
    "base.html": """
<!DOCTYPE html>
<html>
<head><title>{% block title %}Swalang{% endblock %}</title></head>
<body>
  <header><h1>Swalang Portal</h1></header>
  <main>{% block content %}{% endblock %}</main>
</body>
</html>
""",
    "page.html": """
{% extends "base.html" %}

{% block title %}{{ title | title }}{% endblock %}

{% block content %}
  <p>Hello, {{ user | title }}!</p>
  <p>Status: {{ status | upper | default("UNKNOWN") }}</p>
  <ul>
  {% for task in tasks %}
    <li>{{ loop.index }}. {{ task | strip | title }}</li>
  {% else %}
    <li>No tasks.</li>
  {% endfor %}
  </ul>
  <p>Escaped: {{ unsafe }}</p>
  <p>Trusted: {{ unsafe | safe }}</p>
{% endblock %}
""",
}

loader = template.DictLoader(template_store)
environment = template.Environment(
    loader=loader,
    auto_escape=True,
    undefined_errors=True,
)

print("--- rendering a page ---")

context = {
    "title": "dashboard",
    "user": "amani kemboi",
    "status": "active",
    "tasks": ["  write docs  ", "review code", "ship release"],
    "unsafe": "<script>alert('xss')</script>",
}

page = environment.get_template("page.html")
output = page.render(context)
print(output)

# Auto-escaping protects the untrusted value, while the ``safe`` filter
# deliberately bypasses escaping.
assert "&lt;script&gt;" in output
assert "<script>alert" in output

print("\n--- rendering a string directly ---")

message = template.render_string(
    "{{ greeting | upper }}, {{ name | title }}!",
    greeting="habari",
    name="amani",
)
print(message)
assert message == "HABARI, Amani!"

print("\n--- empty loop else branch ---")

empty_output = page.render({
    "title": "empty",
    "user": "guest",
    "status": "idle",
    "tasks": [],
    "unsafe": "none",
})
assert "No tasks." in empty_output
print("empty list rendered the else branch")

print("\ntemplate example complete.")
