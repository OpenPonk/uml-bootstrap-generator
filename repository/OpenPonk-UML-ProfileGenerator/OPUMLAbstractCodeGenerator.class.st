"
Abstract base class for UML code generators producing ChangesBuilder class definitions and refactoring change sets for a target package and class prefix.
"
Class {
	#name : 'OPUMLAbstractCodeGenerator',
	#superclass : 'Object',
	#instVars : [
		'classPrefix',
		'packageName',
		'classes'
	],
	#category : 'OpenPonk-UML-ProfileGenerator-Profile-Generator',
	#package : 'OpenPonk-UML-ProfileGenerator',
	#tag : 'Profile-Generator'
}

{ #category : 'utilities' }
OPUMLAbstractCodeGenerator class >> asPlural: aString [

	(aString endsWith: 's') ifTrue: [ ^ aString , 'es' ].
	(aString endsWith: 'y') ifTrue: [ ^ (aString withoutSuffix: 'y') , 'ies' ].
	^ aString , 's'
]

{ #category : 'testing' }
OPUMLAbstractCodeGenerator class >> isAbstract [

	^ self == OPUMLAbstractCodeGenerator
]

{ #category : 'utilities' }
OPUMLAbstractCodeGenerator >> asPlural: aString [

	^ self class asPlural: aString
]

{ #category : 'changes' }
OPUMLAbstractCodeGenerator >> changes [

	| changeSet |
	changeSet := CBChangeSet new.
	classes do: [ :each | changeSet addClass: each ].
	^ changeSet refactoringChanges
]

{ #category : 'retrieving' }
OPUMLAbstractCodeGenerator >> classNameFor: aString [

	^ (self classPrefix , aString) asSymbol
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> classPrefix [

	^ classPrefix
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> classPrefix: anObject [

	classPrefix := anObject
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> classes [

	^ classes
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> classes: anObject [

	classes := anObject
]

{ #category : 'generating' }
OPUMLAbstractCodeGenerator >> createTargetPackage [

	(self packageOrganizer hasPackage: self packageName) ifFalse: [ self packageOrganizer addPackage: self packageName ]
]

{ #category : 'generating' }
OPUMLAbstractCodeGenerator >> ensureCreateClass: aName in: aTagName [

	^ classes at: aName ifAbsentPut: [
			  CBClass
				  name: (self classNameFor: aName)
				  parent: (self parentFor: aName)
				  package: self packageName
				  tag: (self tagNameFor: aTagName) ]
]

{ #category : 'initialization' }
OPUMLAbstractCodeGenerator >> initialize [

	super initialize.
	classes := Dictionary new
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> packageName [

	^ packageName
]

{ #category : 'accessing' }
OPUMLAbstractCodeGenerator >> packageName: anObject [

	packageName := anObject
]

{ #category : 'retrieving' }
OPUMLAbstractCodeGenerator >> parentFor: aClassName [

	^ self subclassResponsibility
]

{ #category : 'retrieving' }
OPUMLAbstractCodeGenerator >> tagNameFor: aTagName [

	^ aTagName
]
