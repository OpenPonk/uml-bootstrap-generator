"
I am the core engine that consumes the bootstrap representation of the UML metamodel and generates the final, fully-featured Pharo UML metamodel. I inject operations, handle multiple-inheritance delegations, and wire default values across the generated classes.
"
Class {
	#name : 'OPUMLMetamodelGenerator',
	#superclass : 'OPUMLAbstractModelGenerator',
	#instVars : [
		'defaultValues',
		'propertyResolver'
	],
	#classInstVars : [
		'umlBootstrapModel'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Metamodel-Generator'
}

{ #category : 'translating' }
OPUMLMetamodelGenerator class >> generate [

	<script>
	(CBChangesBrowser changes: self newDefault generateAll) open
]

{ #category : 'translating' }
OPUMLMetamodelGenerator class >> newDefault [

	<script: 'self newDefault inspect'>
	| generator model |
	model := self umlBootstrapModel.
	generator := self new.
	generator sourceModel: model.
	generator classPrefix: 'OPUML'.
	generator packageName: 'OpenPonk-UML-Metamodel'.
	^ generator
]

{ #category : 'utilities' }
OPUMLMetamodelGenerator class >> resetUmlBootstrapModel [

	<script>
	umlBootstrapModel := nil
]

{ #category : 'accessing' }
OPUMLMetamodelGenerator class >> umlBootstrapModel [

	<script: 'self umlBootstrapModel inspect'>
	^ umlBootstrapModel ifNil: [
			  | xmi reader |
			  xmi := OPUMLBootstrapGenerator umlSpecs.
			  reader := OPUMLXMIBootstrapReader new.
			  reader classPrefix: 'BootUML'.
			  umlBootstrapModel := (reader readXmi: xmi) first ]
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addAccessingDelegationMethodsFrom: aClassModel to: aClass [

	| ownAttributeNames |
	ownAttributeNames := aClassModel ownedAttribute
		                     ifNil: [ Set new ]
		                     ifNotNil: [ :attrs | attrs collect: [ :attr | (self attributeNameFor: attr) asSymbol ] as: Set ].
	(self allSuperclassesOf: aClassModel) do: [ :superClassModel |
		self addAccessingDelegationMethodsFromSuperclass: (classes at: superClassModel name) to: aClass excluding: ownAttributeNames ]
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addAccessingDelegationMethodsFromSuperclass: aSuperClass to: aClass excluding: ownAttributeNames [

	| superClassShortName delegateTarget accessingProtocol privateProtocol |
	superClassShortName := aSuperClass name withoutPrefix: self classPrefix.
	delegateTarget := String streamContents: [ :stream |
			                  stream << '(sharedGeneralizations at: #'.
			                  stream << superClassShortName.
			                  stream << ')' ].
	accessingProtocol := 'accessing - ' , superClassShortName.
	privateProtocol := 'private - ' , superClassShortName.
	aSuperClass selectors with: aSuperClass methods do: [ :selector :method |
			| isAccessing isInverseHelper |
			isAccessing := method protocolName = 'accessing'.
			isInverseHelper := method protocolName = 'private - inverse links'.
			((isAccessing or: [ isInverseHelper ]) and: [
				 (ownAttributeNames includes: selector) not and: [ (ownAttributeNames includes: (selector withoutSuffix: ':') asSymbol) not ] ])
				ifTrue: [
						| delegateMethod node targetProtocol |
						node := OCParser parseMethod: method source lines first.
						targetProtocol := isAccessing
							                  ifTrue: [ accessingProtocol ]
							                  ifFalse: [ privateProtocol ].
						delegateMethod := node numArgs = 0
							                  ifTrue: [
									                  CBMethod new
										                  getter: node selector delegateFrom: delegateTarget;
										                  protocolName: targetProtocol ]
							                  ifFalse: [
									                  CBMethod new
										                  setter: (node selector withoutSuffix: ':')
										                  argument: ((node argumentNames first withoutPrefix: 'a') withoutPrefix: 'n')
										                  delegateTo: delegateTarget;
										                  protocolName: targetProtocol ].
						aClass addMethod: delegateMethod ] ]
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addAttribute: anAttributeModel to: aClass [

	| resolver |
	resolver := self propertyResolver.
	(resolver isDerivedUnion: anAttributeModel) ifTrue: [
			anAttributeModel name = 'owner' ifTrue: [ self addOwnerGetterFrom: anAttributeModel to: aClass ].
			anAttributeModel name = 'namespace' ifTrue: [ self addNamespaceGetterFrom: anAttributeModel to: aClass ].
			^ self ].
	(resolver isInverseIndexProperty: anAttributeModel) ifTrue: [ ^ self addInverseIndexAttribute: anAttributeModel to: aClass ].
	(resolver isPackageOppositeProperty: anAttributeModel) ifTrue: [ ^ self ].
	((resolver isDerived: anAttributeModel) and: [ (resolver isWritableDerivedManyToMany: anAttributeModel) not ]) ifTrue: [
		^ self addDerivedPlaceholderGetter: anAttributeModel to: aClass ].
	(resolver redefinedAliasTargetOf: anAttributeModel) ifNotNil: [ :targetAttribute |
		^ self addRedefinedAliasAttribute: anAttributeModel targeting: targetAttribute to: aClass ].
	self addConcreteAttribute: anAttributeModel to: aClass
]

{ #category : 'generating - classes' }
OPUMLMetamodelGenerator >> addCommentFrom: aClassModel to: aClass [
	aClassModel ownedComment ifNil: [ ^ self ].
	aClass comment: aClassModel ownedComment first body
]

{ #category : 'generating - getters' }
OPUMLMetamodelGenerator >> addCommentedGetterNamed: aSelector for: anAttributeModel body: aBodyString to: aClass [

	| method |
	method := CBMethod new
		          protocolName: 'accessing';
		          yourself.
	method source: (String streamContents: [ :stream |
				 stream << aSelector.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (method asComment: (self commentIn: anAttributeModel)).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << aBodyString ]).
	aClass addMethod: method
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addConcreteAttribute: anAttributeModel to: aClass [

	| resolver name comment getterBuilder usesLinks |
	resolver := self propertyResolver.
	name := self attributeNameFor: anAttributeModel.
	comment := self commentIn: anAttributeModel.
	aClass addInstVarNamed: name.
	getterBuilder := OPUMLBootstrapGetterMethodBuilder new
		                 selector: name;
		                 comment: comment;
		                 yourself.
	anAttributeModel isMultivalued
		ifTrue: [
				usesLinks := resolver usesToManyLinks: anAttributeModel.
				getterBuilder defaultValue: (usesLinks
						 ifTrue: [ self toManyLinkExpressionFor: anAttributeModel ]
						 ifFalse: [ 'OrderedCollection new' ]) ]
		ifFalse: [
				usesLinks := resolver usesToOneLink: anAttributeModel.
				(self isLiteralSpecification: anAttributeModel defaultValue) ifTrue: [
					getterBuilder defaultValue: (self defaultValueFrom: anAttributeModel defaultValue) ].
				(self isEnumValue: anAttributeModel defaultValue) ifTrue: [
					getterBuilder defaultValue: (self defaultValueFrom: anAttributeModel defaultValue) ] ].
	aClass addMethod: getterBuilder build.
	usesLinks
		ifFalse: [ aClass addMethod: (CBMethod new setter: name argument: anAttributeModel type name comment: comment) ]
		ifTrue: [
				anAttributeModel isMultivalued
					ifTrue: [ self addToManyLinkSetterFor: anAttributeModel to: aClass ]
					ifFalse: [ self addToOneLinkSetterFor: anAttributeModel to: aClass ] ]
]

{ #category : 'generating - getters' }
OPUMLMetamodelGenerator >> addDerivedPlaceholderGetter: anAttributeModel to: aClass [

	self
		addCommentedGetterNamed: (self attributeNameFor: anAttributeModel)
		for: anAttributeModel
		body: (anAttributeModel isMultivalued
				 ifTrue: [ '^ #(  )' ]
				 ifFalse: [ '^ nil' ])
		to: aClass
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addDerivedUnionMethodFor: aDerivedUnion inClassModel: aClassModel to: aClass [

	| resolver contributors unionSelector definingClass protocolName method |
	resolver := self propertyResolver.
	contributors := resolver derivedUnionContributorsOf: aDerivedUnion inClass: aClassModel.
	(aDerivedUnion name = 'ownedElement' and: [
		 aClassModel name ~= 'Element' and: [
			 contributors size = 1 and: [ (resolver selectorFor: contributors first) = #ownedComments ] ] ]) ifTrue: [ ^ self ].
	unionSelector := resolver selectorFor: aDerivedUnion.
	definingClass := resolver ownerClassOf: aDerivedUnion.
	protocolName := definingClass = aClassModel
		                ifTrue: [ 'accessing' ]
		                ifFalse: [ 'accessing - ' , definingClass name ].
	method := CBMethod new
		          protocolName: protocolName;
		          yourself.
	method source: (self
			 derivedUnionMethodSourceFor: aDerivedUnion
			 selector: unionSelector
			 contributors: contributors
			 comment: (method asComment: (self commentIn: aDerivedUnion))).
	aClass addMethod: method
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addDerivedUnionMethodsFrom: aClassModel to: aClass [

	(self propertyResolver derivedUnionsFor: aClassModel) do: [ :eachUnion |
		self addDerivedUnionMethodFor: eachUnion inClassModel: aClassModel to: aClass ]
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addInverseIndexAttribute: anAttributeModel to: aClass [

	| resolver name helperSelector oppositeSelector comment helperMethod getterMethod |
	resolver := self propertyResolver.
	name := self attributeNameFor: anAttributeModel.
	helperSelector := resolver inverseIndexHelperSelectorFor: anAttributeModel.
	oppositeSelector := self attributeNameFor: (resolver oppositeOf: anAttributeModel).
	comment := self commentIn: anAttributeModel.
	aClass addInstVarNamed: name.
	helperMethod := CBMethod new
		                protocolName: 'private - inverse links';
		                source: (String streamContents: [ :stream |
						                 stream << helperSelector.
						                 stream cr.
						                 stream tab.
						                 stream << '^ '.
						                 stream << name.
						                 stream << ' ifNil: [ '.
						                 stream << name.
						                 stream << ' := OPUMLToManyLinks on: self identity opposite: #'.
						                 stream << oppositeSelector.
						                 stream << ': ]' ]);
		                yourself.
	getterMethod := CBMethod new
		                protocolName: 'accessing';
		                yourself.
	getterMethod source: (String streamContents: [ :stream |
				 stream << name.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (getterMethod asComment: comment).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << '^ self '.
				 stream << helperSelector.
				 stream << ' asArray' ]).
	aClass addMethod: helperMethod.
	aClass addMethod: getterMethod
]

{ #category : 'generating - getters' }
OPUMLMetamodelGenerator >> addNamespaceGetterFrom: anAttributeModel to: aClass [

	self
		addCommentedGetterNamed: 'namespace'
		for: anAttributeModel
		body: (String streamContents: [ :stream |
					 stream << 'self identity compositeOwnerIsNamespaceMember ifTrue: [ ^ self identity compositeOwner ].'.
					 stream cr.
					 stream tab.
					 stream << '^ nil' ])
		to: aClass
]

{ #category : 'generating - operations' }
OPUMLMetamodelGenerator >> addOperation: anOperationModel to: aClass [
	self addStubOperation: anOperationModel to: aClass.
	(anOperationModel method isNotNil and: [ anOperationModel method isNotEmpty ])
		ifTrue: [ self addRealOperation: anOperationModel to: aClass ]
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addOperationsDelegationMethodsFrom: aClassModel to: aClass [

	| redefinedNames |
	redefinedNames := Set new.
	aClassModel ownedAttribute ifNotNil: [ :attrs | attrs do: [ :attr | redefinedNames add: (self attributeNameFor: attr) asSymbol ] ].
	aClassModel ownedOperation ifNotNil: [ :ops |
		ops select: [ :op | op method isNotNil ] thenDo: [ :op | redefinedNames add: op name ] ].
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
						                  getter: node selector delegateFrom: (String streamContents: [ :stream |
										                   stream << '(sharedGeneralizations at: #'.
										                   stream << (superClass name withoutPrefix: self classPrefix).
										                   stream << ')' ]);
						                  protocolName: 'operations - ' , (superClass name withoutPrefix: self classPrefix).
					aClass addMethod: delegateMethod ] ]
]

{ #category : 'generating - getters' }
OPUMLMetamodelGenerator >> addOwnerGetterFrom: anAttributeModel to: aClass [

	self
		addCommentedGetterNamed: 'owner'
		for: anAttributeModel
		body: '^ self identity compositeOwner'
		to: aClass
]

{ #category : 'generating - operations' }
OPUMLMetamodelGenerator >> addRealOperation: anOperationModel to: aClass [

	| methodBuilder |
	methodBuilder := self operationMethodBuilderFor: anOperationModel selector: (self operationNameFor: anOperationModel).
	methodBuilder addLine: (self prefixClassNamesInText: anOperationModel method first body first).
	aClass compile: methodBuilder source classified: 'operations'
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addRedefinedAliasAttribute: anAttributeModel targeting: aTargetAttribute to: aClass [

	| name targetName comment getterMethod setterMethod argumentName isNarrowed |
	name := self attributeNameFor: anAttributeModel.
	targetName := self attributeNameFor: aTargetAttribute.
	comment := self commentIn: anAttributeModel.
	isNarrowed := anAttributeModel isMultivalued not and: [ aTargetAttribute isMultivalued ].
	getterMethod := CBMethod new
		                protocolName: 'accessing';
		                yourself.
	getterMethod source: (String streamContents: [ :stream |
				 stream << name.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (getterMethod asComment: comment).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << '^ self '.
				 stream << targetName.
				 isNarrowed ifTrue: [ stream << ' ifEmpty: [ nil ] ifNotEmpty: [ :items | items first ]' ] ]).
	setterMethod := CBMethod new
		                protocolName: 'accessing';
		                yourself.
	argumentName := setterMethod asArgumentName: anAttributeModel type name.
	setterMethod source: (String streamContents: [ :stream |
				 stream << name.
				 stream << ': '.
				 stream << argumentName.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (setterMethod asComment: comment).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << 'self '.
				 stream << targetName.
				 stream << ': '.
				 isNarrowed
					 ifTrue: [
							 stream << '('.
							 stream << argumentName.
							 stream << ' ifNil: [ #(  ) ] ifNotNil: [ { '.
							 stream << argumentName.
							 stream << ' } ])' ]
					 ifFalse: [ stream << argumentName ] ]).
	aClass addMethod: getterMethod.
	aClass addMethod: setterMethod
]

{ #category : 'generating - operations' }
OPUMLMetamodelGenerator >> addStubOperation: anOperationModel to: aClass [

	| methodBuilder |
	methodBuilder := self operationMethodBuilderFor: anOperationModel selector: (self stubOperationNameFor: anOperationModel).
	methodBuilder addLine: 'self notYetImplemented'.
	aClass compile: methodBuilder source withInternalLineEndings classified: 'operations - stubs'
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> addSubsetSelectorsMethodFrom: aClassModel to: aClass [

	| subsetMap source |
	subsetMap := self propertyResolver subsetSelectorsMapFor: aClassModel.
	subsetMap ifEmpty: [ ^ self ].
	source := String streamContents: [ :stream |
			          stream << 'subsetSelectorsFor: aSlotSelector'.
			          stream cr.
			          subsetMap keys sorted do: [ :eachSuperset |
					          stream tab.
					          stream << 'aSlotSelector == #'.
					          stream << eachSuperset.
					          stream << ' ifTrue: [ ^ '.
					          stream << (self literalSymbolArrayStringFor: (subsetMap at: eachSuperset)).
					          stream << ' ].'.
					          stream cr ].
			          stream tab.
			          stream << '^ #(  )' ].
	aClass addMethod: (CBMethod new
			 protocolName: 'subsetting';
			 source: source;
			 yourself)
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> addTemplateCustomMethods [

	self templateClasses do: [ :cls |
			| template customMethods |
			template := cls new.
			customMethods := template customMethods.
			customMethods ifNotEmpty: [
					template supportedClasses do: [ :name |
						classes at: name ifPresent: [ :cbClass | customMethods do: [ :method | cbClass addMethod: (self cbMethodFrom: method) ] ] ] ] ]
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addToManyLinkSetterFor: anAttributeModel to: aClass [

	| name comment setter argumentName |
	name := self attributeNameFor: anAttributeModel.
	comment := self commentIn: anAttributeModel.
	setter := CBMethod new
		          protocolName: 'accessing';
		          yourself.
	argumentName := setter asArgumentName: anAttributeModel type name.
	setter source: (String streamContents: [ :stream |
				 stream << name.
				 stream << ': '.
				 stream << argumentName.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (setter asComment: comment).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << 'self '.
				 stream << name.
				 stream << ' replaceAllWith: '.
				 stream << argumentName ]).
	aClass addMethod: setter
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> addToOneLinkSetterFor: anAttributeModel to: aClass [

	| resolver name comment opposite isComposite supersets cascades setter argumentName oldVariableName |
	resolver := self propertyResolver.
	name := self attributeNameFor: anAttributeModel.
	comment := self commentIn: anAttributeModel.
	opposite := resolver oppositeOf: anAttributeModel.
	isComposite := resolver isComposite: anAttributeModel.
	supersets := resolver concreteSupersetSelectorsOf: anAttributeModel.
	setter := CBMethod new
		          protocolName: 'accessing';
		          yourself.
	argumentName := setter asArgumentName: anAttributeModel type name.
	oldVariableName := 'anOld' , name capitalized.
	cascades := OrderedCollection new.
	opposite ifNotNil: [
			opposite isMultivalued
				ifTrue: [
						| oppositeSelector |
						oppositeSelector := (resolver isInverseIndexProperty: opposite)
							                    ifTrue: [ resolver inverseIndexHelperSelectorFor: opposite ]
							                    ifFalse: [ self attributeNameFor: opposite ].
						cascades add: 'oppositeToMany: #' , oppositeSelector ]
				ifFalse: [
						cascades add: (String streamContents: [ :stream |
									 stream << 'oppositeToOne: #'.
									 stream << (self attributeNameFor: opposite).
									 stream << ':' ]) ] ].
	isComposite ifTrue: [ cascades add: 'beComposite' ].
	(isComposite and: [ resolver isNamespaceMember: anAttributeModel ]) ifTrue: [ cascades add: 'beNamespaceMember' ].
	supersets ifNotEmpty: [ cascades add: 'supersetSelectors: ' , (self literalSymbolArrayStringFor: supersets) ].
	cascades add: (String streamContents: [ :stream |
				 stream << 'updateFrom: '.
				 stream << oldVariableName.
				 stream << ' to: '.
				 stream << name ]).
	setter source: (String streamContents: [ :stream |
				 stream << name.
				 stream << ': '.
				 stream << argumentName.
				 stream cr.
				 stream tab.
				 stream << '"'.
				 stream << (setter asComment: comment).
				 stream << '"'.
				 stream cr.
				 stream tab.
				 stream << '| '.
				 stream << oldVariableName.
				 stream << ' |'.
				 stream cr.
				 stream tab.
				 stream << oldVariableName.
				 stream << ' := '.
				 stream << name.
				 stream << '.'.
				 stream cr.
				 stream tab.
				 stream << name.
				 stream << ' := '.
				 stream << argumentName.
				 stream << '.'.
				 stream cr.
				 stream tab.
				 stream << '(OPUMLToOneLink on: self identity slot: #'.
				 stream << name.
				 stream << ':)'.
				 cascades
					 do: [ :eachCascade |
							 stream cr.
							 stream tab.
							 stream tab.
							 stream << eachCascade ]
					 separatedBy: [ stream << ';' ] ]).
	aClass addMethod: setter
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> allClassesInModel [
	^ self sourceModel packagedElement
		flatCollect: [ :pkg | pkg packagedElement select: [ :each | each isKindOf: BootUMLClass ] ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> buildClasses [

	classes := Dictionary new.
	propertyResolver := OPUMLMetamodelPropertyResolver on: sourceModel.
	self loadTemplateMethods.
	self createElementMeta.
	self generateAllEnums.
	self generateAllClasses.
	self addTemplateCustomMethods.
	self generateAllDelegationMethods.
	self generateAllDerivedUnions.
	self generateAllSubsetSelectors.
	self reconcileSuperclassProtocols.
	^ classes
]

{ #category : 'generating - meta' }
OPUMLMetamodelGenerator >> cbMethodFrom: aMethod [

	| generatePrefix sourceCode |
	generatePrefix := 'generate'.
	sourceCode := aMethod sourceCode.
	(sourceCode beginsWith: generatePrefix) ifTrue: [ sourceCode := sourceCode allButFirst: generatePrefix size ].
	^ CBMethod new
		  source: (self prefixClassNamesInText: sourceCode);
		  protocolName: aMethod protocolName
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> commentIn: anElement [
	^ (anElement ownedComment isNil or: [ anElement ownedComment isEmpty ])
		ifTrue: [ '' ]
		ifFalse: [ anElement ownedComment first body ]
]

{ #category : 'generating - classes' }
OPUMLMetamodelGenerator >> createClassFrom: aClassModel in: aCategoryName [

	| cls |
	(self isDeprecatedModelAlias: aClassModel) ifTrue: [ ^ self createDeprecatedModelAliasFrom: aClassModel in: aCategoryName ].
	cls := self ensureCreateClass: aClassModel name in: aCategoryName.
	aClassModel ownedAttribute ifNotNil: [ :attrib | attrib do: [ :each | self addAttribute: each to: cls ] ].
	aClassModel ownedOperation ifNotNil: [ :ops | ops do: [ :each | self addOperation: each to: cls ] ].
	self addGeneralizationsFrom: aClassModel to: cls.
	self addCommentFrom: aClassModel to: cls.
	^ cls
]

{ #category : 'generating - classes' }
OPUMLMetamodelGenerator >> createDeprecatedModelAliasFrom: aClassModel in: aCategoryName [

	| cls |
	cls := self ensureCreateClass: aClassModel name in: aCategoryName.
	self addCommentFrom: aClassModel to: cls.
	cls
		compileMeta: 'isDeprecated

	^ true'
		classified: 'testing'.
	cls
		compileMeta: ('new

	^ <1s> new' expandMacrosWith: (self classNameFor: 'Package'))
		classified: 'instance creation'.
	^ cls
]

{ #category : 'generating - meta' }
OPUMLMetamodelGenerator >> createElementMeta [

	| cls sourceClass |
	cls := self ensureCreateClass: self metaElementName in: self metaTag.
	cls comment:
		'I am a metaclass for UML classes implementing some behavior for managing the classes and other stuff (like an announcer).'.
	sourceClass := OPUMLMetamodelElementTemplate.
	sourceClass instVarNames do: [ :each | cls addInstVarNamed: each ].
	sourceClass methods do: [ :each | cls addMethod: (self cbMethodFrom: each) ].
	sourceClass class methods do: [ :each | cls addMetaMethod: (self cbMethodFrom: each) ].
	cls addMethod: (CBMethod new
			 source: ('metaElementClass
	^ <1s>' expandMacrosWith: (self classNameFor: self metaElementName));
			 protocolName: 'accessing').
	cls addMethod: (CBMethod new
			 source: ('umlClassPrefix
	^ ''<1s>''' expandMacrosWith: self classPrefix);
			 protocolName: 'accessing').
	cls addMethod: (CBMethod new
			 source: 'isBidirectionalToOneSlotNamed: aSlotName
	| setter |
	setter := self class lookupSelector: (aSlotName , '':'') asSymbol.
	^ setter isNotNil and: [ setter refersToLiteral: OPUMLToOneLink binding ]';
			 protocolName: 'copying').
	cls addMethod: (CBMethod new
			 source: 'postCopySlotValue: aValue forSlotNamed: aSlotName
	(aValue isKindOf: OPUMLToManyLinks) ifTrue: [ ^ nil ].
	aValue class == OrderedCollection ifTrue: [ ^ aValue copy ].
	(self isBidirectionalToOneSlotNamed: aSlotName) ifTrue: [ ^ nil ].
	^ aValue';
			 protocolName: 'copying').
	^ cls
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> defaultValueFrom: aDefaultValue [
	(self isEnumValue: aDefaultValue)
		ifTrue: [ ^ (self classNameFor: aDefaultValue type name) , ' new ' , aDefaultValue instance name ].
	aDefaultValue value ifNotNil: [ ^ aDefaultValue value ].
	^ self defaultValues
		detect: [ :pair | aDefaultValue className endsWith: pair key ]
		ifFound: [ :pair | pair value ]
		ifNone: [ nil ]
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> defaultValues [
	| literals |
	"	defaultValues ifNotNil: [ ^ defaultValues ]."
	literals := (sourceModel packagedElement detect: [ :each | each name = 'Values' ])
		packagedElement select: [ :each | each name beginsWith: 'Literal' ].
	defaultValues := literals
		collect: [ :each | 
			| key value |
			key := each name.
			value := each ownedAttribute
				ifNil: [ nil ]
				ifNotNil: [ (each ownedAttribute detect: [ :attr | attr name = 'value' ]) defaultValue value ].
			key -> value ].
	^ defaultValues
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> derivedUnionMethodSourceFor: aDerivedUnion selector: unionSelector contributors: contributors comment: aComment [

	^ String streamContents: [ :stream |
			  stream << unionSelector.
			  stream cr.
			  stream tab.
			  stream << '"'.
			  stream << aComment.
			  stream << '"'.
			  stream cr.
			  (aDerivedUnion isMultivalued and: [ contributors size > 1 ]) ifTrue: [
					  stream tab.
					  stream << '| collectedElements |'.
					  stream cr ].
			  stream tab.
			  stream << 'self == self identity ifFalse: [ ^ self identity '.
			  stream << unionSelector.
			  stream << ' ].'.
			  stream cr.
			  aDerivedUnion isMultivalued
				  ifTrue: [ self writeMultivaluedDerivedUnionBodyFor: contributors on: stream ]
				  ifFalse: [ self writeSingleValuedDerivedUnionBodyFor: contributors on: stream ] ]
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> generalizationsOf: aClassModel [

	^ aClassModel generalization
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAll [

	self createTargetPackage.
	self buildClasses.
	^ self changes
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAllClasses [
	self sourceModel packagedElement
		do: [ :pkg | 
			pkg packagedElement
				select: [ :each | each isKindOf: BootUMLClass ]
				thenDo: [ :each | self createClassFrom: each in: pkg name ] ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAllDelegationMethods [

	self allClassesInModel
		reject: [ :each | self isDeprecatedModelAlias: each ]
		thenDo: [ :each | self addDelegationMethodsFrom: each to: (classes at: each name) ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAllDerivedUnions [

	self allClassesInModel
		reject: [ :each | self isDeprecatedModelAlias: each ]
		thenDo: [ :each | self addDerivedUnionMethodsFrom: each to: (classes at: each name) ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAllEnums [
	self sourceModel packagedElement
		do: [ :pkg | 
			pkg packagedElement
				select: [ :each | each isKindOf: BootUMLEnumeration  ]
				thenDo: [ :each | self createEnumFrom: each in: pkg name ] ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> generateAllSubsetSelectors [

	self allClassesInModel
		reject: [ :each | self isDeprecatedModelAlias: each ]
		thenDo: [ :each | self addSubsetSelectorsMethodFrom: each to: (classes at: each name) ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> inheritedProtocolFor: aSelector startingAtClassNamed: aClassName in: classEntriesByName [

	classEntriesByName
		at: aClassName
		ifPresent: [ :entry |
				entry value at: aSelector ifPresent: [ :method | ^ method protocolName ].
				^ self inheritedProtocolFor: aSelector startingAtClassNamed: entry key in: classEntriesByName ]
		ifAbsent: [
				| liveSuperclass |
				liveSuperclass := self class environment at: aClassName ifAbsent: [ ^ nil ].
				^ (liveSuperclass lookupSelector: aSelector) ifNotNil: [ :method | method protocolName asString ] ]
]

{ #category : 'testing' }
OPUMLMetamodelGenerator >> isDeprecatedModelAlias: aClassModel [

	^ aClassModel name = 'Model'
]

{ #category : 'testing' }
OPUMLMetamodelGenerator >> isEnumValue: anElement [
	^ (anElement className endsWith: 'InstanceValue') and: [ anElement type className endsWith: 'Enumeration' ]
]

{ #category : 'testing' }
OPUMLMetamodelGenerator >> isLiteralSpecification: anElement [
	^ anElement isNotNil and: [ (anElement instVarNamed: #sharedGeneralizations) includesKey: #LiteralSpecification ]
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> literalSymbolArrayStringFor: aCollectionOfSymbols [

	^ String streamContents: [ :stream |
			  stream << '#( '.
			  aCollectionOfSymbols
				  do: [ :each |
						  stream << '#'.
						  stream << each ]
				  separatedBy: [ stream << ' ' ].
			  stream << ' )' ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> loadTemplateMethods [

	| allClasses |
	allClasses := self allClassesInModel.
	self templateClasses do: [ :cls |
			| template |
			template := cls new.
			template supportedClasses do: [ :name |
					| classModel |
					classModel := allClasses detect: [ :each | each name = name ].
					classModel ownedOperation ifNotNil: [ :operations |
						operations do: [ :op | (template methodsFor: op inClassNamed: name) ifNotEmpty: [ :methods | op method: methods ] ] ] ] ]
]

{ #category : 'generating - meta' }
OPUMLMetamodelGenerator >> metaElementName [

	^ 'MetaElement'
]

{ #category : 'generating - meta' }
OPUMLMetamodelGenerator >> metaTag [

	^ 'Meta'
]

{ #category : 'generating - operations' }
OPUMLMetamodelGenerator >> operationMethodBuilderFor: anOperationModel selector: aSelector [

	| methodBuilder |
	methodBuilder := CBMethodBuilder new selector: aSelector.
	methodBuilder addComment: (self commentIn: anOperationModel).
	methodBuilder addLine: ''.
	anOperationModel precondition ifNotNil: [ :preconditions |
			preconditions do: [ :pre |
					methodBuilder addComment: (String streamContents: [ :stream |
							 stream << pre name << ': {' << pre specification language first << '} ' << pre specification body first ]) ] ].
	anOperationModel bodyCondition ifNotNil: [ :bodyCond |
			| spec |
			spec := bodyCond specification.
			spec body withIndexDo: [ :each :i |
				methodBuilder addComment: (String streamContents: [ :stream | stream << '{' << (spec language at: i) << '} ' << each ]) ] ].
	methodBuilder addLine: ''.
	^ methodBuilder
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> ownedCommentsOf: anElement [

	^ anElement ownedComment
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> ownedLiteralsOf: anEnumModel [

	^ anEnumModel ownedLiteral
]

{ #category : 'retrieving' }
OPUMLMetamodelGenerator >> parentFor: aClassName [

	aClassName = 'MetaElement' ifTrue: [ ^ 'Object' ].
	aClassName = 'Element' ifTrue: [ ^ self classNameFor: 'MetaElement' ].
	aClassName = 'Model' ifTrue: [ ^ self classNameFor: 'Package' ].
	^ self classNameFor: 'Element'
]

{ #category : 'accessing' }
OPUMLMetamodelGenerator >> propertyResolver [

	^ propertyResolver ifNil: [ propertyResolver := OPUMLMetamodelPropertyResolver on: sourceModel ]
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> reconcileSuperclassProtocols [

	| classEntriesByName |
	classEntriesByName := Dictionary new.
	classes valuesDo: [ :cbClass |
			| methodMap |
			methodMap := Dictionary new.
			cbClass selectors with: cbClass methods do: [ :selector :method | methodMap at: selector put: method ].
			classEntriesByName at: cbClass name asSymbol put: cbClass parent asSymbol -> methodMap ].
	classes valuesDo: [ :cbClass |
			cbClass selectors with: cbClass methods do: [ :selector :method |
					(self inheritedProtocolFor: selector startingAtClassNamed: cbClass parent asSymbol in: classEntriesByName) ifNotNil: [
						:protocol | method protocolName: protocol ] ] ]
]

{ #category : 'accessing' }
OPUMLMetamodelGenerator >> sourceModel: anObject [

	super sourceModel: anObject.
	propertyResolver := nil
]

{ #category : 'generating' }
OPUMLMetamodelGenerator >> templateClasses [

	^ OPUMLMetamodelGeneratorTemplates allSubclasses copyWithout: OPUMLMetaGenTemplate
]

{ #category : 'generating - attributes' }
OPUMLMetamodelGenerator >> toManyLinkExpressionFor: anAttributeModel [

	| resolver opposite base modifiers isComposite supersets |
	resolver := self propertyResolver.
	opposite := resolver oppositeOf: anAttributeModel.
	base := opposite ifNil: [ 'OPUMLToManyLinks on: self identity' ] ifNotNil: [
			        opposite isMultivalued
				        ifTrue: [ 'OPUMLManyToManyLinks on: self identity opposite: #' , (self attributeNameFor: opposite) ]
				        ifFalse: [
						        String streamContents: [ :stream |
								        stream << 'OPUMLToManyLinks on: self identity opposite: #'.
								        stream << (self attributeNameFor: opposite).
								        stream << ':' ] ] ].
	modifiers := OrderedCollection new.
	isComposite := resolver isComposite: anAttributeModel.
	(isComposite or: [ resolver hasAnyConcreteSubsets: anAttributeModel ]) ifTrue: [
		modifiers add: 'slotSelector: #' , (self attributeNameFor: anAttributeModel) ].
	isComposite ifTrue: [ modifiers add: 'beComposite' ].
	(isComposite and: [ resolver isNamespaceMember: anAttributeModel ]) ifTrue: [ modifiers add: 'beNamespaceMember' ].
	supersets := resolver concreteSupersetSelectorsOf: anAttributeModel.
	supersets ifNotEmpty: [ modifiers add: 'supersetSelectors: ' , (self literalSymbolArrayStringFor: supersets) ].
	modifiers ifEmpty: [ ^ base ].
	^ String streamContents: [ :stream |
			  stream << '('.
			  stream << base.
			  stream << ') '.
			  modifiers do: [ :each |
					  stream << each.
					  stream << '; ' ].
			  stream << 'yourself' ]
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> writeMultivaluedDerivedUnionBodyFor: contributors on: aStream [

	| resolver |
	resolver := self propertyResolver.
	contributors ifEmpty: [
			aStream tab.
			aStream << '^ #(  )'.
			^ self ].
	contributors size = 1 ifTrue: [
			| onlyContributor selector |
			onlyContributor := contributors first.
			selector := resolver selectorFor: onlyContributor.
			aStream tab.
			onlyContributor isMultivalued
				ifTrue: [
						aStream << '^ self '.
						aStream << selector.
						aStream << ' asArray' ]
				ifFalse: [
						aStream << '^ self '.
						aStream << selector.
						aStream << ' ifNil: [ #(  ) ] ifNotNil: [ :eachElement | { eachElement } ]' ].
			^ self ].
	aStream tab.
	aStream << 'collectedElements := OrderedCollection new.'.
	aStream cr.
	contributors do: [ :each |
			| selector |
			selector := resolver selectorFor: each.
			aStream tab.
			each isMultivalued
				ifTrue: [
						aStream << 'self '.
						aStream << selector.
						aStream << ' do: [ :each | collectedElements addIfNotPresent: each ].' ]
				ifFalse: [
						aStream << 'self '.
						aStream << selector.
						aStream << ' ifNotNil: [ :eachElement | collectedElements addIfNotPresent: eachElement ].' ].
			aStream cr ].
	aStream tab.
	aStream << '^ collectedElements asArray'
]

{ #category : 'generating - methods' }
OPUMLMetamodelGenerator >> writeSingleValuedDerivedUnionBodyFor: contributors on: aStream [

	| resolver |
	resolver := self propertyResolver.
	contributors ifEmpty: [
			aStream tab.
			aStream << '^ nil'.
			^ self ].
	contributors allButLast do: [ :each |
			aStream tab.
			aStream << 'self '.
			aStream << (resolver selectorFor: each).
			aStream << ' ifNotNil: [ :eachElement | ^ eachElement ].'.
			aStream cr ].
	aStream tab.
	aStream << '^ self '.
	aStream << (resolver selectorFor: contributors last)
]
