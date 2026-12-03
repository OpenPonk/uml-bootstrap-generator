"
Provides custom Pharo derived classifier resolution injected into the generated UML EnumerationLiteral class.
"
Class {
	#name : 'OPUMLMetaGenEnumerationLiteralTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenEnumerationLiteralTemplate >> generateclassifier [
	"The classifier of this EnumerationLiteral derived to be equal to its Enumeration."

	^ self enumeration
]
