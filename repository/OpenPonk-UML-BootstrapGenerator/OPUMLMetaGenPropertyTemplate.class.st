"
I provide custom Pharo template methods (handling navigability checks, opposite end resolution, and composite constraints) that are injected into generated UML Property instances.
"
Class {
	#name : 'OPUMLMetaGenPropertyTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#instVars : [
		'owningClass',
		'association'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'printing' }
OPUMLMetaGenPropertyTemplate >> generateprintOn: aStream [

	aStream << 'an ' << self class name << '('.
	self name ifNotNil: [ :existingName |
			existingName ifNotEmpty: [
					aStream << existingName.
					self type ifNotNil: [ aStream << ': ' ] ] ].
	self type ifNotNil: [ :type | type printAsClassifierNameOn: aStream ].
	aStream << ')'
]

{ #category : 'implementation' }
OPUMLMetaGenPropertyTemplate >> isComposite [
	^ self aggregation = '%AggregationKind%' composite
]

{ #category : 'implementation' }
OPUMLMetaGenPropertyTemplate >> isNavigable [

	^ owningClass isNotNil or: [ association isNotNil and: [ association navigableOwnedEnds includes: self identity ] ]
]

{ #category : 'implementation' }
OPUMLMetaGenPropertyTemplate >> opposite [

	(association isNotNil and: [ association memberEnds size = 2 ]) ifFalse: [ ^ nil ].
	^ association memberEnds detect: [ :each | each ~= self identity ]
]
