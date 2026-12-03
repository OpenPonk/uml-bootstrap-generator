"
Resolves UML 2.5 structural property metadata, composite containment, concrete-to-concrete subsetting, property redefinitions, and per-class derived-union contributors from a bootstrap UML metamodel graph.
"
Class {
	#name : 'OPUMLMetamodelPropertyResolver',
	#superclass : 'Object',
	#instVars : [
		'sourceModel',
		'allProperties',
		'ownerOfProperty',
		'oppositeOfProperty',
		'transitiveSupersetsCache',
		'namespaceOwnedMemberProperty',
		'propertiesWithConcreteSubsets'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Metamodel-Generator'
}

{ #category : 'instance creation' }
OPUMLMetamodelPropertyResolver class >> on: aSourceModel [

	^ self new initializeOn: aSourceModel
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> allVisiblePropertiesOf: aClassModel [

	| visibleClasses properties |
	visibleClasses := OrderedCollection new.
	self collectSuperclassesOf: aClassModel into: visibleClasses.
	visibleClasses addIfNotPresent: aClassModel.
	properties := OrderedCollection new.
	visibleClasses do: [ :eachClass |
		eachClass ownedAttribute ifNotNil: [ :attributes |
			attributes do: [ :eachAttribute | properties addIfNotPresent: eachAttribute ] ] ].
	^ properties
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> asPlural: aString [

	(aString endsWith: 's') ifTrue: [ ^ aString , 'es' ].
	(aString endsWith: 'y') ifTrue: [ ^ (aString withoutSuffix: 'y') , 'ies' ].
	^ aString , 's'
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> booleanFlagFrom: aValue [

	^ aValue isNotNil and: [ aValue isNotEmpty and: [ aValue first ] ]
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> collectSuperclassesOf: aClassModel into: aCollection [

	aClassModel generalization ifNil: [ ^ self ].
	aClassModel generalization do: [ :eachGeneralization |
			| superClass |
			superClass := eachGeneralization general.
			(aCollection includes: superClass) ifFalse: [
					self collectSuperclassesOf: superClass into: aCollection.
					aCollection addIfNotPresent: superClass ] ]
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> concreteSupersetSelectorsOf: aProperty [

	| ownSlotSelector supersetSelectors |
	ownSlotSelector := self slotSelectorFor: aProperty.
	supersetSelectors := OrderedCollection new.
	(self directConcreteSupersetsOf: aProperty) do: [ :eachSuperset |
			| supersetSlotSelector |
			supersetSlotSelector := self slotSelectorFor: eachSuperset.
			supersetSlotSelector = ownSlotSelector ifFalse: [ supersetSelectors addIfNotPresent: supersetSlotSelector ] ].
	^ supersetSelectors sorted asArray
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> derivedUnionContributorsOf: aDerivedUnion inClass: aClassModel [

	| visibleProperties redefinedProperties candidates pruned bySelector |
	visibleProperties := self allVisiblePropertiesOf: aClassModel.
	redefinedProperties := IdentitySet new.
	visibleProperties do: [ :eachProperty |
		eachProperty redefinedProperty ifNotNil: [ :redefinitions | redefinedProperties addAll: redefinitions ] ].
	candidates := visibleProperties select: [ :eachProperty |
			              eachProperty ~= aDerivedUnion and: [
					              (self isDerivedUnion: eachProperty) not and: [
						              (redefinedProperties includes: eachProperty) not and: [
							              (self transitiveSupersetsOf: eachProperty) includes: aDerivedUnion ] ] ] ].
	pruned := candidates reject: [ :eachProperty |
			          | supersets |
			          supersets := self transitiveSupersetsOf: eachProperty.
			          candidates anySatisfy: [ :otherProperty |
					          otherProperty ~= eachProperty and: [
							          (self isDerived: otherProperty) not and: [
								          (self transitiveRedefinitionsOf: otherProperty) anySatisfy: [ :eachRedefined |
									          supersets includes: eachRedefined ] ] ] ] ].
	bySelector := Dictionary new.
	pruned do: [ :eachProperty | bySelector at: (self selectorFor: eachProperty) put: eachProperty ].
	^ bySelector keys sorted collect: [ :eachSelector | bySelector at: eachSelector ]
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> derivedUnionsFor: aClassModel [

	| unions |
	unions := (self allVisiblePropertiesOf: aClassModel) select: [ :eachProperty |
		          (self isDerivedUnion: eachProperty) and: [ (#( 'owner' 'namespace' ) includes: eachProperty name) not ] ].
	^ (unions sorted: [ :first :second | (self selectorFor: first) <= (self selectorFor: second) ]) asArray
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> directConcreteSupersetsOf: aProperty [

	| supersets |
	((self isDerived: aProperty) or: [ (self redefinedAliasTargetOf: aProperty) isNotNil ]) ifTrue: [ ^ #(  ) ].
	supersets := OrderedCollection new.
	aProperty subsettedProperty ifNotNil: [ :subsetted |
			subsetted do: [ :eachSuperset |
					((ownerOfProperty includesKey: eachSuperset) and: [ (self isDerived: eachSuperset) not ]) ifTrue: [
						supersets addIfNotPresent: eachSuperset ] ] ].
	^ supersets asArray
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> hasAnyConcreteSubsets: aProperty [

	^ propertiesWithConcreteSubsets includes: aProperty
]

{ #category : 'initialization' }
OPUMLMetamodelPropertyResolver >> indexClassesAndProperties [

	ownerOfProperty := IdentityDictionary new.
	allProperties := OrderedCollection new.
	sourceModel packagedElement do: [ :eachPackage |
			eachPackage packagedElement select: [ :each | each isKindOf: BootUMLClass ] thenDo: [ :eachClass |
					eachClass ownedAttribute ifNotNil: [ :attributes |
							attributes do: [ :eachAttribute |
									ownerOfProperty at: eachAttribute put: eachClass.
									allProperties add: eachAttribute ] ] ] ].
	namespaceOwnedMemberProperty := allProperties detect: [ :each |
		                                (ownerOfProperty at: each) name = 'Namespace' and: [ each name = 'ownedMember' ] ]
]

{ #category : 'initialization' }
OPUMLMetamodelPropertyResolver >> indexOppositesAndSubsets [

	oppositeOfProperty := IdentityDictionary new.
	allProperties do: [ :eachProperty |
			eachProperty association ifNotNil: [ :associations |
					| association navigableEnds |
					association := associations first.
					navigableEnds := association memberEnd \ (association ownedEnd ifNil: [ #(  ) ]).
					navigableEnds
						detect: [ :eachEnd | eachEnd ~= eachProperty ]
						ifFound: [ :oppositeEnd | oppositeOfProperty at: eachProperty put: oppositeEnd ] ] ].
	propertiesWithConcreteSubsets := IdentitySet new.
	allProperties do: [ :eachProperty | propertiesWithConcreteSubsets addAll: (self directConcreteSupersetsOf: eachProperty) ]
]

{ #category : 'initialization' }
OPUMLMetamodelPropertyResolver >> initializeOn: aSourceModel [

	sourceModel := aSourceModel.
	transitiveSupersetsCache := IdentityDictionary new.
	self indexClassesAndProperties.
	self indexOppositesAndSubsets
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> inverseIndexHelperSelectorFor: aProperty [

	^ ('basic' , (self selectorFor: aProperty) asString capitalized) asSymbol
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isComposite: aProperty [

	^ aProperty aggregation isNotNil and: [ aProperty aggregation isNotEmpty and: [ aProperty aggregation first = 'composite' ] ]
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isDerived: aProperty [

	^ self booleanFlagFrom: aProperty isDerived
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isDerivedUnion: aProperty [

	^ self booleanFlagFrom: aProperty isDerivedUnion
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isInverseIndexProperty: aProperty [

	| opposite |
	opposite := self oppositeOf: aProperty.
	^ (self isDerived: aProperty) and: [
			  (self isDerivedUnion: aProperty) not and: [
					  (self isReadOnly: aProperty) and: [
						  aProperty isMultivalued and: [
							  opposite isNotNil and: [ (self isDerived: opposite) not and: [ opposite isMultivalued not ] ] ] ] ] ]
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isNamespaceMember: aProperty [

	^ (self transitiveSupersetsOf: aProperty) includes: namespaceOwnedMemberProperty
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isPackageOppositeProperty: aProperty [

	| opposite |
	(self isDerived: aProperty) ifTrue: [ ^ false ].
	opposite := self oppositeOf: aProperty.
	^ opposite isNotNil and: [ (self isDerived: opposite) and: [ self isComposite: opposite ] ]
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isReadOnly: aProperty [

	^ self booleanFlagFrom: aProperty isReadOnly
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> isWritableDerivedManyToMany: aProperty [

	| opposite |
	opposite := self oppositeOf: aProperty.
	^ (self isDerived: aProperty) and: [
			  (self isDerivedUnion: aProperty) not and: [
					  (self isReadOnly: aProperty) not and: [
						  aProperty isMultivalued and: [ opposite isNotNil and: [ (self isDerived: opposite) not and: [ opposite isMultivalued ] ] ] ] ] ]
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> oppositeOf: aProperty [

	^ oppositeOfProperty at: aProperty ifAbsent: [ nil ]
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> ownerClassOf: aProperty [

	^ ownerOfProperty at: aProperty
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> redefinedAliasTargetOf: aProperty [

	| redefinitions target opposite targetOpposite |
	(self isDerived: aProperty) ifTrue: [ ^ nil ].
	redefinitions := aProperty redefinedProperty ifNil: [ ^ nil ].
	redefinitions size = 1 ifFalse: [ ^ nil ].
	target := redefinitions first.
	((ownerOfProperty includesKey: target) and: [
		 (self isDerived: target) not and: [ (self selectorFor: aProperty) ~= (self selectorFor: target) ] ]) ifFalse: [ ^ nil ].
	opposite := self oppositeOf: aProperty.
	opposite ifNil: [ ^ target ].
	targetOpposite := self oppositeOf: target.
	(targetOpposite isNotNil and: [ (self selectorFor: opposite) = (self selectorFor: targetOpposite) ]) ifTrue: [ ^ target ].
	^ nil
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> selectorFor: aProperty [

	| name |
	name := aProperty name.
	name = 'class' ifTrue: [ name := 'owningClass' ].
	aProperty isMultivalued ifTrue: [ name := self asPlural: name ].
	^ name asSymbol
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolver >> slotSelectorFor: aProperty [

	| selector |
	selector := self selectorFor: aProperty.
	^ aProperty isMultivalued
		  ifTrue: [ selector ]
		  ifFalse: [ (selector , ':') asSymbol ]
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> subsetSelectorsMapFor: aClassModel [

	| map |
	map := Dictionary new.
	(self allVisiblePropertiesOf: aClassModel) do: [ :eachProperty |
			| subsetSlotSelector |
			subsetSlotSelector := self slotSelectorFor: eachProperty.
			(self directConcreteSupersetsOf: eachProperty) do: [ :eachSuperset |
					| supersetSlotSelector |
					supersetSlotSelector := self slotSelectorFor: eachSuperset.
					supersetSlotSelector = subsetSlotSelector ifFalse: [
						(map at: supersetSlotSelector ifAbsentPut: [ OrderedCollection new ]) addIfNotPresent: subsetSlotSelector ] ] ].
	map keysAndValuesDo: [ :key :value | map at: key put: value sorted asArray ].
	^ map
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> transitiveRedefinitionsOf: aProperty [

	| visited queue |
	visited := IdentitySet with: aProperty.
	queue := OrderedCollection with: aProperty.
	[ queue isNotEmpty ] whileTrue: [
			| current |
			current := queue removeFirst.
			current redefinedProperty ifNotNil: [ :redefinitions |
					redefinitions do: [ :eachRedefined |
							(visited includes: eachRedefined) ifFalse: [
									visited add: eachRedefined.
									queue add: eachRedefined ] ] ] ].
	^ visited
]

{ #category : 'resolving' }
OPUMLMetamodelPropertyResolver >> transitiveSupersetsOf: aProperty [

	^ transitiveSupersetsCache at: aProperty ifAbsentPut: [
			  | visited queue |
			  visited := IdentitySet new.
			  queue := OrderedCollection with: aProperty.
			  [ queue isNotEmpty ] whileTrue: [
					  | current |
					  current := queue removeFirst.
					  current subsettedProperty ifNotNil: [ :subsetted |
							  subsetted do: [ :eachSuperset |
									  (visited includes: eachSuperset) ifFalse: [
											  visited add: eachSuperset.
											  queue add: eachSuperset ] ] ].
					  current redefinedProperty ifNotNil: [ :redefinitions |
							  redefinitions do: [ :eachRedefined |
									  (visited includes: eachRedefined) ifFalse: [
											  visited add: eachRedefined.
											  queue add: eachRedefined ] ] ] ].
			  visited ]
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> usesToManyLinks: aProperty [

	aProperty isMultivalued ifFalse: [ ^ false ].
	^ (self oppositeOf: aProperty) isNotNil or: [
			  (self isComposite: aProperty) or: [
				  (self hasAnyConcreteSubsets: aProperty) or: [ (self concreteSupersetSelectorsOf: aProperty) isNotEmpty ] ] ]
]

{ #category : 'testing' }
OPUMLMetamodelPropertyResolver >> usesToOneLink: aProperty [

	aProperty isMultivalued ifTrue: [ ^ false ].
	^ (self oppositeOf: aProperty) isNotNil or: [
			  (self isComposite: aProperty) or: [
				  (self hasAnyConcreteSubsets: aProperty) or: [ (self concreteSupersetSelectorsOf: aProperty) isNotEmpty ] ] ]
]
