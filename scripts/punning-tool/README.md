# Adding puns to RadLex

## Background

For certain workflows, at least as of December 2025, publication of RadLex requires making OWL "puns". 
That's needed to make the logical restictions in RadLex visible in the browsing/display hosting
tools we use, which are:

 - [NCBO Bioportal](https://bioportal.bioontology.org/)
 - scripts at radlex.org, which rely on Bioportal API calls

## Instructions

To create the punned version of RadLex, which is the one to upload to Bioportal (if punning by
us is still needed), run this robot command (altering to take paths of the referenced files into account)::

```sh
robot query --input RadLex.owl --update pun-insert.ru --output RadLex-bioportal.owl  # runs in about 20 seconds.
```
