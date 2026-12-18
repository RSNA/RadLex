# Publishing a RadLex release to BioPortal

RadLex releases are published at NCBO BioPortal as the
[RADLEX](https://bioportal.bioontology.org/ontologies/RADLEX) ontology. This
page describes how to prepare and upload a release. It replaces the older
WebProtégé / Java / Protégé-merge process (`Updating_the_Radlex_Lexicon.pdf`).

## Why BioPortal matters beyond BioPortal

[radlex.org](https://radlex.org) has no copy of the ontology. Its term
pages, tree browser and search all fetch data live from the BioPortal
RADLEX ontology:

- Term pages call radlex.org's `/ajax/radlex_util.cfm`, which passes
  BioPortal's class JSON through. The page lists every property in that
  JSON's `properties` field.
- The search box calls `https://data.bioontology.org/search` directly.

So **a new RADLEX submission goes live on radlex.org as soon as BioPortal
finishes processing it**, with no separate deploy step. Always test with the
private test ontology first (see below).

The only things radlex.org keeps itself are the version number shown on the
page (`radlex_version_number` in `application.cfc`) and the download files.

## BioPortal ontologies

| Acronym | Visibility | Purpose |
|---|---|---|
| [RADLEX](https://bioportal.bioontology.org/ontologies/RADLEX) | public | production; radlex.org reads this one |
| [RAD](https://bioportal.bioontology.org/ontologies/RAD) | private | test uploads; radlex.org cannot see it |

Both are administered by RSNA's BioPortal account.

## Steps

### 1. Prepare `RadLex.owl`

The release is the `RadLex.owl` in this repository, on `main`, with
`owl:versionInfo` set to the release number (for example `4.4`). The CI
checks ([TESTING.md](TESTING.md)) should pass.

### 2. Choose the upload file (punning is very likely no longer needed)

**Upload `RadLex.owl` itself, without punning.** Confirm with the RAD test
upload (step 5) that the relationships show. Use the punned file below only
if they don't.

**Background.** RadLex states relationships such as *lung Has_Part
bronchus* as OWL restrictions (`SubClassOf(RID1301, Has_Part some RID1347)`).
BioPortal has historically not displayed restrictions. Up to and including
4.3, the uploaded file therefore had a "pun" added. Each related class is also
declared as an individual of the same IRI, and each restriction is copied as
a direct link between those individuals (`RID1301 Has_Part RID1347`).
BioPortal shows those direct links, and so does radlex.org. Without them,
both lose every relationship row on the term pages. The links don't affect
the class hierarchy.

**Why it's no longer needed.** BioPortal's OWL loader
([ncbo/owlapi_wrapper](https://github.com/ncbo/owlapi_wrapper)) gained a
step in v1.6.0 (August 2026), `generateRelationshipTriples`. For every
named class, it turns the `some` restrictions (and `hasValue` and
cardinality ≥ 1) in its `SubClassOf` and `EquivalentClasses` axioms into
direct links under the property's own IRI. BioPortal's backend
([ncbo/ontologies_linked_data](https://github.com/ncbo/ontologies_linked_data))
has used v1.7.0 since 2026-08-17.

Production BioPortal is running it. EFO, which was uploaded in
November 2026 without punning, has the class *cartilage disease*
(`EFO:0005802`). Its only logical axiom is
`EquivalentTo has_disease_location some cartilage`. BioPortal's Details tab
for that class shows a `has_disease_location → cartilage` row.

Unlike punning, the loader does not also declare classes as individuals.
Class pages show only `owl:Class` as the type, and classes no longer appear
as instances of themselves. The relationship rows on BioPortal and
radlex.org are the same.

The RAD test upload confirms this for RadLex itself. There, lung (RID1301)
should show `Has_Part`, `Part_Of` and `Has_Constitutional_Part`. The RAD
processing log (`GET /ontologies/RAD/admin/log`, ontology admins only) also
records the loader's jar, such as `owlapi-wrapper-1.7.0.jar`. Version 1.6.0
or later extracts the relationships.

**Fallback: the punned file.** If the RAD test shows no relationships,
build the punned upload file as described in
[`scripts/punning-tool/`](../scripts/punning-tool/README.md). From the
repository root:

```sh
robot query --input RadLex.owl \
  --update scripts/punning-tool/pun-insert.ru \
  --output RadLex-bioportal.owl
```

This replaces the old `OWLPunningGenerator.jar` and the Protégé merge.
Against RadLex 4.4-dev it produced the same 155,495 pun triples as the jar
(checked triple for triple). Its output is a single RDF/XML file (about
67 MB) that keeps the ontology IRI `http://radlex.org/RID/RadLex.owl` and has
no imports. Don't commit it.

Uploading the punned file to the current BioPortal does no harm. The pun
and the loader produce the same links, so nothing is duplicated, but classes
would again be listed as instances of themselves.

### 3. Record the current submission settings

Before uploading, save the settings of the current RADLEX submission so they
can be carried forward or deliberately changed. This needs a BioPortal API
key (any account works; your key is on your BioPortal account page):

```sh
curl -sH "Authorization: apikey token=$KEY" \
  'https://data.bioontology.org/ontologies/RADLEX/latest_submission?display=all'
```

The fields that matter most are the preferred-name, synonym, definition,
obsolete-property and obsolete-parent settings ("advanced OWL options" in
the submission form).

Update the settings for these changes made since 4.3:

| What | 4.3 | Now |
|---|---|---|
| Definition property | `http://www.radlex.org/RID/Definition` | `http://purl.obolibrary.org/obo/IAO_0000115` |
| Synonym property | `http://www.radlex.org/RID/Synonym` | `http://www.geneontology.org/formats/oboInOwl#hasExactSynonym` |
| Obsolete parent | check; the 4.3 page appeared to show a `radlex.org` IRI without `www` | `http://www.radlex.org/RID/RID15849` ("Obsolete RadLex Term") |

Every obsolete class also has `owl:deprecated true`, which BioPortal
recognizes on its own.[^deprecated] Keep the obsolete-parent setting anyway; it
covers the same classes.

The old instructions said to "match the prefix URL" in the advanced
options. Nothing in the current file or form corresponds to that, so it can
be ignored.

### 4. Upload to RAD (test)

1. Sign in to BioPortal with the RSNA account, open
   [RAD](https://bioportal.bioontology.org/ontologies/RAD), and choose
   **Add submission**.
2. Fill in the version (for example `4.4`) and the release date, set the
   advanced OWL options from step 3, and upload the file from step 2 as a
   local file.
3. Wait for processing. This has taken up to a working day. Reload
   occasionally, or check from a private window.

### 5. Check the RAD submission

- Preferred names are in **English**. Every class has both an `en` and a
  `de` `rdfs:label`, as in 4.3.
- Definitions and synonyms appear for a class that has them.
- Lung (RID1301) shows `Has_Part`, `Part_Of` and `Has_Constitutional_Part`.
- Obsolete terms are grouped under RID15849 and flagged as obsolete.
- The class count is about 48,000 (47,935 `owl:Class` declarations in 4.4).
- Optional: `GET /ontologies/RAD/admin/log` for errors, and for the
  `owlapi-wrapper-*.jar` version (see step 2).

Have the reviewer look it over before going on.

### 6. Upload to RADLEX (production)

Repeat step 4 on [RADLEX](https://bioportal.bioontology.org/ontologies/RADLEX)
with the same file and settings. radlex.org shows the new content once
processing finishes.

### 7. radlex.org follow-up (radlex.org maintainers)

These changes are in radlex.org's own code, not this repository:

1. Update `radlex_version_number` in `application.cfc`.
2. Add the download zips:
   - `RadLex_Owl<VERSION>.zip` containing `RadLex.owl`.
   - `RadLex_OwlPuns<VERSION>.zip` containing `RadLex<VERSION>.owl` and
     `PunRadLex<VERSION>.owl`, if a separate pun file is still offered.
     `robot query --construct` with the same pattern as `pun-insert.ru`
     produces a standalone pun file.
   - The CSV download from the new BioPortal submission.
3. Update the download links.
4. **Property display filter.** The term-page script (`/js/demo2.js`,
   `getPropertiesArray`) hides properties whose local name is `Definition`,
   `Synonym` or `Preferred_name`, because the template shows those
   separately. With the property changes above, definitions and synonyms
   will also appear as raw rows labelled `IAO_0000115` and
   `hasExactSynonym`, unless those names are added to the filter.

## Open questions

- Is punning still needed? Very likely not (see step 2). The RAD test
  upload settles it.
- What are the exact 4.3 submission settings, especially the obsolete
  parent IRI? See step 3.
- Who on the radlex.org side does step 7?

[^deprecated]: In BioPortal's code ([`ncbo/ontologies_linked_data`](https://github.com/ncbo/ontologies_linked_data), as of commit `33fcb69`, December 2026), a class's `obsolete` flag is read from `owl:deprecated` ([`models/class.rb`](https://github.com/ncbo/ontologies_linked_data/blob/33fcb6915856379b9d6dfd0768487fbbff9a5361/lib/ontologies_linked_data/models/class.rb#L61)), and a submission's obsolete property defaults to `owl:deprecated` ([`models/ontology_submission.rb`](https://github.com/ncbo/ontologies_linked_data/blob/33fcb6915856379b9d6dfd0768487fbbff9a5361/lib/ontologies_linked_data/models/ontology_submission.rb#L40)). The obsolete-parent setting works by adding `owl:deprecated true` to every descendant of the parent ([`submission_obsolete_classes.rb`](https://github.com/ncbo/ontologies_linked_data/blob/33fcb6915856379b9d6dfd0768487fbbff9a5361/lib/ontologies_linked_data/services/submission_process/operations/submission_obsolete_classes.rb#L50-L77), [`utils/triples.rb`](https://github.com/ncbo/ontologies_linked_data/blob/33fcb6915856379b9d6dfd0768487fbbff9a5361/lib/ontologies_linked_data/utils/triples.rb#L95-L99)).
