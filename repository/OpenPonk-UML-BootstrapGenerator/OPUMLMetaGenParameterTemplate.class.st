"
Provides custom Pharo derived default-value resolution injected into the generated UML Parameter class.
"
Class {
	#name : 'OPUMLMetaGenParameterTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenParameterTemplate >> generatedefault [
	"A String that represents a value to be used when no argument is supplied for the Parameter."

	^ self defaultValue ifNotNil: [ :value | value stringValue ]
]
