"
Provides custom Pharo derived property getters injected into the generated UML Class metaclass, including read-only superClasses derivation.
"
Class {
	#name : 'OPUMLMetaGenClassTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenClassTemplate >> generatesuperClasses [
	"The superclasses of a Class, derived from its Generalizations."

	^ self generals select: [ :each | each oclIsKindOf: #Class ]
]
