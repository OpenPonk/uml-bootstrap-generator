"
Provides custom Pharo printing behavior injected into the generated UML Association class.
"
Class {
	#name : 'OPUMLMetaGenAssociationTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'printing' }
OPUMLMetaGenAssociationTemplate >> generateprintOn: aStream [

	| ends |
	aStream << 'an ' << self class name << '('.
	self name ifNotNil: [ :existingName |
			existingName ifNotEmpty: [
					existingName printOn: aStream.
					aStream << ': ' ] ].
	ends := self memberEnds asOrderedCollection.
	self ownedEnds do: [ :each | ends addIfNotPresent: each ].
	ends ifEmpty: [ aStream << 'nil -> nil' ] ifNotEmpty: [ :properties |
			properties
				do: [ :each | each type ifNil: [ aStream << 'nil' ] ifNotNil: [ :type | type printAsClassifierNameOn: aStream ] ]
				separatedBy: [ aStream << ' -> ' ] ].
	aStream << ')'
]
