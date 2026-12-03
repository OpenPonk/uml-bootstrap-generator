"
I provide custom Pharo template methods (such as traversing parents, general elements, and attributes) that are injected into generated UML Classifier instances.
"
Class {
	#name : 'OPUMLMetaGenClassifierTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'implementation' }
OPUMLMetaGenClassifierTemplate >> allAttributes [

	| allAttributes |
	allAttributes := OrderedCollection new.
	allAttributes addAll: self attributes.
	self parents do: [ :each | allAttributes addAll: each allAttributes ].
	^ (allAttributes collect: [ :each | each -> 1 ]) asOrderedDictionary keys
]

{ #category : 'implementation' }
OPUMLMetaGenClassifierTemplate >> allParents [
	^ self parents union: (self parents flatCollect: #allParents)
]

{ #category : 'implementation' }
OPUMLMetaGenClassifierTemplate >> general [
	^ self parents
]

{ #category : 'accessing' }
OPUMLMetaGenClassifierTemplate >> generategenerals [
	"The generalizing Classifiers for this Classifier."

	| result |
	result := OrderedCollection new.
	self generalizations do: [ :each | each general ifNotNil: [ :generalClassifier | result addIfNotPresent: generalClassifier ] ].
	^ result asArray
]

{ #category : 'implementation' }
OPUMLMetaGenClassifierTemplate >> parents [

	^ (self generalizations select: [ :each | each general isNotNil ] thenCollect: #general) asSet
]
