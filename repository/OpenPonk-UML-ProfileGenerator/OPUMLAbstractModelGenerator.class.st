"
Abstract base class for UML code generators that transform an in-memory UML or bootstrap model into Pharo class, enumeration, generalization, and delegation definitions.
"
Class {
	#name : 'OPUMLAbstractModelGenerator',
	#superclass : 'OPUMLAbstractCodeGenerator',
	#instVars : [
		'sourceModel'
	],
	#category : 'OpenPonk-UML-ProfileGenerator-Profile-Generator',
	#package : 'OpenPonk-UML-ProfileGenerator',
	#tag : 'Profile-Generator'
}

{ #category : 'testing' }
OPUMLAbstractModelGenerator class >> isAbstract [

	^ self == OPUMLAbstractModelGenerator
]

{ #category : 'generating - methods' }
OPUMLAbstractModelGenerator >> addAccessingDelegationMethodsFrom: aClassModel to: aClass [

	^ self subclassResponsibility
]

{ #category : 'generating - classes' }
OPUMLAbstractModelGenerator >> addCommentFrom: anElement to: aClass [

	^ self subclassResponsibility
]

{ #category : 'generating - methods' }
OPUMLAbstractModelGenerator >> addDelegationMethodsFrom: aClassModel to: aClass [

	self addAccessingDelegationMethodsFrom: aClassModel to: aClass.
	self addOperationsDelegationMethodsFrom: aClassModel to: aClass
]

{ #category : 'generating - methods' }
OPUMLAbstractModelGenerator >> addEnumLiteral: anEnumLiteral to: aClass [

	| builder prohibitedClassSideSelectors |
	builder := CBMethodBuilder new.
	builder selector: anEnumLiteral name.
	(self ownedCommentsOf: anEnumLiteral) ifNotNil: [ :comments |
		comments ifNotEmpty: [ builder addLine: ('"<1s>"' expandMacrosWith: (comments first body copyReplaceAll: '"' with: '""')) ] ].
	builder addLine: '^ #' , anEnumLiteral name.
	aClass addMethod: (CBMethod new
			 protocolName: 'accessing';
			 source: builder source).
	prohibitedClassSideSelectors := #( #package ).
	(prohibitedClassSideSelectors includes: anEnumLiteral name) ifFalse: [
			aClass addMetaMethod: (CBMethod new
					 protocolName: 'accessing - enum';
					 source: builder source) ]
]

{ #category : 'generating - methods' }
OPUMLAbstractModelGenerator >> addGeneralizationsFrom: aClassModel to: cls [

	| sharedMethod directMethod |
	sharedMethod := CBMethodBuilder new.
	sharedMethod selector: 'initializeSharedGeneralizations'.
	(self allSuperclassesOf: aClassModel) do: [ :each |
			sharedMethod addLine: ('sharedGeneralizations at: #<1s> put: (<2s> newOnShared: sharedGeneralizations).'
					 expandMacrosWith: each name
					 with: (self classNameFor: each name)) ].
	sharedMethod addLine: ('sharedGeneralizations at: #<1s> put: self.' expandMacrosWith: aClassModel name).
	directMethod := CBMethodBuilder new.
	directMethod selector: 'initializeDirectGeneralizations'.
	directMethod addLine: 'directGeneralizations := {'.
	directMethod addIndent.
	(self generalizationsOf: aClassModel) ifNotNil: [ :gen |
			gen
				reject: [ :each | each general name = 'Element' ]
				thenDo: [ :each | directMethod addLine: ('sharedGeneralizations at: #<1s>.' expandMacrosWith: each general name) ] ].
	directMethod removeIndent.
	directMethod addLine: '}'.
	cls compile: sharedMethod source trimBoth classified: 'initialization'.
	cls compile: directMethod source trimBoth classified: 'initialization'
]

{ #category : 'generating - methods' }
OPUMLAbstractModelGenerator >> addOperationsDelegationMethodsFrom: aClassModel to: aClass [

	^ self subclassResponsibility
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> allSuperclassesOf: aClassModel [

	| generalizations |
	generalizations := OrderedCollection new.
	(self superclassLayersOf: aClassModel) do: [ :layer | layer do: [ :each | generalizations addIfNotPresent: each ] ].
	generalizations removeAllSuchThat: [ :each | each name = 'Element' ].
	^ generalizations asArray
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> attributeNameFor: anAttributeModel [

	| name |
	name := anAttributeModel name.
	"class is a prohibited method name (it accesses the class-side)"
	name = 'class' ifTrue: [ name := 'owningClass' ].
	anAttributeModel isMultivalued ifTrue: [ ^ self asPlural: name ].
	^ name
]

{ #category : 'generating - classes' }
OPUMLAbstractModelGenerator >> createEnumFrom: anEnumModel in: aCategoryName [

	| cls |
	cls := self ensureCreateClass: anEnumModel name in: aCategoryName.
	cls parent: self enumParentClassName.
	self addCommentFrom: anEnumModel to: cls.
	(self ownedLiteralsOf: anEnumModel) ifNotNil: [ :literals | literals do: [ :each | self addEnumLiteral: each to: cls ] ].
	^ cls
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> enumParentClassName [

	^ self classNameFor: 'Enumeration'
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> generalizationsOf: aClassModel [

	^ self subclassResponsibility
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> operationNameFor: anOperationName [

	| name |
	name := anOperationName name.
	"class is a prohibited method name (it accesses the class-side)"
	name = 'class' ifTrue: [ name := 'owningClass' ].
	^ name
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> ownedCommentsOf: anElement [

	^ self subclassResponsibility
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> ownedLiteralsOf: anEnumModel [

	^ self subclassResponsibility
]

{ #category : 'generating - operations' }
OPUMLAbstractModelGenerator >> prefixClassNamesInText: aString [

	^ aString copyWithRegex: '''%\w+%''' matchesTranslatedUsing: [ :each | self classPrefix , (each copyFrom: 3 to: each size - 2) ]
]

{ #category : 'accessing' }
OPUMLAbstractModelGenerator >> sourceModel [

	^ sourceModel
]

{ #category : 'accessing' }
OPUMLAbstractModelGenerator >> sourceModel: anObject [

	sourceModel := anObject
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> stubOperationNameFor: anOperationName [

	^ (self operationNameFor: anOperationName) , 'Stub'
]

{ #category : 'retrieving' }
OPUMLAbstractModelGenerator >> superclassLayersOf: aClassModel [

	| subclasses layers layer |
	layers := OrderedCollection new.
	subclasses := OrderedCollection with: aClassModel.
	[ subclasses isNotEmpty ] whileTrue: [
			layer := (subclasses select: [ :each | (self generalizationsOf: each) isNotNil ]) flatCollect: [ :each |
				         (self generalizationsOf: each) collect: #general ].
			layers add: layer asArray.
			subclasses := layer ].
	^ layers reversed asArray
]
