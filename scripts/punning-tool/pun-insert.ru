PREFIX owl: <http://www.w3.org/2002/07/owl#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
INSERT { ?c a owl:NamedIndividual, ?c . ?d a owl:NamedIndividual, ?d . ?c ?p ?d . }
WHERE  { ?c rdfs:subClassOf [ a owl:Restriction ; owl:onProperty ?p ; owl:someValuesFrom ?d ] .
         FILTER(isIRI(?c) && isIRI(?d)) }
