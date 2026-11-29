# Adding puns to RadLex

## Background

Up to and including RadLex 4.3 (December 2025), the file uploaded to
[NCBO BioPortal](https://bioportal.bioontology.org/) had OWL "puns" added.
Each related class was also declared as an individual, and each restriction
was copied as a direct link between those individuals. BioPortal didn't
display restrictions, so without the puns the relationships in RadLex
(`Has_Part`, `Part_Of`, …) didn't appear on BioPortal or on radlex.org,
whose term pages are built from BioPortal API calls.

**This is very likely no longer needed.** Since August 2026, BioPortal's OWL
loader extracts those relationships from restrictions itself. The RAD test
upload is the final confirmation. See
[docs/BIOPORTAL.md](../../docs/BIOPORTAL.md), step 2, for the evidence and
for when to use this tool. It is kept as a fallback.

## Instructions

To create the punned version of RadLex, run this ROBOT command from the
repository root. It takes about 20 seconds:

```sh
robot query --input RadLex.owl \
  --update scripts/punning-tool/pun-insert.ru \
  --output RadLex-bioportal.owl
```

This reproduces the output of the old `OWLPunningGenerator.jar`, without the
Protégé merge step. Don't commit the output file.
