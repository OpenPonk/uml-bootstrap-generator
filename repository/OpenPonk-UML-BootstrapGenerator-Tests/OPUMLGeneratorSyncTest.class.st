"
Verifies that the UML bootstrap and metamodel generators stay strictly synchronized with the live generated packages, reporting any class, superclass, package, tag, slot, comment, method, AST, or protocol drift.
"
Class {
	#name : 'OPUMLGeneratorSyncTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Metamodel-Generator'
}

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> collectDifferencesBetweenGenerated: aCBClass andLive: aLiveClass inPackage: aPackage into: differences [

	self
		collectMetadataDifferencesBetweenGenerated: aCBClass
		andLive: aLiveClass
		inPackage: aPackage
		into: differences.
	self
		collectMethodSetDifferencesBetweenGenerated: aCBClass
		andLive: aLiveClass
		inPackage: aPackage
		into: differences
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> collectMetadataDifferencesBetweenGenerated: aCBClass andLive: aLiveClass inPackage: aPackage into: differences [

	aCBClass parent asSymbol = aLiveClass superclass name ifFalse: [
			differences add: (self
					 describeClass: aCBClass name
					 issue: (self describeMismatch: 'superclass' expected: aCBClass parent actual: aLiveClass superclass name)) ].
	aCBClass packageName = aPackage name ifFalse: [
			differences add:
				(self
					 describeClass: aCBClass name
					 issue: (self describeMismatch: 'package' expected: aCBClass packageName actual: aPackage name)) ].
	aCBClass packageTag = aLiveClass packageTagName asString ifFalse: [
			differences add: (self
					 describeClass: aCBClass name
					 issue: (self describeMismatch: 'tag' expected: aCBClass packageTag actual: aLiveClass packageTagName asString)) ].
	aCBClass instanceVariables sorted = aLiveClass instVarNames sorted ifFalse: [
			differences add: (self
					 describeClass: aCBClass name
					 issue: (self describeMismatch: 'slots' expected: aCBClass instanceVariables sorted actual: aLiveClass instVarNames sorted)) ].
	aCBClass metaInstanceVariables sorted = aLiveClass class instVarNames sorted ifFalse: [
			differences add: (self
					 describeClass: aCBClass name
					 issue:
					 (self
						  describeMismatch: 'class slots'
						  expected: aCBClass metaInstanceVariables sorted
						  actual: aLiveClass class instVarNames sorted)) ].
	aCBClass comment ifNotNil: [ :commentText |
			commentText withUnixLineEndings = aLiveClass comment withUnixLineEndings ifFalse: [
				differences add: (self describeClass: aCBClass name issue: 'comment differs') ] ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> collectMethodDifferencesBetween: generatedBySelector andLive: liveMethods labeled: aClassLabel into: differences [

	| liveBySelector |
	liveBySelector := Dictionary new.
	liveMethods do: [ :each | liveBySelector at: each selector put: each ].
	differences addAll: ((generatedBySelector keys difference: liveBySelector keys) sorted collect: [ :selector |
			 self describeMethod: selector labeled: aClassLabel issue: 'missing in live package' ]).
	differences addAll: ((liveBySelector keys difference: generatedBySelector keys) sorted collect: [ :selector |
			 self describeMethod: selector labeled: aClassLabel issue: 'unexpected in live package' ]).
	(generatedBySelector keys intersection: liveBySelector keys) sorted do: [ :selector |
			self
				collectSingleMethodDifferencesBetween: (generatedBySelector at: selector)
				andLive: (liveBySelector at: selector)
				labeled: aClassLabel
				into: differences ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> collectMethodSetDifferencesBetweenGenerated: aCBClass andLive: aLiveClass inPackage: aPackage into: differences [

	| generatedInstanceMethods generatedClassMethods |
	generatedInstanceMethods := Dictionary new.
	aCBClass selectors with: aCBClass methods do: [ :selector :method | generatedInstanceMethods at: selector put: method ].
	self
		collectMethodDifferencesBetween: generatedInstanceMethods
		andLive: (aLiveClass methods select: [ :each | each package = aPackage ])
		labeled: aCBClass name
		into: differences.
	generatedClassMethods := Dictionary new.
	aCBClass metaMethods do: [ :method | generatedClassMethods at: method selector put: method ].
	self
		collectMethodDifferencesBetween: generatedClassMethods
		andLive: (aLiveClass class methods select: [ :each | each package = aPackage ])
		labeled: aCBClass name , ' class'
		into: differences
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> collectSingleMethodDifferencesBetween: generatedMethod andLive: liveMethod labeled: aClassLabel into: differences [

	(OCParser parseMethod: generatedMethod source) = liveMethod ast ifFalse: [
		differences add: (self describeMethod: liveMethod selector labeled: aClassLabel issue: 'AST differs') ].
	generatedMethod protocolName asString = liveMethod protocolName asString ifFalse: [
			differences add: (self
					 describeMethod: liveMethod selector
					 labeled: aClassLabel
					 issue:
					 (self describeMismatch: 'protocol' expected: generatedMethod protocolName asString actual: liveMethod protocolName asString)) ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> describeClass: aClassName issue: aMessage [

	^ String streamContents: [ :stream |
			  stream << aClassName.
			  stream << ': '.
			  stream << aMessage ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> describeMethod: aSelector labeled: aClassLabel issue: aMessage [

	^ String streamContents: [ :stream |
			  stream << aClassLabel.
			  stream << '>>#'.
			  stream << aSelector.
			  stream << ': '.
			  stream << aMessage ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> describeMismatch: aLabel expected: expectedValue actual: actualValue [

	^ String streamContents: [ :stream |
			  stream << aLabel.
			  stream << ' expected '.
			  stream print: expectedValue.
			  stream << ' but got '.
			  stream print: actualValue ]
]

{ #category : 'asserting' }
OPUMLGeneratorSyncTest >> differencesBetweenGeneratedClasses: generatedClasses andPackageNamed: aPackageName ignoringClasses: ignoredClassNames [

	| targetPackage generatedByName liveByName differences |
	targetPackage := self packageOrganizer packageNamed: aPackageName.
	generatedByName := Dictionary new.
	generatedClasses do: [ :each | generatedByName at: each name asSymbol put: each ].
	liveByName := Dictionary new.
	targetPackage definedClasses
		reject: [ :each | each isTrait or: [ ignoredClassNames includes: each name ] ]
		thenDo: [ :each | liveByName at: each name put: each ].
	differences := OrderedCollection new.
	differences addAll: ((generatedByName keys difference: liveByName keys) sorted collect: [ :className |
			 self describeClass: className issue: 'missing in live package' ]).
	differences addAll: ((liveByName keys difference: generatedByName keys) sorted collect: [ :className |
			 self describeClass: className issue: 'unexpected in live package' ]).
	(generatedByName keys intersection: liveByName keys) sorted do: [ :className |
			self
				collectDifferencesBetweenGenerated: (generatedByName at: className)
				andLive: (liveByName at: className)
				inPackage: targetPackage
				into: differences ].
	^ differences asArray
]

{ #category : 'tests' }
OPUMLGeneratorSyncTest >> testBootstrapGeneratorMatchesLivePackage [

	| generator differences |
	generator := OPUMLBootstrapGenerator newDefault.
	self assert: generator classPrefix equals: 'BootUML'.
	self assert: generator packageName equals: 'OpenPonk-UML-Bootstrap'.
	generator buildClasses.
	differences := self
		               differencesBetweenGeneratedClasses: generator classes values
		               andPackageNamed: 'OpenPonk-UML-Bootstrap'
		               ignoringClasses: #( #ManifestOpenPonkUMLBootstrap #OPUMLBootstrapObject ).
	self assert: differences equals: #(  )
]

{ #category : 'tests' }
OPUMLGeneratorSyncTest >> testMetamodelGeneratorMatchesLivePackage [

	| generator differences |
	generator := OPUMLMetamodelGenerator newDefault.
	self assert: generator classPrefix equals: 'OPUML'.
	self assert: generator packageName equals: 'OpenPonk-UML-Metamodel'.
	generator buildClasses.
	differences := self
		               differencesBetweenGeneratedClasses: generator classes values
		               andPackageNamed: 'OpenPonk-UML-Metamodel'
		               ignoringClasses: #( #ManifestOpenPonkUMLMetamodel ).
	self assert: differences equals: #(  )
]
