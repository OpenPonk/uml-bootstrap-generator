"
Provides custom Pharo operation implementations injected into the generated UML Element class, including transitive owned-element traversal.
"
Class {
	#name : 'OPUMLMetaGenElementTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'implementation' }
OPUMLMetaGenElementTemplate >> allOwnedElements [

	| result visited queue |
	result := OrderedCollection new.
	visited := IdentitySet with: self identity.
	queue := OrderedCollection withAll: self ownedElements.
	[ queue isNotEmpty ] whileTrue: [
			| current |
			current := queue removeFirst.
			(visited includes: current) ifFalse: [
					visited add: current.
					result add: current.
					queue addAll: current ownedElements ] ].
	^ result asArray
]
