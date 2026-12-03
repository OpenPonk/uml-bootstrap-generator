"
Provides custom Pharo derived profile resolution injected into the generated UML Stereotype class by walking composite ownership to the enclosing Profile.
"
Class {
	#name : 'OPUMLMetaGenStereotypeTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenStereotypeTemplate >> generateprofile [
	"The profile that directly or indirectly contains this stereotype."

	| current |
	current := self owner.
	[ current isNotNil ] whileTrue: [
			(current oclIsKindOf: #Profile) ifTrue: [ ^ current ].
			current := current owner ].
	^ nil
]
