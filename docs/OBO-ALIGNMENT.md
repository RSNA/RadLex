# RadLex alignment with OBO, BFO and RO

**Status:** Draft for discussion by the RadLex maintainers
**Last updated:** 2026-12-28

## Purpose

This document proposes how RadLex can become more interoperable with other biomedical ontologies, particularly those that follow [OBO Foundry](https://obofoundry.org/) conventions. It answers four questions:

1. How should RadLex refer to upper-level classes, such as those in BFO?
2. How should RadLex handle domain concepts, such as anatomical structures, that OBO ontologies also model?
3. How should RadLex refer to shared relations, such as `part of` from RO?
4. What should RadLex IRIs look like?

**This is not a commitment to join the OBO Foundry.** The aim is compatibility. Membership would be a separate decision, discussed under [If RadLex later joins OBO](#if-radlex-later-joins-obo).

## Why align with OBO

**OBO ontologies already cover much of the ground RadLex touches.** RadLex can link to that work, or learn from it, instead of modeling the same things independently:

| RadLex area | Relevant OBO ontologies |
|---|---|
| Anatomy | Uberon |
| Diseases | Mondo, Human Disease Ontology (DOID) |
| Clinical and imaging findings | Human Phenotype Ontology (HPO) |
| Descriptors, such as shape, size and texture | Phenotype and Trait Ontology (PATO) |
| Procedures and imaging methods | Medical Action Ontology (MAxO), Ontology for Biomedical Investigations (OBI), Biological Imaging Methods Ontology (FBbi) |
| Contrast agents and other substances | ChEBI |
| Units of measurement | Units of Measurement Ontology (UO) |
| Reports and their parts | Information Artifact Ontology (IAO) |

Coverage and level of detail will vary, and few of these were designed for radiology. Each area needs its own review, and RadLex should keep its own terms where they serve radiology better.

Alignment also offers other benefits:

- **A head start on anatomy.** RadLex anatomy appears to derive partly from the Foundational Model of Anatomy (FMA). Uberon has FMA cross-references on thousands of its terms, which could help map RadLex to it.
- **Easier data integration.** Shared terms and relations make it simpler to connect imaging data with disease, phenotype and genomic data annotated with OBO ontologies.
- **Better quality checks.** BFO's distinctions and RO's logical characteristics let a reasoner find modeling errors that are hard to spot by hand.
- **Existing tools and conventions.** OBO has established practices for identifiers, definitions, term retirement and releases, supported by tools such as ROBOT and the Ontology Development Kit.
- **More reuse of RadLex.** Radiology is RadLex's distinctive contribution. Following shared conventions makes that content easier for other ontologies to adopt.

## Requirements

- **RadLex stands alone.** Users can open and use RadLex without loading or consulting any other ontology.
- **RadLex reuses what exists.** It does not redefine established terms or depart from OBO and BFO practice without a reason.
- **Existing RadLex codes keep working.** Codes such as `RID39224` are stored in external systems and never change.

The first two requirements are compatible. Standing alone depends on what the release file contains, not on who owns the IRIs in it. If the file includes the label, definition and axioms of each external term, no other ontology is needed.

## Summary

| Question | Recommendation |
|---|---|
| Upper-level classes | Include a small set of BFO classes in the RadLex release, with their original IRIs |
| Domain concepts also in OBO | Keep RadLex classes and IDs, and map them to the OBO classes |
| Relations | Use RO relations with their original IRIs where the meaning matches; keep RadLex properties for the rest |
| IRI pattern | `http://radlex.org/ontology/RADLEX_0039224`, written as the CURIE `RADLEX:0039224` |
| Legacy codes | Keep `RID39224` as an annotation on every class |

## 1. Upper-level classes

### Recommendation

Include the BFO classes that RadLex needs, using their original IRIs. For each one, include its:

- label and definition
- superclass
- relevant disjointness axioms
- source, given with `rdfs:isDefinedBy`

```turtle
@prefix obo:  <http://purl.obolibrary.org/obo/> .
@prefix owl:  <http://www.w3.org/2002/07/owl#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .

obo:BFO_0000040 a owl:Class ;
    rdfs:label "material entity" ;
    obo:IAO_0000115 "(definition text from BFO)" ;
    rdfs:subClassOf obo:BFO_0000004 ;
    rdfs:isDefinedBy obo:bfo.owl .
```

### Guidelines

- **Keep the set small.** Import only the classes that RadLex classes sit under, probably 10 to 15.
- **Keep existing RadLex classes.** Place them under BFO classes. Use `owl:equivalentClass` only where the meanings are identical.
- **Do not force difficult branches.** "Clinical finding", for example, could mean a disorder, an observation or a statement about one. Leave such branches directly under the RadLex root until their meaning is settled.
- **Add BFO one branch at a time, with a reasoner running.** Disjointness axioms are likely to expose existing modeling errors.
- **Use the unversioned ontology IRI in `rdfs:isDefinedBy`.** Record the imported version in the ontology header. The annotation is documentation only; it has no effect on reasoning.

### Alternatives considered

| Alternative | Why not |
|---|---|
| Create RadLex IRIs for BFO terms, with xrefs to the originals | Xrefs have no logical meaning, so reasoners would treat the two terms as unrelated. Adding `owl:equivalentClass` would fix that, but brings the BFO IRI back along with a duplicate to maintain. |
| Use `owl:imports` in the release | Users would depend on other files being available. |
| Use COB instead of BFO | [COB](https://obofoundry.org/COB/) is simpler and BFO-compatible, but its repository describes it as experimental. It is worth revisiting. |

## 2. Domain concepts shared with OBO

Many RadLex concepts, such as anatomical structures and diseases, are also modeled in OBO ontologies. These need a different policy from upper-level classes, because they are what RadLex users annotate and code with.

### Recommendation

**If users would code with a concept, it gets a RadLex class and ID, mapped to the OBO class.** This applies even when a good OBO class already exists.

| Case | Policy |
|---|---|
| Already in both RadLex and OBO | Keep the RadLex class and ID, and add a reviewed mapping |
| New to RadLex, and users would code with it | Create a RadLex class, with its OBO mapping from the start |
| New to RadLex, but needed only inside definitions or axioms | Include the OBO class with its original IRI, as for upper-level classes |
| Missing from OBO, and not specific to radiology | Create a RadLex class, and suggest the term to the relevant OBO ontology |

The reasons are:

- **Users need one set of codes.** Mixing RadLex IDs with those of several other ontologies would make RadLex harder to use.
- **Similar labels can hide different meanings.** Uberon, for example, covers many species, while RadLex describes human anatomy.
- **RadLex needs control of its own content.** If an OBO ontology merges, retires or moves a class, RadLex codes and hierarchy should not change as a result.

There is precedent within OBO: Mondo keeps its own disease classes and maps them to other disease ontologies.

This policy can change by area. RadLex could later adopt OBO classes directly for an area such as units of measurement, if a review shows that their coverage and meaning fit.

### Mapping relations

RadLex supports these five SKOS mapping relations, and no others. In particular, `skos:mappingRelation`, their abstract parent, is not used directly.

| Relation | The other concept is | Use in RadLex |
|---|---|---|
| `skos:exactMatch` | The same in meaning | Preferred |
| `skos:closeMatch` | Similar enough to be interchangeable for some uses, but not all | Allowed, ideally with a note |
| `skos:broadMatch` | Broader than the RadLex concept | Discouraged |
| `skos:narrowMatch` | Narrower than the RadLex concept | Discouraged |
| `skos:relatedMatch` | Associated, but neither broader nor narrower | Discouraged |

- **Prefer a new class to a broad, narrow or related match.** Create a RadLex class that matches the external concept exactly, and state how it relates to the existing class, for example with `rdfs:subClassOf` or a part-of relation. This records the actual relationship, which a SKOS relation only hints at. Use the discouraged relations only where a new class is not practical, for example because the external concept is out of scope for RadLex.
- **Say what makes a close match inexact.** Each `skos:closeMatch` should ideally have a note, as an `rdfs:comment` annotation on the mapping itself. The build copies it to the `comment` column of the SSSOM file.
- **Generate `oboInOwl:hasDbXref` from exact matches.** Xrefs are still the most common form of mapping in OBO, and many tools look for them. They do not say what kind of match they represent, so editors should not write them by hand as mappings. An xref without a matching `skos:exactMatch` is one that has not been confirmed as exact; see [Existing cross-references](#existing-cross-references).
- **Do not use `owl:equivalentClass` in the main release.** One wrong mapping could introduce errors throughout both hierarchies. A separate, optional bridge file could serve users who want to reason across ontologies.
- **Keep definitions consistent.** For an exact match, adopt the OBO definition with attribution, or record why the RadLex definition differs.

### Existing cross-references

**This section is a tentative proposal.** RadLex already has about 38,950 cross-references, as `RID:ExternalRefID` values on classes. About 34,250 of them are to the FMA. They do not say how closely the two concepts match, and most have not been reviewed.

No SKOS relation means "not yet reviewed". Even `skos:relatedMatch` makes a claim, and SKOS does not allow it alongside `skos:exactMatch`. The proposal is therefore to use `hasDbXref` until a match has been reviewed:

1. **Convert the existing values to `hasDbXref`,** using Bioregistry prefixes. Labels of the target concepts, recorded on some values with `RID:name` and `RID:UMLS_Term`, need to be kept or deliberately dropped.
2. **When a match is confirmed as exact, replace the xref with `skos:exactMatch`.** The build adds the xref back in the release.
3. **When a match is not exact, remove the xref,** because many tools read xrefs as equivalents. Then follow the preferences under [Mapping relations](#mapping-relations): usually a new class with an exact match, or `skos:closeMatch` with a note.

**Most FMA xrefs are probably exact.** In December 2026 we compared all 34,256 of them with FMA 5.1.0:

| RadLex label compared with the FMA term | Xrefs | Share |
|---|---|---|
| Same label, ignoring case and punctuation | 32,989 | 96.3% |
| Match through a synonym | 763 | 2.2% |
| Same words in a different order | 123 | 0.4% |
| No name match | 318 | 0.9% |
| Code not in FMA 5.1.0 | 63 | 0.2% |

An AI agent (Claude) then judged a sample of 200, weighted towards the groups most likely to have problems. It found no errors among 100 with the same label. Of 100 matched by synonym or with no name match, 88 looked exact, 6 were uncertain, and 6 were not exact or were wrong. That suggests that roughly 45 to 105 of the xrefs in those two groups are not exact, so step 3 should not add many classes. These judgments need review by someone with anatomy expertise, and they say nothing about the roughly 4,700 xrefs to other vocabularies.

**FMA xrefs with the same label could therefore be confirmed in bulk:**

- **First, check a larger random sample.** For example, if 300 random xrefs contain no errors, the error rate is probably below 1%.
- **Leave out codes shared by several live classes, and terms that the FMA has deprecated.**
- **Record these mappings as matched by label,** not as manual curation, so that users can tell them apart.
- **Review the rest one by one.** There are about 1,270, plus those left out above.

This conversion does not depend on the IRI migration. The release notes should warn that most xrefs are unreviewed.

**Properties.** Keep `RID:ExternalRefID` as a parent property with no values of its own, and make `hasDbXref` and the SKOS mapping relations its subproperties. `RID:mapping_term` already plays this role for synonyms. Do not make `skos:exactMatch` a subproperty of `hasDbXref`: that would assert a relation between two external properties, which `AGENTS.md` rules out.

Keep the definition of `hasDbXref` from the [OBO Metadata Ontology](https://obofoundry.org/ontology/omo.html) (OMO), and describe RadLex's usage in a comment:

```turtle
oboInOwl:hasDbXref a owl:AnnotationProperty ;
    rdfs:label "has cross-reference"@en ;
    obo:IAO_0000115 "An annotation property that links an ontology entity or a statement to a prefixed identifier or URI."@en ;
    rdfs:comment "Imported from OMO. In RadLex, a value on a class identifies a related, possibly equivalent, concept in another vocabulary. The match has not been confirmed as exact unless skos:exactMatch is also given for the same concept."@en ;
    rdfs:subPropertyOf RID:ExternalRefID .
```

This is RadLex's own policy. We found no OBO rule for converting xrefs to SKOS, but [SSSOM](https://mapping-commons.github.io/sssom/spec-model/) describes `hasDbXref` in similar terms: "two terms are related in some way".

**Other cases to expect:**

| Case | Example in RadLex | Handling |
|---|---|---|
| The target is broader or narrower | A2 segment of the anterior cerebral artery, and the FMA's postcommunicating part ([#58](https://github.com/RSNA/RadLex/issues/58)) | Add a class for the target with an exact match, and relate the two classes. Otherwise, `skos:broadMatch` or `skos:narrowMatch` |
| The target is similar or associated | `RID10003` oropharynx and `RID11174` oropharyngeal have the same UMLS code | Keep the exact match on one class. For the other, state its relation to that class, or use `skos:closeMatch` with a note |
| The code is wrong | `RID10349` computed radiography and `RID11808` chromium both have `UMLS:C0008574` | Correct it, or remove it from the wrong class. [#96](https://github.com/RSNA/RadLex/issues/96) lists the known cases |
| Several live classes share a code | 165 codes, 90 of them from the FMA | Review these first. They may show duplicate classes, broader matches or errors. [#97](https://github.com/RSNA/RadLex/issues/97) lists most of the FMA pairs |
| A class has several codes from one vocabulary | 231 classes for Talairach and 86 for Freesurfer | Check whether the targets are parts of the structure |
| The value is not a valid CURIE | 68 values, mostly `JHU_` names with spaces | Fix before converting |
| The vocabulary is not in Bioregistry | To be checked, for example `ANAT_LOC` | Register a prefix, or define one locally |
| The target code has been retired | 63 codes are not in FMA 5.1.0, and 44 are for terms that the FMA has deprecated. Other vocabularies are still to be checked | Use its replacement, or remove it |
| The match was reviewed but not settled | None yet | Keep the xref and record the review |

### Workflow

Editors add mappings in Protégé, as annotations whose value is a CURIE. The build does the rest.

**Values are CURIEs in the edit file, for `hasDbXref` and all the SKOS mapping relations.** They are plain text, such as `"UBERON:0035933"`, with no language tag. Using one format means that editors can change a value from one property to another without rewriting it. In the release, `hasDbXref` values stay as CURIEs, which is the OBO convention, and SKOS values become IRIs. RadLex should not declare an `rdfs:range` on these properties, since the value type differs between the two files.

| Step | Example |
|---|---|
| 1. An editor adds a mapping | `skos:exactMatch "UBERON:0035933"` |
| 2. The build checks the relation, prefix and ID | `UBERN:0035933` fails |
| 3. The build converts the CURIE to an IRI | `http://purl.obolibrary.org/obo/UBERON_0035933` |
| 4. The build adds an xref for each exact match | `hasDbXref "UBERON:0035933"` |
| 5. The build exports all mappings, including unconfirmed xrefs with `oboInOwl:hasDbXref` as the predicate | `RadLex.sssom.tsv` |

[SSSOM](https://mapping-commons.github.io/sssom/) is a tab-separated format for sharing mappings. Each row holds one mapping and states how it was made. The build records "manual curation" unless an editor has annotated the mapping otherwise.

**Prefixes are checked against [Bioregistry](https://bioregistry.io/),** so mappings are not limited to OBO ontologies. For example, it recognizes `SNOMEDCT_US:`, `SCTID:` and `SNOMEDCT:` as SNOMED CT. The build should also:

- **Keep a short list of approved vocabularies.** Bioregistry covers far more than RadLex needs, so a typing error could match an unrelated prefix.
- **Write one prefix per vocabulary in releases,** whichever synonym the editor used.
- **Use Bioregistry's RDF IRI format, not its default web link.** For SNOMED CT, these are `http://snomed.info/id/…` and a BioPortal page. Some vocabularies, including UMLS and ICD-10-CM, have no RDF format listed, so RadLex would need to choose one before approving them.
- **Require seven digits for OBO IDs that use them.** Bioregistry's own pattern for Uberon accepts any number of digits.
- **Use a fixed version of Bioregistry,** so that builds are repeatable.

These checks cannot detect a valid ID for the wrong concept. Mappings still need review, helped by comparing labels with the source ontology.

**For bulk mapping,** review candidates in a spreadsheet and load the approved ones with a ROBOT template. Keep a list of rejected candidates so that they are not reviewed again.

## 3. Relations

### Recommendation

Review each RadLex property and handle it as follows:

| Existing RadLex property | Action |
|---|---|
| Same meaning as an RO relation | Use the RO relation and retire the RadLex property |
| Narrower than an RO relation, such as a specific kind of parthood | Keep it as a subproperty of the RO relation |
| No RO counterpart | Keep it as a RadLex property |

Include each RO relation with its original IRI, label, definition and logical characteristics, as for BFO classes.

### Guidelines

- **Use `BFO_0000050` for `part of`.** Despite its IRI, it is the parthood relation that RO and other OBO ontologies use. BFO 2020 has separate, time-aware parthood relations, which RadLex should not mix in. Give RO as its source in `rdfs:isDefinedBy`.
- **Check that logical characteristics survive extraction.** Some methods, such as MIREOT, can drop transitivity, inverses and property chains.
- **Do not generate inverse statements automatically.** "Every A is part of some B" does not imply "every B has some A as part".

## 4. IRIs

### Current problems

- The ontology IRI and class IRIs use different hosts: `http://radlex.org/RID/RadLex.owl` and `http://www.radlex.org/RID/RID0`.
- Class IRIs identify RadLex three times, as `radlex.org`, `RID/` and `RID`.
- Local IDs do not follow the OBO pattern of a prefix, an underscore and a zero-padded number.

### Recommendation

Give each part of the IRI one job:

| Part | Job | Current | Proposed |
|---|---|---|---|
| Host | Who owns it | `www.radlex.org` | `radlex.org` |
| Path | What kind of resource it is, and where to route it | `RID/` | `ontology/` |
| Local ID | Which term it is | `RID39224` | `RADLEX_0039224` |

| Item | Pattern |
|---|---|
| Term IRI | `http://radlex.org/ontology/RADLEX_0039224` |
| Ontology IRI | `http://radlex.org/ontology/RadLex.owl` |
| Version IRI | `http://radlex.org/ontology/releases/YYYY-MM-DD/RadLex.owl` |

The rules for local IDs are:

- **Keep the existing number,** padded to seven digits. `RID39224` becomes `RADLEX_0039224`, so the mapping can be computed.
- **Give RadLex properties numeric IDs too,** from a reserved range.
- **Use `RADLEX_`, not `RID_`.** `RID_0039224` and `RID39224` are easy to confuse, which would cause silent mismatches when data is joined.

**The current rule applies until the migration.** New classes keep using `http://www.radlex.org/RID/RIDnnnnn` IRIs until the release that changes all IRIs. `AGENTS.md` and `docs/CONTRIBUTING.md` should be updated as part of that change.

### Codes and CURIEs

| Form | Example | Use |
|---|---|---|
| Legacy code | `RID39224` | Stored in external systems; kept on every class in the `RadLexID` annotation |
| CURIE | `RADLEX:0039224` | Papers, xrefs, mapping tables and queries |
| IRI | `http://radlex.org/ontology/RADLEX_0039224` | RDF and OWL |

Systems that store a coding system and a code separately, such as RadLex with `RID39224`, are unaffected. `RADLEX:RID39224` is not a valid CURIE under this scheme.

### Prefixes

```turtle
@prefix RADLEX: <http://radlex.org/ontology/RADLEX_> .
@prefix rlx:    <http://radlex.org/ontology/> .
```

- **`RADLEX:` is the public prefix.** It is always uppercase. The trailing underscore is intentional: OBO prefixes work the same way, so `GO:0050918` expands to `http://purl.obolibrary.org/obo/GO_0050918`.
- **`rlx:` is internal.** It only makes files easier to read, as `obo:` does in OBO files. Tools cannot abbreviate names that begin with a digit in some formats, so they write `rlx:RADLEX_0039224` instead.
- **`RID:` is for legacy IRIs only.** It expands to `http://www.radlex.org/RID/` and appears only in the mapping file.

Do not publish `RADLEX:` before the new IRIs are released. Otherwise the same prefix would refer to two different schemes.

### Migration

**Prerequisite:** [#14](https://github.com/RSNA/RadLex/issues/14) must be resolved first. Two classes, `RadLex_term` and `Non-RadLex_term`, have word IRIs instead of RID numbers, so they would fail step 2.

1. Confirm that no class or property IRI lacks `www`. None does as of December 2026.
2. Confirm that every legacy class ID is `RID` followed by at most seven digits, and that no two IDs share a number.
3. Change the ontology, class and property IRIs together, in one major release.
4. Map RadLex properties replaced by RO relations directly to the RO IRI. Do not create new RadLex IRIs for them.
5. Publish a mapping file with the old IRI, new IRI and legacy code for each term.
6. Redirect old IRIs permanently to the new ones.
7. Request an update to the `radlex` entry in [Bioregistry](https://bioregistry.io/radlex). It currently accepts only IDs in the form `RID39224`, so `RADLEX:0039224` would be treated as invalid.

## Release files

| File | Contents | Audience |
|---|---|---|
| `RadLex.owl` | RadLex and all included external terms, with no `owl:imports` | Most users |
| `RadLex-base.owl` | RadLex's own axioms only | Ontologies that import RadLex |
| `RadLex-simple.owl` (optional) | RadLex without the BFO layer | Browsing and pick lists |
| `RadLex.sssom.tsv` | Mappings from RadLex to other vocabularies | Data integration |

The main file keeps its current name, `RadLex.owl`, so that existing downloads and scripts keep working. The other files follow the same capitalization.

Editors work with separate import modules, which are merged at release. The [Ontology Development Kit](https://oboacademy.github.io/obook/reference/release-artefacts) supports this workflow.

### Licenses of included content

| Source | License in the OBO registry | Attribution |
|---|---|---|
| BFO | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | Required |
| RO | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Not required, but good practice |

Credit both in the ontology header and the release notes. For BFO, name the source, link to its license and say that RadLex includes only a subset. Check the license of any other ontology before including its content.

### SNOMED CT identifiers

RadLex can include SNOMED CT International Edition identifiers as cross-references. SNOMED International's free [Global Patient Set](https://www.snomed.org/gps) (GPS) has covered [every International Edition concept](https://docs.snomed.org/implementation-guides/gps-implementation-guide/global-patient-set-content) since 2026, and its guide [permits storing and exchanging the identifiers](https://docs.snomed.org/implementation-guides/gps-implementation-guide/technical-application) in any country, without a SNOMED CT license. The guide does not mention publishing mappings specifically; this is our reading of those permitted uses.

- **Include identifiers only.** Do not copy SNOMED CT hierarchies, relationships or definitions, which need a SNOMED CT license. The GPS itself is under [CC BY-ND 4.0](https://creativecommons.org/licenses/by-nd/4.0/), so do not redistribute a modified version of it.
- **Credit SNOMED International** in the ontology header and the release notes.
- **Check codes with extension-format identifiers.** The GPS does not include national extensions, but a concept that moves from an extension to the International Edition keeps its identifier, so the format alone does not show which it is. Of the 551 `SNOMEDCT` values now in RadLex, 511 have International Edition identifiers. The other 40 have extension-format identifiers, and all 40 are in the July 2026 International Edition.

## Tool configuration

### Protégé

Use these New Entities preferences:

| Setting | Value |
|---|---|
| Specified IRI | `http://radlex.org/ontology` |
| Followed by | `/` |
| End with | Auto-generated ID |
| Auto-ID prefix | `RADLEX_` |
| Digit count | `7` |

Do not use `http://radlex.org/ontology/RADLEX_` as the specified IRI. Protégé inserts a separator after any base IRI that does not end in `/` or `#`.

Use version 5.6.6 or later, which can use Bioregistry to turn CURIEs in annotations into links.

### ROBOT

**Reading CURIEs.** ROBOT does not use prefixes declared in the ontology file to read CURIEs on the command line. Supply them with `--prefix`.

**Writing prefixes.** `extract` and `filter` create a new ontology and lose the declared prefixes. `merge` keeps only those of its first input. ROBOT may then write `ontology:` in place of `rlx:`, and OBO-format files get IDs such as `ontology:RADLEX_0039224`. Restore both prefixes with `--add-prefix` at the end of every release target.

This example does both:

```sh
robot --prefix "RADLEX: http://radlex.org/ontology/RADLEX_" \
  extract --method BOT --input RadLex.owl --term RADLEX:0039224 \
  convert \
    --add-prefix "RADLEX: http://radlex.org/ontology/RADLEX_" \
    --add-prefix "rlx: http://radlex.org/ontology/" \
    --output RadLex-module.owl
```

Chain the steps in one command, as shown. If the output of `extract` is saved as RDF/XML first, that file already declares `ontology:`, and adding `rlx:` afterwards does not replace it.

**Checking releases.** Fail the build if `xmlns:ontology=` appears in an RDF/XML release file.

**Avoiding prefix conflicts.** Do not declare a second prefix for `http://radlex.org/ontology/`, because RDF/XML output keeps only one. Do not rely on the default (empty) prefix, because ROBOT resets it.

These ROBOT behaviors were tested with version 1.9.11 on a small sample ontology. The mapping workflow was tested the same way, with Bioregistry 0.16.4. The Protégé settings and link behavior are based on its source code and should be confirmed in the application.

## Proposed sequence

1. Set up the release files and tool configuration, building on the work to separate the edit file from the released file ([#87](https://github.com/RSNA/RadLex/issues/87)), convert the edit file to OWL Functional Syntax ([#89](https://github.com/RSNA/RadLex/issues/89)) and build releases in CI ([#90](https://github.com/RSNA/RadLex/issues/90)).
2. Review RadLex properties against RO.
3. Migrate IRIs and adopt the matching RO relations in one major release.
4. Add the BFO layer, one branch at a time.
5. Add mappings one area at a time, starting with anatomy.

Reviewing the properties before the migration avoids creating new IRIs for properties that are about to be retired. Steps 4 and 5 do not change any RadLex IRIs, so they can overlap and be spread over several releases.

## If RadLex later joins OBO

The recommendations on classes, relations and mappings would still apply. Three things would need attention:

- **IRIs.** OBO term IRIs take the form `http://purl.obolibrary.org/obo/RADLEX_0039224`, and the prefix must be [allocated by OBO](https://obofoundry.org/id-policy). Joining would probably mean a second IRI migration. The numbers and the `RADLEX:0039224` CURIEs would stay the same, but the prefix would expand to a different IRI.
- **Overlap.** OBO's [registration checklist](https://obofoundry.org/docs/RegistrationChecklist.html) requires reasonably comprehensive mappings where an ontology overlaps with existing ones. The mappings proposed here would help meet that. OBO also prefers that out-of-scope terms be imported, so some discussion is likely.
- **License.** OBO expects an open license. RadLex currently has its own license from RSNA, so this would need RSNA's agreement.

If membership becomes likely before the IRI migration, decide on it first, so that IRIs change only once.

## Open questions

- [ ] Does the committee accept a one-time change to all RadLex IRIs?
- [ ] Is OBO membership likely enough in the next few years to delay that change?
- [ ] Which BFO classes are needed, and which RadLex branches should stay unaligned for now?
- [ ] Who at RSNA can set up and maintain redirects on radlex.org?
- [ ] How long should the old IRIs be supported beyond the redirects, for example with a bridging file?
- [ ] Which ID range should be reserved for RadLex properties?
- [ ] Does the committee agree with the tentative proposal for [existing cross-references](#existing-cross-references)?
- [ ] Should FMA cross-references with the same label be [confirmed in bulk](#existing-cross-references), after checking a larger sample?
- [ ] Which vocabularies should be approved as mapping targets?
- [ ] Do the license terms of other mapping targets, such as UMLS and ICD-10-CM, allow RadLex to publish mappings to them? (SNOMED CT is [settled](#snomed-ct-identifiers).)
- [ ] Who will review and maintain mappings?

## References

- [OBO Foundry identifier policy](https://obofoundry.org/id-policy)
- [Core Ontology for Biology and Biomedicine (COB)](https://obofoundry.org/COB/)
- [Release files in the Ontology Development Kit](https://oboacademy.github.io/obook/reference/release-artefacts)
- [OBO registration checklist](https://obofoundry.org/docs/RegistrationChecklist.html)
- [SSSOM: Simple Standard for Sharing Ontological Mappings](https://mapping-commons.github.io/sssom/)
- [SKOS mapping relations](https://www.w3.org/TR/skos-reference/#mapping)
- [RadLex on BioPortal](https://bioportal.bioontology.org/ontologies/RADLEX)
- [RadLex in Bioregistry](https://bioregistry.io/radlex)
