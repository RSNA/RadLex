#!/usr/bin/env python3
"""Give a ROBOT markdown diff stable, readable display names.

`make diff` runs this script for you.

When to run it by hand: after generating a markdown diff with `robot diff`
(step 5 of docs/CONTRIBUTING.md) and before committing it or pasting it into
a PR.
It does not run ROBOT itself; it post-processes ROBOT's output, so run it
every time you regenerate the diff, passing the same two ontologies that
were given to `robot diff`:

    git show main:RadLex.owl > tmp/RadLex-main.owl
    robot diff --left tmp/RadLex-main.owl --right RadLex.owl \\
        --format markdown --output docs/changes/my-branch.md
    python3 scripts/relabel_robot_diff.py --left tmp/RadLex-main.owl \\
        --right RadLex.owl docs/changes/my-branch.md

Why: `robot diff --format markdown` names each entity by an rdfs:label taken from
whichever of the two ontologies it happens to consult first, and, when the
entity has several labels (e.g. English and German), by whichever of them it
happens to find first. Both choices are arbitrary and can change whenever the
input files change, so regenerating a diff can rename and reorder its
sections even though the axioms it lists are the same.

This script rewrites the display names deterministically:

* Each entity is named by its label in the RIGHT (newer) ontology, or, if it
  has none there (e.g. it was removed), by its label in the LEFT ontology.
* Within that ontology, an English label (xml:lang "en" or "en-*") is
  preferred, then an untagged label, then any other label; ties go to the
  label that comes first in the file.
* Entities with no label in either ontology keep ROBOT's name.

Names are rewritten in the "### <name> `<IRI>`" section headings and in
every "[<name>](<IRI>)" link outside quoted literals. Quoted literal values
are never changed.

ROBOT sorts sections by its display names (by code point, so "Z" sorts
before "a"), so once the names change the sections are re-sorted the same
way, with the IRI breaking ties. The result is the order ROBOT would have
produced had it chosen these names, and it depends only on the two
ontologies and on which axioms differ. The items within each "#### Removed" /
"#### Added" list keep ROBOT's order, which ROBOT derives from the axioms
themselves rather than from the names. Any text before the first section,
and sections without an IRI (e.g. "### Ontology imports"), are kept as they
are, ahead of the sorted sections.

The diff is rewritten in place unless --output is given.

Requires only the Python standard library. The ontologies must be in
RDF/XML, as RadLex.owl is.
"""

import argparse
import re
import sys
import xml.etree.ElementTree as ET

RDF = "http://www.w3.org/1999/02/22-rdf-syntax-ns#"
RDFS = "http://www.w3.org/2000/01/rdf-schema#"
XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
ABOUT = f"{{{RDF}}}about"
LABEL = f"{{{RDFS}}}label"

# A quoted literal (left untouched) or a markdown link to an IRI.
TOKEN = re.compile(
    r'(?P<literal>"(?:[^"\\]|\\.)*")'
    r"|\[(?P<text>(?:[^\[\]\\]|\\.)*)\]\((?P<iri>[a-z][a-z0-9+.-]*:[^\s()]*)\)",
    re.IGNORECASE,
)
HEADING = re.compile(r"^### (?P<name>.*) `(?P<iri>[^`]+)`\s*$")


def read_labels(path):
    """Map each IRI to its rdfs:label values as (lang, text) pairs in file order.

    Only labels that are direct children of a top-level rdf:about element are
    read, which is where Protégé and OWLAPI write them.
    """
    labels = {}
    depth = 0
    subject = None
    for event, elem in ET.iterparse(path, events=("start", "end")):
        if event == "start":
            depth += 1
            if depth == 2:
                subject = elem.get(ABOUT)
            continue
        if depth == 3 and subject and elem.tag == LABEL and elem.text:
            labels.setdefault(subject, []).append((elem.get(XML_LANG, ""), elem.text))
        depth -= 1
        if depth == 1:
            elem.clear()  # keep memory flat on large files
            subject = None
    return labels


def preferred(candidates):
    """Pick an English label, else an untagged one, else the first remaining."""

    def rank(lang):
        lang = lang.lower()
        if lang == "en" or lang.startswith("en-"):
            return 0
        return 1 if lang == "" else 2

    return min(enumerate(candidates), key=lambda c: (rank(c[1][0]), c[0]))[1][1]


def build_names(left, right):
    names = {iri: preferred(c) for iri, c in left.items()}
    names.update({iri: preferred(c) for iri, c in right.items()})
    return names


def link_text(name):
    return re.sub(r"([\\\[\]])", r"\\\1", name)


def relabel_line(line, names):
    def replace(m):
        if m.group("literal") or m.group("iri") not in names:
            return m.group(0)
        return f"[{link_text(names[m.group('iri')])}]({m.group('iri')})"

    return TOKEN.sub(replace, line)


def process_section(section, names):
    """Relabel a section's heading and the links outside its literals."""
    head, _, body = section.partition("\n")
    m = HEADING.match(head)
    if m and m.group("iri") in names:
        head = f"### {names[m.group('iri')]} `{m.group('iri')}`"
    return (head + "\n" + relabel_line(body, names)).rstrip("\n")


def relabel(markdown, names):
    preamble, sep, rest = markdown.partition("\n### ")
    if not sep:
        return markdown
    sections = re.split(r"\n(?=### )", "### " + rest)
    other, entities = [], []
    for s in sections:
        processed = process_section(s, names)
        m = HEADING.match(processed.split("\n", 1)[0])
        if m:
            entities.append((m.group("name"), m.group("iri"), processed))
        else:
            other.append(processed)
    entities.sort(key=lambda e: (e[0], e[1]))
    body = "\n\n\n".join(other + [e[2] for e in entities])
    return preamble.rstrip("\n") + "\n\n" + body + "\n\n"


def main(argv=None):
    parser = argparse.ArgumentParser(
        description=__doc__.split("\n\n")[0],
        epilog="See the module docstring for details.",
    )
    parser.add_argument("--left", required=True, help="ontology given to robot diff --left")
    parser.add_argument("--right", required=True, help="ontology given to robot diff --right")
    parser.add_argument("diff", help="markdown file written by robot diff --format markdown")
    parser.add_argument("-o", "--output", help="where to write the result (default: rewrite DIFF)")
    args = parser.parse_args(argv)

    names = build_names(read_labels(args.left), read_labels(args.right))
    with open(args.diff, encoding="utf-8") as f:
        result = relabel(f.read(), names)
    with open(args.output or args.diff, "w", encoding="utf-8") as f:
        f.write(result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
