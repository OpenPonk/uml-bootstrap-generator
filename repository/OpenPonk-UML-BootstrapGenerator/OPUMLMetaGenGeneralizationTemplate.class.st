"
Provides custom Pharo printing behavior injected into the generated UML Generalization class.
"
Class {
	#name : 'OPUMLMetaGenGeneralizationTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'printing' }
OPUMLMetaGenGeneralizationTemplate >> generateprintOn: aStream [

	super printOn: aStream.
	aStream << '('.
	self specific ifNil: [ aStream << 'nil' ] ifNotNil: [ :element | element printAsClassifierNameOn: aStream ].
	aStream << ' -> '.
	self general ifNil: [ aStream << 'nil' ] ifNotNil: [ :element | element printAsClassifierNameOn: aStream ].
	aStream << ')'
]
