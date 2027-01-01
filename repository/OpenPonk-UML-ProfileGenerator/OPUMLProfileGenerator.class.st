"
I am a specialized generator that consumes a UML Profile model (represented in XMI or bootstrap format) and generates the corresponding Pharo classes and extension methods necessary to apply and utilize the profile dynamically within OpenPonk.
"
Class {
	#name : 'OPUMLProfileGenerator',
	#superclass : 'OPUMLAbstractModelGenerator',
	#category : 'OpenPonk-UML-ProfileGenerator-Profile-Generator',
	#package : 'OpenPonk-UML-ProfileGenerator',
	#tag : 'Profile-Generator'
}

{ #category : 'generating - methods' }
OPUMLProfileGenerator >> addAccessingDelegationMethodsFrom: aClassModel to: aClass [
	| redefinedNames |
	redefinedNames := Set new.
	aClassModel ownedAttributes
		ifNotNil: [ :attrs | 
			attrs
				select: [ :attr | attr redefinedProperties isNotNil ]
				thenDo: [ :attr | 
					redefinedNames
						addAll: (attr redefinedProperties collect: [ :prop | self attributeNameFor: prop ]) ] ].
	(self allSuperclassesOf: aClassModel)
		do: [ :superClassModel | 
			| superClass methods |
			superClass := classes at: superClassModel name.
			methods := (superClass methods select: [ :method | method protocolName = 'accessing' ])
				reject: [ :method | 
					(redefinedNames includes: method selector)
						or: [ redefinedNames includes: (method selector withoutSuffix: ':') asSymbol ] ].
			methods
				do: [ :method | 
					| delegateMethod node |
					node := OCParser parseMethod: method source lines first.
					delegateMethod := node numArgs = 0
						ifTrue: [ CBMethod new
								getter: node selector
									delegateFrom: '(sharedGeneralizations at: #' , (superClass name withoutPrefix: self classPrefix) , ')';
								protocolName: 'accessing - ' , (superClass name withoutPrefix: self classPrefix) ]
						ifFalse: [ CBMethod new
								setter: (node selector withoutSuffix: ':')
									argument: ((node argumentNames first withoutPrefix: 'a') withoutPrefix: 'n')
									delegateTo: '(sharedGeneralizations at: #' , (superClass name withoutPrefix: self classPrefix) , ')';
								protocolName: 'accessing - ' , (superClass name withoutPrefix: self classPrefix) ].
					aClass addMethod: delegateMethod ] ]
]

{ #category : 'generating - attributes' }
OPUMLProfileGenerator >> addAttribute: anAttributeModel to: aClass [

	| name comment |
	name := self attributeNameFor: anAttributeModel.
	comment := self commentIn: anAttributeModel.
	aClass addInstVarNamed: name.
	aClass addMethod: (self getterMethodFor: anAttributeModel named: name comment: comment).
	aClass addMethod: (self setterMethodFor: anAttributeModel named: name comment: comment)
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> addBodyConditionFrom: anOperationModel to: aMethodBuilder [

	| spec |
	anOperationModel bodyCondition ifNil: [ ^ self ].
	spec := anOperationModel bodyCondition specification.
	spec ifNil: [ ^ self ].
	spec bodies withIndexDo: [ :each :i | aMethodBuilder addComment: '{' , (self languageAt: i in: spec) , '} ' , each ]
]

{ #category : 'generating - classes' }
OPUMLProfileGenerator >> addCommentFrom: aClassModel to: aClass [
	aClassModel ownedComments ifEmpty: [ ^ self ].
	aClass comment: aClassModel ownedComments first body
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> addOperation: anOperationModel to: aClass [

	self addStubOperation: anOperationModel to: aClass.
	(anOperationModel methods isNotNil and: [
		 anOperationModel methods isNotEmpty and: [ anOperationModel methods first bodies isNotEmpty ] ]) ifTrue: [
		self addRealOperation: anOperationModel to: aClass ]
]

{ #category : 'generating - methods' }
OPUMLProfileGenerator >> addOperationsDelegationMethodsFrom: aClassModel to: aClass [

	| redefinedNames |
	redefinedNames := Set new.
	aClassModel ownedOperations ifNotNil: [ :ops |
			ops
				select: [ :op | op methods isNotNil and: [ op methods isNotEmpty and: [ op methods first bodies isNotEmpty ] ] ]
				thenDo: [ :op | redefinedNames add: (self operationNameFor: op) ] ].
	(self allSuperclassesOf: aClassModel) do: [ :superClassModel |
			| superClass methods |
			superClass := classes at: superClassModel name.
			methods := (superClass methods select: [ :method | method protocolName = 'operations' ]) reject: [ :method |
				           (redefinedNames includes: method selector) or: [
					           redefinedNames includes: (method selector withoutSuffix: ':') asSymbol ] ].
			methods do: [ :method |
					| delegateMethod node |
					node := OCParser parseMethod: method source lines first.
					delegateMethod := CBMethod new
						                  getter: node selector
						                  delegateFrom: '(sharedGeneralizations at: #' , (superClass name withoutPrefix: self classPrefix) , ')';
						                  protocolName: 'operations - ' , (superClass name withoutPrefix: self classPrefix).
					aClass addMethod: delegateMethod ] ]
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> addPreconditionsFrom: anOperationModel to: aMethodBuilder [

	anOperationModel preconditions ifNil: [ ^ self ].
	anOperationModel preconditions do: [ :pre |
			| spec |
			spec := pre specification.
			(spec isNotNil and: [ spec bodies isNotEmpty ]) ifTrue: [
				aMethodBuilder addComment: pre name , ': {' , (self languageAt: 1 in: spec) , '} ' , spec bodies first ] ]
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> addRealOperation: anOperationModel to: aClass [

	| methodBuilder |
	methodBuilder := self operationMethodBuilderFor: anOperationModel named: (self operationNameFor: anOperationModel).
	methodBuilder addLine: (self prefixClassNamesInText: anOperationModel methods first bodies first).
	aClass compile: methodBuilder source withInternalLineEndings classified: 'operations'
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> addStubOperation: anOperationModel to: aClass [

	| methodBuilder |
	methodBuilder := self operationMethodBuilderFor: anOperationModel named: (self stubOperationNameFor: anOperationModel).
	methodBuilder addLine: 'self notYetImplemented'.
	aClass compile: methodBuilder source withInternalLineEndings classified: 'operations - stubs'
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> allClassesInModel [

	^ self sourceModel ownedStereotypes
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> asciiAlphanumericCharactersFrom: aString [

	aString ifNil: [ ^ '' ].
	^ aString select: [ :character |
		  (character between: $A and: $Z) or: [ (character between: $a and: $z) or: [ character between: $0 and: $9 ] ] ]
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> commentIn: anElement [
	^ (anElement ownedComments isNil or: [ anElement ownedComments isEmpty ])
		ifTrue: [ '' ]
		ifFalse: [ anElement ownedComments first body ]
]

{ #category : 'generating - classes' }
OPUMLProfileGenerator >> createClassFrom: aClassModel in: aCategoryName [
	| cls |
	cls := self ensureCreateClass: aClassModel name in: aCategoryName.
	aClassModel ownedAttributes
		ifNotNil: [ :attrib | attrib do: [ :each | self addAttribute: each to: cls ] ].
	aClassModel ownedOperations
		ifNotNil: [ :ops | ops do: [ :each | self addOperation: each to: cls ] ].
	"	aClassModel ownedRule do: [ :each | self addRule: each to: cls ]."
	self addGeneralizationsFrom: aClassModel to: cls.
	self addCommentFrom: aClassModel to: cls.
	^ cls
]

{ #category : 'generating - meta' }
OPUMLProfileGenerator >> createElementMeta [

	| cls |
	cls := self ensureCreateClass: 'Element' in: self targetTagName.
	cls comment:
		'I am an abstract class for ' , classPrefix , ' implementing some behavior for managing the classes and other stuff.'.
	cls
		addMethod: (CBMethod new
				 source: 'umlClassName
	^ self className withoutPrefix: ''' , classPrefix , '''';
				 protocolName: 'accessing');
		addMethod: (CBMethod new
				 source: 'umlMetaClass
	^ ' , classPrefix , 'ProfileFactory metaClassFor: self';
				 protocolName: 'accessing').
	^ cls
]

{ #category : 'generating - classes' }
OPUMLProfileGenerator >> createProfileFactory [

	| cls |
	cls := self ensureCreateClass: 'ProfileFactory' in: 'Model'.
	cls comment: (String streamContents: [ :stream |
				 stream << 'I am a class representing the '.
				 stream << classPrefix.
				 stream << ' profile itself.' ]).
	cls addInstVarNamed: 'profile'.
	cls
		addMethod: (CBMethod new
				 source: self createProfileMethodSource;
				 protocolName: 'accessing');
		addMethod: (CBMethod new
				 source: (String streamContents: [ :stream |
								  stream << 'xmi'.
								  stream cr.
								  stream << '	^ '.
								  stream print: self xmiString ]);
				 protocolName: 'accessing').
	^ cls
]

{ #category : 'generating - classes' }
OPUMLProfileGenerator >> createProfileMethodSource [

	^ String streamContents: [ :stream |
			  stream << 'createProfile'.
			  stream cr.
			  stream << '	profile ifNotNil: [ ^ profile ].'.
			  stream cr.
			  stream << '	profile := OPUMLXMIReader readFrom: self xmi readStream.'.
			  stream cr.
			  stream << '	profile'.
			  stream cr.
			  stream << '		implementationPackage: '.
			  stream print: self packageName.
			  stream << ';'.
			  stream cr.
			  stream << '		implementationPrefix: '.
			  stream print: classPrefix.
			  stream << ';'.
			  stream cr.
			  stream << '		URI: '.
			  stream print: self defaultProfileUri.
			  stream << '.'.
			  stream cr.
			  stream << '	^ profile' ]
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> defaultProfileUri [

	| existingUri fallbackSegment |
	existingUri := self sourceModel URI.
	(existingUri isNotNil and: [ existingUri trimBoth isNotEmpty ]) ifTrue: [ ^ existingUri trimBoth ].
	fallbackSegment := self asciiAlphanumericCharactersFrom: self sourceModel name.
	fallbackSegment ifEmpty: [ fallbackSegment := self asciiAlphanumericCharactersFrom: self classPrefix ].
	fallbackSegment ifEmpty: [ fallbackSegment := 'CustomProfile' ].
	^ 'https://openponk.org/profiles/' , fallbackSegment
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> defaultValueFrom: aDefaultValue [

	| rawValue |
	(self isEnumValue: aDefaultValue) ifTrue: [
		^ (self classNameFor: aDefaultValue type name) , ' new ' , aDefaultValue instance name ].
	rawValue := aDefaultValue value.
	rawValue ifNil: [ ^ nil ].
	^ rawValue isString
		  ifTrue: [ rawValue printString ]
		  ifFalse: [ rawValue ]
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> enumParentClassName [

	^ #OPUMLEnumeration
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> extensionPackageName [

	self packageName ifNotNil: [ :configuredPackageName |
		configuredPackageName trimBoth ifNotEmpty: [ :trimmedPackageName | ^ trimmedPackageName ] ].
	^ self sourceModel implementationPackage
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> generalizationsOf: aClassModel [

	^ aClassModel generalizations
]

{ #category : 'generating' }
OPUMLProfileGenerator >> generateAll [

	classes := OrderedDictionary new.
	self createElementMeta.
	self generateAllEnums.
	self generateAllClasses.
	self generateAllDelegationMethods.
	self generateExtensionMethods.
	self createProfileFactory.
	^ self changes
]

{ #category : 'generating' }
OPUMLProfileGenerator >> generateAllClasses [

	self allClassesInModel do: [ :each | self createClassFrom: each in: self targetTagName ]
]

{ #category : 'generating' }
OPUMLProfileGenerator >> generateAllDelegationMethods [
	self allClassesInModel
		do: [ :each | self addDelegationMethodsFrom: each to: (classes at: each name) ]
]

{ #category : 'generating' }
OPUMLProfileGenerator >> generateAllEnums [

	self sourceModel packagedElements
		select: [ :each | each oclIsKindOf: #Enumeration ]
		thenDo: [ :each | self createEnumFrom: each in: self targetTagName ]
]

{ #category : 'generating' }
OPUMLProfileGenerator >> generateExtensionMethods [

	| resolvedExtensions extensionProtocol |
	resolvedExtensions := self sourceModel packagedElements
		                      select: [ :each | each oclIsKindOf: #Extension ]
		                      thenCollect: [ :extension | extension -> (self metaclassForExtension: extension) ].
	resolvedExtensions ifEmpty: [ ^ self ].
	extensionProtocol := '*' , self extensionPackageName.
	resolvedExtensions do: [ :extensionAssociation |
			| extension metaClass extensionEnd baseEnd targetClass extensionGetter extensionSetter |
			extension := extensionAssociation key.
			metaClass := extensionAssociation value.
			extensionEnd := extension ownedEnd.
			baseEnd := extensionEnd opposite.
			targetClass := classes at: metaClass name ifAbsentPut: [ CBClass fromClass: metaClass ].
			extensionGetter := CBMethod new
				                   source: ('<1s>
		^ self tagAt: #<1s> ifAbsent: [ nil ]' expandMacrosWith: extensionEnd name);
				                   protocolName: extensionProtocol.
			extensionSetter := CBMethod new
				                   source: ('<1s>: a<2s>
	| old<2s> |
	old<2s> := self <1s>.
	self tagAt: #<1s> put: a<2s>.
	OPUMLToOneLink
		on: self
		thisSelector: #<1s>
		otherSelector: #<3s>
		updateFrom: old<2s>
		to: a<2s>' expandMacrosWith: extensionEnd name with: extensionEnd type name with: baseEnd name);
				                   protocolName: extensionProtocol.
			targetClass addMethod: extensionGetter.
			targetClass addMethod: extensionSetter ]
]

{ #category : 'generating - attributes' }
OPUMLProfileGenerator >> getterMethodFor: anAttributeModel named: aName comment: aComment [

	| oppositeEnd getterBuilder |
	oppositeEnd := anAttributeModel opposite.
	(getterBuilder := OPUMLBootstrapGetterMethodBuilder new)
		selector: aName;
		comment: aComment.
	anAttributeModel isMultivalued & oppositeEnd isNil ifTrue: [ getterBuilder defaultValue: 'OrderedCollection new' ].
	anAttributeModel isMultivalued & oppositeEnd isNotNil ifTrue: [
			getterBuilder defaultValue: (oppositeEnd isMultivalued
					 ifTrue: [ 'OPUMLManyToManyLinks on: self identity opposite: #' , (self attributeNameFor: oppositeEnd) ]
					 ifFalse: [ 'OPUMLToManyLinks on: self identity opposite: #' , (self attributeNameFor: oppositeEnd) , ':' ]) ].
	((self isLiteralSpecification: anAttributeModel defaultValue) or: [ self isEnumValue: anAttributeModel defaultValue ]) ifTrue: [
		getterBuilder defaultValue: (self defaultValueFrom: anAttributeModel defaultValue) ].
	^ getterBuilder build
]

{ #category : 'initialization' }
OPUMLProfileGenerator >> initialize [
	super initialize.
	classes := OrderedDictionary new
]

{ #category : 'testing' }
OPUMLProfileGenerator >> isEnumValue: anElement [

	^ anElement isNotNil and: [
		  (anElement oclIsKindOf: #InstanceValue) and: [ anElement type isNotNil and: [ anElement type oclIsKindOf: #Enumeration ] ] ]
]

{ #category : 'testing' }
OPUMLProfileGenerator >> isLiteralSpecification: anElement [

	^ anElement isNotNil and: [ anElement oclIsKindOf: #LiteralSpecification ]
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> languageAt: anIndex in: aSpecification [

	^ anIndex <= aSpecification languages size
		  ifTrue: [ aSpecification languages at: anIndex ]
		  ifFalse: [ '' ]
]

{ #category : 'generating - attributes' }
OPUMLProfileGenerator >> linkSetterSourceFor: aName argument: anArgument comment: aComment opposite: anOppositeEnd [

	anOppositeEnd isMultivalued ifTrue: [
			^ '{attribute}: {argument}
	"{comment}"
	{attribute} := OPUMLToOneLink
		on: self identity
		update: #{otherSelector}
		from: {attribute}
		to: {argument}' format: {
					  (#attribute -> aName).
					  (#argument -> anArgument).
					  (#comment -> aComment).
					  (#otherSelector -> (self attributeNameFor: anOppositeEnd)) } asDictionary ].
	^ '{attribute}: {argument}
	"{comment}"
	|anOld{attributeCap}|
	anOld{attributeCap} := {attribute}.
	{attribute} := {argument}.
	OPUMLToOneLink
		on: self identity
		thisSelector: #{attribute}
		otherSelector: #{otherAttribute}
		updateFrom: anOld{attributeCap}
		to: {attribute}' format: {
			  (#attribute -> aName).
			  (#attributeCap -> aName capitalized).
			  (#argument -> anArgument).
			  (#comment -> aComment).
			  (#otherAttribute -> (self attributeNameFor: anOppositeEnd)) } asDictionary
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> metaclassForExtension: anExtension [

	| extensionName extensionEnd baseEnd baseTypeName metaClassName |
	extensionName := anExtension name ifNil: [ 'unnamed' ].
	extensionEnd := anExtension ownedEnd.
	extensionEnd ifNil: [ self error: ('Extension "{1}" has no ownedEnd.' format: { extensionName }) ].
	baseEnd := extensionEnd opposite.
	baseTypeName := (baseEnd ifNotNil: [ baseEnd type ifNotNil: [ :targetType | targetType name ] ]) ifNil: [ '' ].
	baseTypeName ifEmpty: [ self error: ('Extension "{1}" has no target UML metaclass.' format: { extensionName }) ].
	metaClassName := ('OPUML' , baseTypeName) asSymbol.
	^ self class environment at: metaClassName ifAbsent: [
			  self error: ('Extension "{1}" targets unknown UML metaclass "{2}" ({3} not found).' format: {
						   extensionName.
						   baseTypeName.
						   metaClassName }) ]
]

{ #category : 'generating - operations' }
OPUMLProfileGenerator >> operationMethodBuilderFor: anOperationModel named: aSelector [

	| methodBuilder |
	methodBuilder := CBMethodBuilder new selector: aSelector.
	methodBuilder addComment: (self commentIn: anOperationModel).
	methodBuilder addLine: ''.
	self addPreconditionsFrom: anOperationModel to: methodBuilder.
	self addBodyConditionFrom: anOperationModel to: methodBuilder.
	methodBuilder addLine: ''.
	^ methodBuilder
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> ownedCommentsOf: anElement [

	^ anElement ownedComments
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> ownedLiteralsOf: anEnumModel [

	^ anEnumModel ownedLiterals
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> parentFor: aClassName [
	aClassName = 'Element'
		ifTrue: [ ^ 'OPUMLMetaElement' ].
	aClassName = 'ProfileFactory'
		ifTrue: [ ^ 'OPUmlCustomProfile' ].
	^ self classNameFor: 'Element'
]

{ #category : 'generating - attributes' }
OPUMLProfileGenerator >> setterMethodFor: anAttributeModel named: aName comment: aComment [

	| oppositeEnd typeName setter |
	oppositeEnd := anAttributeModel opposite.
	typeName := anAttributeModel type ifNil: [ 'Object' ] ifNotNil: [ :type | type name ].
	oppositeEnd ifNil: [ ^ CBMethod new setter: aName argument: typeName comment: aComment ].
	setter := CBMethod new.
	setter protocolName: 'accessing'.
	setter source: (anAttributeModel isMultivalued
			 ifTrue: [
					 '<1s>: <2s>
	"<3s>"
	self <1s>
		removeAll;
		addAll: <2s>' expandMacrosWith: aName with: (setter asArgumentName: typeName) with: (setter asComment: aComment) ]
			 ifFalse: [
					 self
						 linkSetterSourceFor: aName
						 argument: (setter asArgumentName: typeName)
						 comment: (setter asComment: aComment)
						 opposite: oppositeEnd ]).
	^ setter
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> tagNameFor: aTagName [

	^ aTagName = 'Unclassified'
		  ifTrue: [ '' ]
		  ifFalse: [ aTagName ]
]

{ #category : 'retrieving' }
OPUMLProfileGenerator >> targetTagName [

	| targetTag |
	targetTag := self sourceModel implementationPackage.
	^ targetTag = self packageName
		  ifTrue: [ 'Model' ]
		  ifFalse: [ targetTag ]
]

{ #category : 'generating' }
OPUMLProfileGenerator >> xmiString [

	^ OPUMLXMIWriter toString: self sourceModel
]
