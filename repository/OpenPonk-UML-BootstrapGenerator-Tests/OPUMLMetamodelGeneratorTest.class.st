"
I am a unit test class verifying the complete generation pipeline of OPUMLMetamodelGenerator, including the accurate construction of operations, handling of multiplicities, application of default values, and generation of multiple-inheritance delegation methods.
"
Class {
	#name : 'OPUMLMetamodelGeneratorTest',
	#superclass : 'TestCase',
	#instVars : [
		'generator',
		'preexistingPackages'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Metamodel-Generator'
}

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest class >> umlBootstrapModel [

	<script: 'self umlBootstrapModel inspect'>
	^ OPUMLMetamodelGenerator umlBootstrapModel
]

{ #category : 'asserting' }
OPUMLMetamodelGeneratorTest >> assertMethod: actualCode equals: expectedCode [
	self
		assert: (OCParser parseMethod: actualCode) formattedCode withUnixLineEndings
		equals: (OCParser parseMethod: expectedCode) formattedCode withUnixLineEndings
]

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest >> attribute: anAttributeName inClass: aClassName [
	^ (self findClass: aClassName) ownedAttribute
		detect: [ :each | each name = anAttributeName ]
]

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest >> findClass: aName [
	^ (self model packagedElement flatCollect: #packagedElement)
		detect: [ :each | each name = aName ]
]

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest >> findElement: aName [
	^ (self model packagedElement flatCollect: #packagedElement)
		detect: [ :each | each name = aName ]
]

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest >> model [
	^ self class umlBootstrapModel
]

{ #category : 'accessing' }
OPUMLMetamodelGeneratorTest >> operation: anOperationName inClass: aClassName [
	^ (self findClass: aClassName) ownedOperation
		detect: [ :each | each name = anOperationName ]
]

{ #category : 'running' }
OPUMLMetamodelGeneratorTest >> setUp [

	super setUp.
	preexistingPackages := #( 'Generated-UMLMetamodelTest' 'TestGenerated123' ) select: [ :each |
		                       self packageOrganizer hasPackage: each ].
	generator := OPUMLMetamodelGenerator new.
	generator sourceModel: self model.
	generator classPrefix: 'MBUT'.
	generator packageName: 'Generated-UMLMetamodelTest'
]

{ #category : 'running' }
OPUMLMetamodelGeneratorTest >> tearDown [

	| existing |
	existing := preexistingPackages ifNil: [ #(  ) ].
	#( 'Generated-UMLMetamodelTest' 'TestGenerated123' ) do: [ :each |
			(existing includes: each) ifFalse: [
					self packageOrganizer
						packageNamed: each
						ifPresent: [ :package | package isEmpty ifTrue: [ self packageOrganizer removePackage: package ] ] ] ].
	super tearDown
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testAddAccessingDelegationMethods [

	| class classModel methods |
	class := CBClass new.
	classModel := self findClass: 'RedefinableElement'.
	generator createClassFrom: (self findClass: 'Element') in: 'CommonStructure'.
	generator createClassFrom: (self findClass: 'NamedElement') in: 'CommonStructure'.
	generator addDelegationMethodsFrom: classModel to: class.
	methods := class methods collect: [ :each | each selector -> each protocolName ].
	self assertCollection: methods includesAll: { ('nameExpression' -> 'accessing - NamedElement') }.
	self assertMethod: (class methods detect: [ :each | each selector = 'nameExpression' ]) source equals: 'nameExpression
	^ (sharedGeneralizations at: #NamedElement) nameExpression'.
	self assertCollection: methods includesAll: { ('nameExpression:' -> 'accessing - NamedElement') }.
	self
		assertMethod: (class methods detect: [ :each | each selector = 'nameExpression:' ]) source
		equals: 'nameExpression: aStringExpression
	(sharedGeneralizations at: #NamedElement) nameExpression: aStringExpression'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeDerivedUnionOwnerAndNamespace [

	| elementClass namedElementClass |
	elementClass := CBClass new.
	generator addAttribute: (self attribute: 'owner' inClass: 'Element') to: elementClass.
	self assertEmpty: elementClass instanceVariables.
	self assert: elementClass selectors equals: #( #owner ).
	self assertMethod: (elementClass methodNamed: #owner) source equals: 'owner
	"The Element that owns this Element."
	^ self identity compositeOwner'.

	namedElementClass := CBClass new.
	generator addAttribute: (self attribute: 'namespace' inClass: 'NamedElement') to: namedElementClass.
	self assertEmpty: namedElementClass instanceVariables.
	self assert: namedElementClass selectors equals: #( #namespace ).
	self assertMethod: (namedElementClass methodNamed: #namespace) source equals: 'namespace
	"Specifies the Namespace that owns the NamedElement."
	self identity compositeOwnerIsNamespaceMember ifTrue: [ ^ self identity compositeOwner ].
	^ nil'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeInverseIndexAndDerivedNonUnion [

	| vertexClass transitionClass namedElementClass namespaceClass typeClass |
	vertexClass := CBClass new.
	generator addAttribute: (self attribute: 'incoming' inClass: 'Vertex') to: vertexClass.
	self assert: vertexClass instanceVariables equals: #( #incomings ).
	self assertCollection: vertexClass selectors hasSameElements: #( #basicIncomings #incomings ).
	self assert: (vertexClass methodNamed: #basicIncomings) protocolName equals: 'private - inverse links'.
	self assertMethod: (vertexClass methodNamed: #incomings) source equals: 'incomings
	"Specifies the Transitions entering this Vertex."
	^ self basicIncomings asArray'.
	self assertMethod: (vertexClass methodNamed: #basicIncomings) source equals: 'basicIncomings
	^ incomings ifNil: [ incomings := OPUMLToManyLinks on: self identity opposite: #target: ]'.

	transitionClass := CBClass new.
	generator addAttribute: (self attribute: 'target' inClass: 'Transition') to: transitionClass.
	self assertMethod: (transitionClass methodNamed: #target:) source equals: 'target: aVertex
	"Designates the target Vertex that is reached when the Transition is taken."
	| anOldTarget |
	anOldTarget := target.
	target := aVertex.
	(OPUMLToOneLink on: self identity slot: #target:)
		oppositeToMany: #basicIncomings;
		updateFrom: anOldTarget to: target'.

	namedElementClass := CBClass new.
	generator addAttribute: (self attribute: 'qualifiedName' inClass: 'NamedElement') to: namedElementClass.
	generator addAttribute: (self attribute: 'clientDependency' inClass: 'NamedElement') to: namedElementClass.
	self assert: namedElementClass instanceVariables equals: #( #clientDependencies ).
	self assertCollection: namedElementClass selectors hasSameElements: #( #qualifiedName #clientDependencies #clientDependencies: ).
	self assertMethod: (namedElementClass methodNamed: #qualifiedName) source equals: 'qualifiedName
	"A name that allows the NamedElement to be identified within a hierarchy of nested Namespaces. It is constructed from the names of the containing Namespaces starting at the root of the hierarchy and ending with the name of the NamedElement itself."
	^ nil'.

	namespaceClass := CBClass new.
	generator addAttribute: (self attribute: 'importedMember' inClass: 'Namespace') to: namespaceClass.
	self assertEmpty: namespaceClass instanceVariables.
	self assert: namespaceClass selectors equals: #( #importedMembers ).
	self assertMethod: (namespaceClass methodNamed: #importedMembers) source equals: 'importedMembers
	"References the PackageableElements that are members of this Namespace as a result of either PackageImports or ElementImports."
	^ #(  )'.

	typeClass := CBClass new.
	generator addAttribute: (self attribute: 'package' inClass: 'Type') to: typeClass.
	self assertEmpty: typeClass instanceVariables.
	self assertEmpty: typeClass selectors
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeManyToMany [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'generalization' inClass: 'GeneralizationSet'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #generalizations ).
	self assert: class selectors equals: #( #generalizations #generalizations: ).
	self assertMethod: class methods first source equals: 'generalizations
	"Designates the instances of Generalization that are members of this GeneralizationSet."
	^ generalizations ifNil: [ generalizations := OPUMLManyToManyLinks on: self identity opposite: #generalizationSets ]'.
	self assertMethod: class methods second source equals: 'generalizations: aGeneralization
	"Designates the instances of Generalization that are members of this GeneralizationSet."
	self generalizations replaceAllWith: aGeneralization'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeManyToNone [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'ownedComment' inClass: 'Element'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #ownedComments ).
	self assert: class selectors equals: #( #ownedComments #ownedComments: ).
	self assertMethod: class methods first source equals: 'ownedComments
	"The Comments owned by this Element."
	^ ownedComments ifNil: [
			  ownedComments := (OPUMLToManyLinks on: self identity)
				                   slotSelector: #ownedComments;
				                   beComposite;
				                   yourself ]'.
	self assertMethod: class methods second source equals: 'ownedComments: aComment
	"The Comments owned by this Element."
	self ownedComments replaceAllWith: aComment'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeManyToNonePlainCollection [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'annotatedElement' inClass: 'Comment'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #annotatedElements ).
	self assert: class selectors equals: #( #annotatedElements #annotatedElements: ).
	self assertMethod: class methods first source equals: 'annotatedElements
	"References the Element(s) being commented."
	^ annotatedElements ifNil: [ annotatedElements := OrderedCollection new ]'.
	self assertMethod: class methods second source equals: 'annotatedElements: anElement
	"References the Element(s) being commented."
	annotatedElements := anElement'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeManyToOne [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'datatype' inClass: 'Property'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #datatype ).
	self assert: class selectors equals: #( #datatype #datatype: ).
	self assertMethod: class methods first source equals: 'datatype
	"The DataType that owns this Property, if any."
	^ datatype'.
	self assertMethod: class methods second source equals: 'datatype: aDataType
	"The DataType that owns this Property, if any."
	| anOldDatatype |
	anOldDatatype := datatype.
	datatype := aDataType.
	(OPUMLToOneLink on: self identity slot: #datatype:)
		oppositeToMany: #ownedAttributes;
		updateFrom: anOldDatatype to: datatype'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeNamedClass [
	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'class' inClass: 'Property'.
	self assert: attribute name equals: 'class'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #(owningClass).
	self assert: class selectors equals: #(owningClass owningClass:)
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeNonNavigableCompositeNamespaceMember [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'packagedElement' inClass: 'Package'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #packagedElements ).
	self assert: class selectors equals: #( #packagedElements #packagedElements: ).
	self assertMethod: class methods first source equals: 'packagedElements
	"Specifies the packageable elements that are owned by this Package."
	^ packagedElements ifNil: [
			  packagedElements := (OPUMLToManyLinks on: self identity)
				                      slotSelector: #packagedElements;
				                      beComposite;
				                      beNamespaceMember;
				                      yourself ]'.
	self assertMethod: class methods second source equals: 'packagedElements: aPackageableElement
	"Specifies the packageable elements that are owned by this Package."
	self packagedElements replaceAllWith: aPackageableElement'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeOneToMany [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'ownedAttribute' inClass: 'DataType'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #ownedAttributes ).
	self assert: class selectors equals: #( #ownedAttributes #ownedAttributes: ).
	self assertMethod: class methods first source equals: 'ownedAttributes
	"The attributes owned by the DataType."
	^ ownedAttributes ifNil: [
			  ownedAttributes := (OPUMLToManyLinks on: self identity opposite: #datatype:)
				                     slotSelector: #ownedAttributes;
				                     beComposite;
				                     beNamespaceMember;
				                     yourself ]'.
	self assertMethod: class methods second source equals: 'ownedAttributes: aProperty
	"The attributes owned by the DataType."
	self ownedAttributes replaceAllWith: aProperty'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeOneToNone [
	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'instance' inClass: 'InstanceValue'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #(instance).
	self assert: class selectors equals: #(instance instance:).
	self assertMethod: class methods first source equals: 'instance
	"The InstanceSpecification that represents the specified value."
	^ instance'.
self assertMethod: class methods second source equals: 'instance: anInstanceSpecification
	"The InstanceSpecification that represents the specified value."
	instance := anInstanceSpecification'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeOneToOne [

	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'parameteredElement' inClass: 'TemplateParameter'.
	generator addAttribute: attribute to: class.
	self assert: class instanceVariables equals: #( #parameteredElement ).
	self assert: class selectors equals: #( #parameteredElement #parameteredElement: ).
	self assertMethod: class methods first source equals: 'parameteredElement
	"The ParameterableElement exposed by this TemplateParameter."
	^ parameteredElement'.
	self assertMethod: class methods second source equals: 'parameteredElement: aParameterableElement
	"The ParameterableElement exposed by this TemplateParameter."
	| anOldParameteredElement |
	anOldParameteredElement := parameteredElement.
	parameteredElement := aParameterableElement.
	(OPUMLToOneLink on: self identity slot: #parameteredElement:)
		oppositeToOne: #templateParameter:;
		updateFrom: anOldParameteredElement to: parameteredElement'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeRedefinedAliases [

	| extensionClass sequenceNodeClass rtsClass |
	extensionClass := CBClass new.
	generator addAttribute: (self attribute: 'ownedEnd' inClass: 'Extension') to: extensionClass.
	self assertEmpty: extensionClass instanceVariables.
	self assert: extensionClass selectors equals: #( #ownedEnd #ownedEnd: ).
	self assertMethod: (extensionClass methodNamed: #ownedEnd) source equals: 'ownedEnd
	"References the end of the extension that is typed by a Stereotype."
	^ self ownedEnds ifEmpty: [ nil ] ifNotEmpty: [ :items | items first ]'.
	self assertMethod: (extensionClass methodNamed: #ownedEnd:) source equals: 'ownedEnd: anExtensionEnd
	"References the end of the extension that is typed by a Stereotype."
	self ownedEnds: (anExtensionEnd ifNil: [ #(  ) ] ifNotNil: [ { anExtensionEnd } ])'.

	sequenceNodeClass := CBClass new.
	generator addAttribute: (self attribute: 'executableNode' inClass: 'SequenceNode') to: sequenceNodeClass.
	self assertEmpty: sequenceNodeClass instanceVariables.
	self assert: sequenceNodeClass selectors equals: #( #executableNodes #executableNodes: ).
	self assertMethod: (sequenceNodeClass methodNamed: #executableNodes) source equals: 'executableNodes
	"The ordered set of ExecutableNodes to be sequenced."
	^ self nodes'.
	self assertMethod: (sequenceNodeClass methodNamed: #executableNodes:) source equals: 'executableNodes: anExecutableNode
	"The ordered set of ExecutableNodes to be sequenced."
	self nodes: anExecutableNode'.

	rtsClass := CBClass new.
	generator addAttribute: (self attribute: 'classifier' inClass: 'RedefinableTemplateSignature') to: rtsClass.
	self assertEmpty: rtsClass instanceVariables.
	self assert: rtsClass selectors equals: #( #classifier #classifier: ).
	self assertMethod: (rtsClass methodNamed: #classifier) source equals: 'classifier
	"The Classifier that owns this RedefinableTemplateSignature."
	^ self template'.
	self assertMethod: (rtsClass methodNamed: #classifier:) source equals: 'classifier: aClassifier
	"The Classifier that owns this RedefinableTemplateSignature."
	self template: aClassifier'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeSingleValuedCompositeAndSubsets [

	| constraintClass operationClass realizationClass propertyClass |
	constraintClass := CBClass new.
	generator addAttribute: (self attribute: 'specification' inClass: 'Constraint') to: constraintClass.
	self assertMethod: (constraintClass methodNamed: #specification:) source equals: 'specification: aValueSpecification
	"A condition that must be true when evaluated in order for the Constraint to be satisfied."
	| anOldSpecification |
	anOldSpecification := specification.
	specification := aValueSpecification.
	(OPUMLToOneLink on: self identity slot: #specification:)
		beComposite;
		updateFrom: anOldSpecification to: specification'.

	operationClass := CBClass new.
	generator addAttribute: (self attribute: 'bodyCondition' inClass: 'Operation') to: operationClass.
	self assertMethod: (operationClass methodNamed: #bodyCondition:) source equals: 'bodyCondition: aConstraint
	"An optional Constraint on the result values of an invocation of this Operation."
	| anOldBodyCondition |
	anOldBodyCondition := bodyCondition.
	bodyCondition := aConstraint.
	(OPUMLToOneLink on: self identity slot: #bodyCondition:)
		beComposite;
		beNamespaceMember;
		supersetSelectors: #( #ownedRules );
		updateFrom: anOldBodyCondition to: bodyCondition'.

	realizationClass := CBClass new.
	generator addAttribute: (self attribute: 'contract' inClass: 'InterfaceRealization') to: realizationClass.
	self assertMethod: (realizationClass methodNamed: #contract:) source equals: 'contract: anInterface
	"References the Interface specifying the conformance contract."
	| anOldContract |
	anOldContract := contract.
	contract := anInterface.
	(OPUMLToOneLink on: self identity slot: #contract:)
		supersetSelectors: #( #suppliers );
		updateFrom: anOldContract to: contract'.

	propertyClass := CBClass new.
	generator addAttribute: (self attribute: 'owningAssociation' inClass: 'Property') to: propertyClass.
	self assertMethod: (propertyClass methodNamed: #owningAssociation:) source equals: 'owningAssociation: anAssociation
	"The owning association of this property, if any."
	| anOldOwningAssociation |
	anOldOwningAssociation := owningAssociation.
	owningAssociation := anAssociation.
	(OPUMLToOneLink on: self identity slot: #owningAssociation:)
		oppositeToMany: #ownedEnds;
		supersetSelectors: #( #association: );
		updateFrom: anOldOwningAssociation to: owningAssociation'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeWithDefaultDefaultValue [
	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'isReadOnly' inClass: 'Activity'.
	generator addAttribute: attribute to: class.
	self assertMethod: (class methodNamed: #isReadOnly) source equals: 'isReadOnly
"If true, this Activity must not make any changes to objects. The default is false (an Activity may make nonlocal changes). (This is an assertion, not an executable property. It may be used by an execution engine to optimize model execution. If the assertion is violated by the Activity, then the model is ill-formed.) "

	^ isReadOnly ifNil: [ isReadOnly := false ]'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeWithDefaultValue [
	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'value' inClass: 'LiteralInteger'.
	generator addAttribute: attribute to: class.
	self assertMethod: (class methodNamed: #value) source equals: 'value
	"The specified Integer value."
	^ value ifNil: [ value := 0 ]'
]

{ #category : 'tests - generating - attributes' }
OPUMLMetamodelGeneratorTest >> testAddAttributeWithEnumDefaultValue [
	| class attribute |
	class := CBClass new.
	attribute := self attribute: 'direction' inClass: 'Parameter'.
	generator addAttribute: attribute to: class.
	self assertMethod: (class methodNamed: #direction) source equals: 'direction
	"Indicates whether a parameter is being sent into or out of a behavioral element."

	^ direction ifNil: [ direction := MBUTParameterDirectionKind new in ]'
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testAddComment [

	| class |
	class := CBClass new.
	self assert: class comment identicalTo: nil.
	generator addCommentFrom: (self findClass: 'Element') to: class.
	self
		assert: class comment
		equals: 'An Element is a constituent of a model. As such, it has the capability of owning other Elements.'
]

{ #category : 'tests' }
OPUMLMetamodelGeneratorTest >> testAddEnumLiteral [

	| class enumModel literal |
	class := CBClass new.
	class name: 'AggregationKind'.
	enumModel := self findElement: 'AggregationKind'.
	literal := enumModel ownedLiteral detect: [ :each | each name = 'composite' ].
	generator addEnumLiteral: literal to: class.
	self assert: class selectors equals: #( composite ).
	self assert: class methods first protocolName equals: 'accessing'.
	self assertMethod: class methods first source equals: 'composite
		"Indicates that the Property is aggregated compositely, i.e., the composite object has responsibility for the existence and storage of the composed objects (parts)."
		^ #composite'.
	self denyEmpty: class metaMethods.
	self assert: class metaMethods first protocolName equals: 'accessing - enum'.
	self assertMethod: class metaMethods first source equals: 'composite
		"Indicates that the Property is aggregated compositely, i.e., the composite object has responsibility for the existence and storage of the composed objects (parts)."
		^ #composite'
]

{ #category : 'tests - generating - literals' }
OPUMLMetamodelGeneratorTest >> testAddEnumLiteralNotPackage [

	| class enumModel literal |
	class := CBClass new.
	class name: 'VisibilityKind'.
	enumModel := self findElement: 'VisibilityKind'.
	literal := enumModel ownedLiteral detect: [ :each | each name = 'package' ].
	generator addEnumLiteral: literal to: class.
	self assert: class selectors equals: #( package ).
	self assertEmpty: class metaMethods
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testAddGeneralizations [
	| class classModel |
	class := CBClass new.
	classModel := self findClass: 'RedefinableElement'.
	generator addGeneralizationsFrom: classModel to: class.
	self
		assert: class selectors
		equals: #(initializeSharedGeneralizations initializeDirectGeneralizations).
	self
		assertMethod: (class methodNamed: #initializeSharedGeneralizations) source
		equals:
			'initializeSharedGeneralizations
	sharedGeneralizations at: #NamedElement put: (MBUTNamedElement newOnShared: sharedGeneralizations).
	sharedGeneralizations at: #RedefinableElement put: self'.
	self
		assertMethod: (class methodNamed: #initializeDirectGeneralizations) source
		equals:
			'initializeDirectGeneralizations
	directGeneralizations := {
		sharedGeneralizations at: #NamedElement.
	}'
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testAddNoDirectGeneralizations [
	| class classModel |
	class := CBClass new.
	classModel := self findClass: 'NamedElement'.
	generator addGeneralizationsFrom: classModel to: class.
	self
		assert: class selectors
		equals: #(initializeSharedGeneralizations initializeDirectGeneralizations).
	self
		assertMethod: (class methodNamed: #initializeSharedGeneralizations) source
		equals:
			'initializeSharedGeneralizations
	sharedGeneralizations at: #NamedElement put: self
'.
	self
		assertMethod: (class methodNamed: #initializeDirectGeneralizations) source
		equals:
			'initializeDirectGeneralizations
	directGeneralizations := {
	}'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testAddOperationWithMethod [

	| class operation realMethod stubMethod |
	class := CBClass new.
	operation := self operation: 'isNull' inClass: 'ValueSpecification'.
	operation method: (OPUMLMetamodelGeneratorValuesTemplates new
			 methodsFor: operation
			 inClassNamed: 'ValueSpecification').
	generator addOperation: operation to: class.
	realMethod := class methodNamed: 'isNull'.
	stubMethod := class methodNamed: 'isNullStub'.
	self assert: realMethod protocolName equals: 'operations'.
	self assertMethod: realMethod source equals: 'isNull
	"The query isNull() returns true when it can be computed that the value is null."
	
	"{OCL} result = (false)"
	
	^ false'.
	self assert: stubMethod protocolName equals: 'operations - stubs'.
	self assertMethod: stubMethod source equals: 'isNullStub
	"The query isNull() returns true when it can be computed that the value is null."
	
	"{OCL} result = (false)"
	
	self notYetImplemented
'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testAddOperationWithOCL [

	| class operation |
	class := CBClass new.
	operation := self
		             operation: 'lowerBound'
		             inClass: 'MultiplicityElement'.
	generator addOperation: operation to: class.
	self
		assert: (class methodNamed: 'lowerBoundStub') protocolName
		equals: 'operations - stubs'.
	self
		assertMethod: (class methodNamed: 'lowerBoundStub') source
		equals: 'lowerBoundStub
	"The query lowerBound() returns the lower bound of the multiplicity as an integer, which is the integerValue of lowerValue, if this is given, and 1 otherwise."
	
	"{OCL} result = (if (lowerValue=null or lowerValue.integerValue()=null) then 1 else lowerValue.integerValue() endif)"
	
	self notYetImplemented'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testAddOperationWithPreConditions [
	| class operation |
	class := CBClass new.
	operation := self operation: 'isMultivalued' inClass: 'MultiplicityElement'.
	generator addOperation: operation to: class.
	self assertMethod: (class methodNamed: 'isMultivaluedStub') source equals: 'isMultivaluedStub
	"The query isMultivalued() checks whether this multiplicity has an upper bound greater than one."
	
	"pre: {OCL} upperBound()->notEmpty()"
	
	"{OCL} result = (upperBound() > 1)"
	
	self notYetImplemented'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testAddOperationWithoutBody [
	| class operation |
	class := CBClass new.
	operation := self operation: 'behavioredClassifier' inClass: 'Behavior'.
	generator addOperation: operation to: class.
	self
		assertMethod: (class methodNamed: 'behavioredClassifierStub') source
		equals:
			'behavioredClassifierStub
	"The first BehavioredClassifier reached by following the chain of owner relationships from the Behavior, if any."
	
	"spec: {OCL} if from.oclIsKindOf(BehavioredClassifier) then
    from.oclAsType(BehavioredClassifier)
else if from.owner = null then
    null
else
    self.behavioredClassifier(from.owner)
endif
endif
    "
	
	self notYetImplemented'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testAddOperationWithoutMethod [

	| class operation |
	class := CBClass new.
	operation := self operation: 'isNull' inClass: 'ValueSpecification'.
	generator addOperation: operation to: class.
	self
		assert: (class methodNamed: 'isNullStub') protocolName
		equals: 'operations - stubs'.
	self
		assertMethod: (class methodNamed: 'isNullStub') source
		equals: 'isNullStub
	"The query isNull() returns true when it can be computed that the value is null."
	
	"{OCL} result = (false)"

	self notYetImplemented'
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testAddOperationsDelegationMethods [

	| class classModel methods |
	class := CBClass new.
	classModel := self findClass: 'LiteralSpecification'.
	generator loadTemplateMethods.
	generator createClassFrom: (self findClass: 'NamedElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'ParameterableElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'TypedElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'PackageableElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'ValueSpecification') in: 'Anywhere'.
	generator addDelegationMethodsFrom: classModel to: class.
	methods := class methods collect: [ :each | each selector -> each protocolName ].
	self assertCollection: methods includesAll: { ('stringValue' -> 'operations - ValueSpecification') }.
	self assertMethod: (class methodNamed: #stringValue) source equals: 'stringValue
	^ (sharedGeneralizations at: #ValueSpecification) stringValue'
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testAddTemplateCustomMethods [

	| associationClass generalizationClass propertyClass |
	associationClass := generator ensureCreateClass: 'Association' in: 'StructuredClassifiers'.
	generalizationClass := generator ensureCreateClass: 'Generalization' in: 'Classification'.
	propertyClass := generator ensureCreateClass: 'Property' in: 'Classification'.
	generator addTemplateCustomMethods.
	self assert: (associationClass methodNamed: #printOn:) protocolName equals: 'printing'.
	self assert: (generalizationClass methodNamed: #printOn:) protocolName equals: 'printing'.
	self assert: (propertyClass methodNamed: #printOn:) protocolName equals: 'printing'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testAllSuperclasses [
	| class |
	class := self findClass: 'StructuralFeature'.
	self
		assert: ((generator allSuperclassesOf: class) collect: #name)
		equals: #(NamedElement RedefinableElement MultiplicityElement TypedElement Feature)
]

{ #category : 'testing - test meta' }
OPUMLMetamodelGeneratorTest >> testAttributeInClass [

	| attribute |
	attribute := self attribute: 'ownedComment' inClass: 'Element'.
	self assert: attribute class identicalTo: BootUMLProperty.
	self assert: attribute name equals: 'ownedComment'
]

{ #category : 'tests - testing' }
OPUMLMetamodelGeneratorTest >> testAttributeName [
	self
		assert: (generator attributeNameFor: (self attribute: 'owner' inClass: 'Element'))
		equals: 'owner'.
	self
		assert: (generator attributeNameFor: (self attribute: 'class' inClass: 'Property'))
		equals: 'owningClass'.
	self
		assert: (generator attributeNameFor: (self attribute: 'ownedComment' inClass: 'Element'))
		equals: 'ownedComments'
]

{ #category : 'tests - generating' }
OPUMLMetamodelGeneratorTest >> testBuildClassesDelegationPrecedenceAndSubsetTargets [

	| built activityClass actionInputPinClass byClassName selectorsOf |
	built := generator buildClasses.
	activityClass := built at: 'Activity'.
	actionInputPinClass := built at: 'ActionInputPin'.

	self assert: (activityClass methodNamed: #ownedAttributes) protocolName equals: 'accessing - Class'.
	self assert: (activityClass methodNamed: #visibility) protocolName equals: 'accessing - PackageableElement'.
	self assert: (activityClass methodNamed: #isAbstract) protocolName equals: 'accessing - Class'.
	self assert: (activityClass methodNamed: #templateParameter) protocolName equals: 'accessing - Classifier'.
	self assert: (actionInputPinClass methodNamed: #upperBound) protocolName equals: 'operations - MultiplicityElement'.

	byClassName := Dictionary new.
	built valuesDo: [ :each | byClassName at: each name asSymbol put: each ].
	selectorsOf := [ :cbClass |
		               | set current |
		               set := IdentitySet new.
		               current := cbClass.
		               [ current isNotNil ] whileTrue: [
				               set addAll: current selectors.
				               current := byClassName at: current parent asSymbol ifAbsent: [ nil ] ].
		               set ].
	built valuesDo: [ :cbClass |
			| allSelectors |
			allSelectors := selectorsOf value: cbClass.
			cbClass methods do: [ :method |
					| ast |
					ast := OCParser parseMethod: method source.
					method protocolName = 'subsetting' ifTrue: [
							ast allChildren select: #isLiteralArray thenDo: [ :literalArray |
									literalArray value do: [ :symbol |
											self assert: (allSelectors includes: symbol) description: (String streamContents: [ :stream |
														 stream << cbClass name.
														 stream << ' subsetSelectorsFor: missing #'.
														 stream << symbol ]).
											symbol numArgs = 1 ifTrue: [
													self assert: (allSelectors includes: symbol allButLast asSymbol) description: (String streamContents: [ :stream |
																 stream << cbClass name.
																 stream << ' subsetSelectorsFor: missing getter for #'.
																 stream << symbol ]) ] ] ] ].
					ast allChildren do: [ :node |
							(node isMessage and: [ node selector = #supersetSelectors: ]) ifTrue: [
									node arguments first value do: [ :symbol |
											self assert: (allSelectors includes: symbol) description: (String streamContents: [ :stream |
														 stream << cbClass name.
														 stream << ' supersetSelectors: missing #'.
														 stream << symbol ]) ] ] ] ] ]
]

{ #category : 'tests - generating' }
OPUMLMetamodelGeneratorTest >> testBuildClassesDerivedUnionsSubsetSelectorsAndFullParse [

	| built elementClass commentClass classClass associationClass associationClassClass extensionClass propertyClass operationClass profileClass stateClass packageClass stereotypeClass extensionEndClass |
	built := generator buildClasses.
	elementClass := built at: 'Element'.
	commentClass := built at: 'Comment'.
	classClass := built at: 'Class'.
	associationClass := built at: 'Association'.
	associationClassClass := built at: 'AssociationClass'.
	extensionClass := built at: 'Extension'.
	propertyClass := built at: 'Property'.
	operationClass := built at: 'Operation'.
	profileClass := built at: 'Profile'.
	stateClass := built at: 'State'.
	packageClass := built at: 'Package'.
	stereotypeClass := built at: 'Stereotype'.
	extensionEndClass := built at: 'ExtensionEnd'.

	self assert: (elementClass selectors includes: #allOwnedElements) description: 'Element must define allOwnedElements'.
	self deny: (elementClass selectors includes: #owner:) description: 'Element must not define owner: setter'.
	self deny: (elementClass selectors includes: #ownedElements:) description: 'Element must not define ownedElements: setter'.
	self
		deny: (commentClass selectors includes: #ownedElements)
		description: 'Comment must inherit Element>>#ownedElements without a redundant override'.
	self assertMethod: (classClass methodNamed: #attributes) source equals: 'attributes
	"All of the Properties that are direct (i.e., not inherited or imported) attributes of the Classifier."
	self == self identity ifFalse: [ ^ self identity attributes ].
	^ self ownedAttributes asArray'.
	self assertMethod: (associationClass methodNamed: #relatedElements) source equals: 'relatedElements
	"Specifies the elements related by the Relationship."
	self == self identity ifFalse: [ ^ self identity relatedElements ].
	^ self endTypes asArray'.
	self assertMethod: (propertyClass methodNamed: #featuringClassifier) source equals: 'featuringClassifier
	"The Classifiers that have this Feature as a feature."
	self == self identity ifFalse: [ ^ self identity featuringClassifier ].
	self datatype ifNotNil: [ :eachElement | ^ eachElement ].
	self interface ifNotNil: [ :eachElement | ^ eachElement ].
	self owningAssociation ifNotNil: [ :eachElement | ^ eachElement ].
	^ self owningClass'.
	self assert: (extensionClass selectors includes: #ownedEnd) description: 'Extension must define ownedEnd'.
	self assert: (extensionClass selectors includes: #ownedEnds) description: 'Extension must keep delegated ownedEnds'.
	self assert: (extensionClass selectors includes: #features) description: 'Extension must define derived union features'.
	self assertMethod: (extensionClass methodNamed: #features) source equals: 'features
	"Specifies each Feature directly defined in the classifier. Note that there may be members of the Classifier that are of the type Feature but are not included, e.g., inherited features."
	self == self identity ifFalse: [ ^ self identity features ].
	^ self ownedEnd ifNil: [ #(  ) ] ifNotNil: [ :eachElement | { eachElement } ]'.

	self assertMethod: (operationClass methodNamed: #subsetSelectorsFor:) source equals: 'subsetSelectorsFor: aSlotSelector
	aSlotSelector == #ownedRules ifTrue: [ ^ #( #bodyCondition: #postconditions #preconditions ) ].
	aSlotSelector == #templateParameter: ifTrue: [ ^ #( #owningTemplateParameter: ) ].
	^ #(  )'.
	self assert: (operationClass methodNamed: #subsetSelectorsFor:) protocolName equals: 'subsetting'.
	self
		assert: (associationClassClass selectors includes: #subsetSelectorsFor:)
		description: 'AssociationClass must define subsetSelectorsFor:'.
	self assert: (profileClass selectors includes: #subsetSelectorsFor:) description: 'Profile must define subsetSelectorsFor:'.
	self deny: (commentClass selectors includes: #subsetSelectorsFor:) description: 'Comment has no concrete subsets'.

	self
		assert: (stateClass selectors includes: #basicIncomings)
		description: 'State must delegate private inverse-index helper basicIncomings'.
	self assert: (stateClass methodNamed: #basicIncomings) protocolName equals: 'private - Vertex'.
	self deny: (stateClass selectors includes: #incomings:) description: 'State must not define read-only incomings: setter'.

	self assert: (packageClass selectors includes: #ownedTypes) description: 'Package must define derived ownedTypes'.
	self deny: (packageClass selectors includes: #ownedTypes:) description: 'Package must not define ownedTypes: setter'.
	self assert: (packageClass selectors includes: #nestingPackage:) description: 'Package must define nestingPackage:'.
	self
		deny: (packageClass instanceVariables includes: #nestingPackage)
		description: 'Package must not store a separate nestingPackage ivar'.
	self assert: (stereotypeClass selectors includes: #profile) description: 'Stereotype must define derived profile'.
	self deny: (stereotypeClass selectors includes: #profile:) description: 'Stereotype must not define profile: setter'.
	self assertMethod: (extensionEndClass methodNamed: #lower) source equals: 'lower
	"This redefinition changes the default multiplicity of association ends, since model elements are usually extended by 0 or 1 instance of the extension stereotype."
	^ self lowerBound'.

	built valuesDo: [ :eachClass |
			eachClass methods do: [ :eachMethod |
				self
					assert: (OCParser parseMethod: eachMethod source) isMethod
					description: 'Every generated instance method must parse cleanly' ].
			eachClass metaMethods do: [ :eachMethod |
				self assert: (OCParser parseMethod: eachMethod source) isMethod description: 'Every generated class method must parse cleanly' ] ]
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testClassNameFor [
	self assert: (generator classNameFor: 'Hello') equals: 'MBUTHello'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testClassesAccessors [

	| customClasses |
	customClasses := Dictionary with: 'Example' -> (CBClass new
			                  name: 'MBUTExample';
			                  yourself).
	generator classes: customClasses.
	self assert: generator classes identicalTo: customClasses
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testCommentIn [
	self
		assert: (generator commentIn: (self operation: 'lowerBound' inClass: 'MultiplicityElement'))
		equals:
			'The query lowerBound() returns the lower bound of the multiplicity as an integer, which is the integerValue of lowerValue, if this is given, and 1 otherwise.'
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testCreateClass [
	| classModel class |
	classModel := BootUMLClass new name: 'Simple'.
	class := generator createClassFrom: classModel in: 'Tag'.
	self assert: class name equals: 'MBUTSimple'
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testCreateDeprecatedModelAlias [

	| classModel cls isDeprecatedMethod newMethod |
	classModel := self findClass: 'Model'.
	cls := generator createClassFrom: classModel in: 'Packages'.
	self assert: cls name equals: 'MBUTModel'.
	self assert: cls parent equals: 'MBUTPackage'.
	self assert: cls packageName equals: 'Generated-UMLMetamodelTest'.
	self assert: cls tag equals: 'Packages'.
	self assertEmpty: cls instanceVariables.
	self assertEmpty: cls methods.
	self denyEmpty: cls comment.
	self assertCollection: (cls metaMethods collect: #selector) hasSameElements: #( #isDeprecated #new ).
	isDeprecatedMethod := cls metaMethods detect: [ :each | each selector = #isDeprecated ].
	self assert: isDeprecatedMethod protocolName equals: 'testing'.
	self assertMethod: isDeprecatedMethod source equals: 'isDeprecated
	^ true'.
	newMethod := cls metaMethods detect: [ :each | each selector = #new ].
	self assert: newMethod protocolName equals: 'instance creation'.
	self assertMethod: newMethod source equals: 'new
	^ MBUTPackage new'
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMeta [
	| cls elCls |
	cls := generator createElementMeta.
	elCls := generator createClassFrom: (self findClass: 'Element') in: 'CommonStructure'.
	self assert: cls name equals: 'MBUTMetaElement'.
	self assert: cls parent equals: 'Object'.
	self assert: elCls name equals: 'MBUTElement'.
	self assert: elCls parent equals: 'MBUTMetaElement'
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaAttributes [

	| cls |
	cls := generator createElementMeta.
	self
		assert: cls instanceVariables sorted
		equals:
			#( #compositeOwner #compositeOwnerIsNamespaceMember #compositeOwnerProperty #directGeneralizations #sharedGeneralizations
			   #tags #uuid )
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaClassMethods [
	| cls method |
	cls := generator createElementMeta.
	self
		assert: (cls metaMethods collect: #selector) sorted
		equals: #(newOnShared:) sorted.
	method := cls metaMethods detect: [ :each | each selector = #newOnShared: ].
	self assert: method protocolName equals: 'instance creation'.
	self
		assertMethod: method source
		equals:
			'newOnShared: aDictionary
	^ self basicNew
		initializeWithShared: aDictionary;
		yourself'
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaComment [

	| cls |
	cls := generator createElementMeta.
	self
		assert: cls comment
		equals:
		'I am a metaclass for UML classes implementing some behavior for managing the classes and other stuff (like an announcer).'
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaInitialize [
	| cls |
	cls := generator createElementMeta.
	self
		assertMethod: (cls methodNamed: #initialize) source
		equals:
			'initialize
	super initialize.
	sharedGeneralizations := OrderedDictionary new.
	tags := OrderedDictionary new.
	self initializeSharedGeneralizations.
	self initializeDirectGeneralizations'
]

{ #category : 'tests' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaInstanceMethods [

	| cls |
	cls := generator createElementMeta.
	self
		assertCollection: (cls methods collect: #selector)
		hasSameElements: #( #appliedStereotypes #applyStereotype: #basicSetCompositeOwner:property:isNamespaceMember:
			   #compositeOwner #compositeOwnerIsNamespaceMember #compositeOwnerProperty #hasTagAt: #identity #initialize #initializeDirectGeneralizations
			   #initializeSharedGeneralizations #initializeWithShared: #inspectionAllProperties: #inspectionGeneralizations:
			   #inspectionProperties: #inspectionStereotypeProperties: #inspectionStereotypes: #inspectionTags: #inspectorProperties
			   #inspectorPropertiesSelectors #isBidirectionalToOneSlotNamed: #metaElementClass #nonEmptyinspectorProperties
			   #oclAsType: #oclClassifierNameFrom: #oclIsKindOf: #oclIsTypeOf: #postCopy #postCopyResetSliceSlots #postCopySliceWithShared:
			   #postCopySlotValue:forSlotNamed: #printAsClassifierNameOn: #printOn: #removeTagAt: #setExtensionFor:to: #stereotypeProperties
			   #subsetSelectorsFor: #tagAt: #tagAt:ifAbsent: #tagAt:put: #tags #umlClassName #umlClassPrefix #umlMetaClass #unapplyStereotype:
			   #uuid #uuid: ).
	self assert: (cls methodNamed: #initialize) protocolName equals: 'initialization'
]

{ #category : 'tests - meta' }
OPUMLMetamodelGeneratorTest >> testCreateElementMetaUsesConfiguredClassPrefix [

	| cls metaClassMethod prefixMethod oclMethod postCopySlotMethod toOneMethod |
	cls := generator createElementMeta.
	metaClassMethod := cls methodNamed: #metaElementClass.
	prefixMethod := cls methodNamed: #umlClassPrefix.
	oclMethod := cls methodNamed: #oclClassifierNameFrom:.
	postCopySlotMethod := cls methodNamed: #postCopySlotValue:forSlotNamed:.
	toOneMethod := cls methodNamed: #isBidirectionalToOneSlotNamed:.
	self assertMethod: metaClassMethod source equals: 'metaElementClass
	^ MBUTMetaElement'.
	self assertMethod: prefixMethod source equals: 'umlClassPrefix
	^ ''MBUT'''.
	self
		deny: (oclMethod source includesSubstring: 'Smalltalk globals')
		description: 'Generated oclClassifierNameFrom: must not use Smalltalk globals dynamic lookup'.
	self
		deny: (oclMethod source includesSubstring: '''OPUML''')
		description: 'Generated oclClassifierNameFrom: must not hardcode OPUML prefix'.
	self
		assert: (postCopySlotMethod source includesSubstring: 'OPUMLToManyLinks')
		description: 'Generated postCopySlotValue:forSlotNamed: must detach OPUMLToManyLinks slots'.
	self
		assert: (toOneMethod source includesSubstring: 'OPUMLToOneLink')
		description: 'Generated isBidirectionalToOneSlotNamed: must detect OPUMLToOneLink setters'
]

{ #category : 'tests - generating - enums' }
OPUMLMetamodelGeneratorTest >> testCreateEnum [
	| enumModel class |
	enumModel := BootUMLEnumeration new name: 'SimpleEnum'.
	class := generator createEnumFrom: enumModel in: 'Tag'.
	self assert: class name equals: 'MBUTSimpleEnum'.
	self assert: class parent equals: 'MBUTEnumeration'
]

{ #category : 'tests - generating - enums' }
OPUMLMetamodelGeneratorTest >> testCreateEnumWithLiterals [
	| enumModel class |
	enumModel := self findElement: 'AggregationKind'.
	class := generator createEnumFrom: enumModel in: 'Tag'.
	self assert: class selectors sorted equals: #(composite none shared)
]

{ #category : 'tests - generating - packages' }
OPUMLMetamodelGeneratorTest >> testCreateTargetPackage [

	generator packageName: 'TestGenerated123'.
	generator createTargetPackage.
	self
		assert: (self packageOrganizer hasPackage: 'TestGenerated123')
		description: 'createTargetPackage must register target package in PackageOrganizer'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testDefaultDefaultValue [

	| attribute |
	attribute := self attribute: 'isReadOnly' inClass: 'Activity'.
	self
		deny: (generator defaultValueFrom: attribute defaultValue)
		description: 'Default value of Activity>>isReadOnly must evaluate to false'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testDefaultValue [
	| attribute |
	attribute := self attribute: 'value' inClass: 'LiteralInteger'.
	self assert: (generator defaultValueFrom: attribute defaultValue) equals: 0
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testDefaultValueFromUnknownLiteral [

	self assert: (generator defaultValueFrom: Association new) equals: nil
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testDefaultValues [

	| result |
	result := generator defaultValues.
	self assertCollection: result includesAll: { ('LiteralBoolean' -> false) }.
	self assertCollection: result includesAll: { ('LiteralNull' -> nil) }
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testDontAddDelegationMethodsForRedefined [

	| class classModel methods |
	class := CBClass new.
	classModel := self findClass: 'IntervalConstraint'.
	generator createClassFrom: (self findClass: 'Constraint') in: 'Somewhere'.
	generator createClassFrom: (self findClass: 'NamedElement') in: 'Somewhere'.
	generator createClassFrom: (self findClass: 'ParameterableElement') in: 'Somewhere'.
	generator createClassFrom: (self findClass: 'PackageableElement') in: 'Somewhere'.
	generator addDelegationMethodsFrom: classModel to: class.
	methods := class methods collect: [ :each | each selector -> each protocolName ].
	self denyCollection: methods includesAny: { ('specification' -> 'accessing - Constraint') }.
	self denyCollection: methods includesAny: { ('specification:' -> 'accessing - Constraint') }
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testDontAddOperationsDelegationMethods [

	| class classModel methods |
	class := CBClass new.
	classModel := self findClass: 'LiteralString'.
	generator createClassFrom: (self findClass: 'NamedElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'ParameterableElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'TypedElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'PackageableElement') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'ValueSpecification') in: 'Anywhere'.
	generator createClassFrom: (self findClass: 'LiteralSpecification') in: 'Anywhere'.
	generator addDelegationMethodsFrom: classModel to: class.
	methods := class methods collect: [ :each | each selector -> each protocolName ].
	methods := class methods collect: [ :each | each selector -> each protocolName ].
	self denyCollection: methods includesAny: { ('stringValue' -> 'operations - ValueSpecification') }
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testEnsureCreateClass [

	| result1 result2 |
	result1 := generator ensureCreateClass: 'GeneratedClassXXX' in: 'Generated-Package'.
	self assert: result1 name equals: 'MBUTGeneratedClassXXX'.
	self assert: result1 packageName equals: 'Generated-UMLMetamodelTest'.
	self assert: result1 tag equals: 'Generated-Package'.
	self assert: result1 categoryName equals: 'Generated-UMLMetamodelTest-Generated-Package'.
	self assert: result1 parent equals: 'MBUTElement'.
	result2 := generator ensureCreateClass: 'GeneratedClassXXX' in: 'Generated-Package'.
	self assert: result1 identicalTo: result2
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testEnumDefaultValue [
	| attribute |
	attribute := self attribute: 'direction' inClass: 'Parameter'.
	self
		assert: (generator defaultValueFrom: attribute defaultValue)
		equals: (generator classNameFor: 'ParameterDirectionKind') , ' new in'
]

{ #category : 'testing - test meta' }
OPUMLMetamodelGeneratorTest >> testFindClass [

	| aClass |
	aClass := self findClass: 'Comment'.
	self assert: aClass class identicalTo: BootUMLClass.
	self assert: aClass name equals: 'Comment'
]

{ #category : 'testing - test meta' }
OPUMLMetamodelGeneratorTest >> testFindElement [

	| anElement |
	anElement := self findElement: 'AggregationKind'.
	self assert: anElement class identicalTo: BootUMLEnumeration.
	self assert: anElement name equals: 'AggregationKind'
]

{ #category : 'tests - generating' }
OPUMLMetamodelGeneratorTest >> testGenerateAll [

	| result |
	result := generator generateAll.
	self denyEmpty: result
]

{ #category : 'tests - testing' }
OPUMLMetamodelGeneratorTest >> testIsEnumValue [

	self
		assert: (generator isEnumValue: (self attribute: 'direction' inClass: 'Parameter') defaultValue)
		description: 'Parameter direction default value must be recognized as an enum value'
]

{ #category : 'tests - testing' }
OPUMLMetamodelGeneratorTest >> testIsMultivalued [
	self
		deny: (self attribute: 'owner' inClass: 'Element') isMultivalued
		description: '0..1'.
	self
		deny: (self attribute: 'template' inClass: 'TemplateSignature') isMultivalued
		description: '1'.
	self
		assert: (self attribute: 'ownedComment' inClass: 'Element') isMultivalued
		description: '*'.
	self
		assert: (self attribute: 'relatedElement' inClass: 'Relationship') isMultivalued
		description: '1..*'.
	self
		assert: (self attribute: 'event' inClass: 'DurationObservation') isMultivalued
		description: '1..2'
]

{ #category : 'tests - generating - generalizations' }
OPUMLMetamodelGeneratorTest >> testKeepDelegationMethodsForDifferentSelectorRedefined [

	| extensionClass extensionModel methods |
	extensionClass := CBClass new.
	extensionModel := self findClass: 'Extension'.
	(generator allSuperclassesOf: extensionModel) do: [ :each | generator createClassFrom: each in: 'Somewhere' ].
	generator addDelegationMethodsFrom: extensionModel to: extensionClass.
	methods := extensionClass methods collect: [ :each | each selector -> each protocolName ].
	self assertCollection: methods includesAll: {
			('ownedEnds' -> 'accessing - Association').
			('ownedEnds:' -> 'accessing - Association') }
]

{ #category : 'tests - testing' }
OPUMLMetamodelGeneratorTest >> testLiteralSpecification [

	self
		assert: (generator isLiteralSpecification: (self attribute: 'value' inClass: 'LiteralInteger') defaultValue)
		description: 'LiteralInteger value defaultValue must be recognized as a LiteralSpecification'.
	self
		deny: (generator isLiteralSpecification: (self attribute: 'direction' inClass: 'Parameter') defaultValue)
		description: 'Parameter direction defaultValue must not be recognized as a LiteralSpecification'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testLoadTemplateMethods [

	| operation |
	operation := self operation: 'isNull' inClass: 'ValueSpecification'.
	operation method: nil.
	generator loadTemplateMethods.
	self assert: operation method class identicalTo: Array.
	self denyEmpty: operation method.
	self denyEmpty: operation method first body first.
	self assert: operation method first language first equals: 'Pharo'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testLoadTemplateMethodsVarious [

	| isNullMethod lowerMethod |
	generator loadTemplateMethods.
	isNullMethod := (self operation: 'isNull' inClass: 'ValueSpecification') method.
	lowerMethod := (self operation: 'lower' inClass: 'MultiplicityElement') method.
	self assert: isNullMethod class identicalTo: Array.
	self denyEmpty: isNullMethod.
	self assert: isNullMethod first language equals: #( #Pharo ).
	self assert: isNullMethod first body equals: #( '^ false' ).
	self assert: lowerMethod class identicalTo: Array.
	self denyEmpty: lowerMethod.
	self assert: lowerMethod first language equals: #( #Pharo ).
	self assert: lowerMethod first body equals: #( '^ self lowerBound' )
]

{ #category : 'tests' }
OPUMLMetamodelGeneratorTest >> testNewDefault [

	| defaultGenerator |
	defaultGenerator := OPUMLMetamodelGenerator newDefault.
	self assert: defaultGenerator classPrefix equals: 'OPUML'.
	self assert: defaultGenerator packageName equals: 'OpenPonk-UML-Metamodel'.
	self assert: defaultGenerator sourceModel identicalTo: OPUMLMetamodelGenerator umlBootstrapModel
]

{ #category : 'testing - test meta' }
OPUMLMetamodelGeneratorTest >> testOperationInClass [

	| operation |
	operation := self operation: 'lowerBound' inClass: 'MultiplicityElement'.
	self assert: operation class identicalTo: BootUMLOperation.
	self assert: operation name equals: 'lowerBound'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testOperationName [

	| classOperation |
	self assert: (generator operationNameFor: (self operation: 'lower' inClass: 'MultiplicityElement')) equals: 'lower'.
	self assert: (generator operationNameFor: (self operation: 'context' inClass: 'Behavior')) equals: 'context'.
	classOperation := BootUMLOperation new
		                  name: 'class';
		                  yourself.
	self assert: (generator operationNameFor: classOperation) equals: 'owningClass'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testParent [

	self assert: (generator parentFor: 'MetaElement') equals: 'Object'.
	self assert: (generator parentFor: 'Element') equals: 'MBUTMetaElement'.
	self assert: (generator parentFor: 'Model') equals: 'MBUTPackage'.
	self assert: (generator parentFor: 'Port') equals: 'MBUTElement'
]

{ #category : 'tests - utility' }
OPUMLMetamodelGeneratorTest >> testPlural [
	self assert: (generator asPlural: 'owner') equals: 'owners'.
	self assert: (generator asPlural: 'superClass') equals: 'superClasses'.
	self assert: (generator asPlural: 'subsettedProperty') equals: 'subsettedProperties'
]

{ #category : 'tests - generating - operations' }
OPUMLMetamodelGeneratorTest >> testPrefixClassNames [
	self
		assert: (generator prefixClassNamesInText: '^ self aggregation = ''%AggregationKind%'' composite')
		equals: '^ self aggregation = MBUTAggregationKind composite'
]

{ #category : 'tests - generating - classes' }
OPUMLMetamodelGeneratorTest >> testReconcileSuperclassProtocols [

	| unknownClass |
	generator buildClasses.
	self assert: ((generator classes at: 'LiteralInteger') methodNamed: #value) protocolName equals: 'evaluating'.
	self assert: ((generator classes at: 'Port') methodNamed: #isBehavior) protocolName equals: 'testing'.
	self assert: ((generator classes at: 'Parameter') methodNamed: #isStream) protocolName equals: 'testing'.
	self assert: ((generator classes at: 'VisibilityKind') methodNamed: #package) protocolName equals: 'accessing - Type'.
	self assert: ((generator classes at: 'Class') methodNamed: #isActive) protocolName equals: 'accessing'.
	unknownClass := CBClass
		                name: 'MBUTUnknownParentSample'
		                parent: 'NonExistentExternalSuperclass'
		                package: generator packageName
		                tag: 'Tests'.
	unknownClass addMethod: (CBMethod new getter: 'value').
	generator classes at: 'UnknownParentSample' put: unknownClass.
	generator reconcileSuperclassProtocols.
	self assert: (unknownClass methodNamed: #value) protocolName equals: 'accessing'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testStubOperationName [
	self
		assert: (generator stubOperationNameFor: (self operation: 'lower' inClass: 'MultiplicityElement'))
		equals: 'lowerStub'.
	self
		assert: (generator stubOperationNameFor: (self operation: 'context' inClass: 'Behavior'))
		equals: 'contextStub'
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testSuperclassLayers [
	| class |
	class := self findClass: 'StructuralFeature'.
	self
		assert: ((generator superclassLayersOf: class) collect: [ :each | each collect: #name ])
		equals:
			#(#() #(Element) #(Element NamedElement) #(Element NamedElement RedefinableElement) #(MultiplicityElement TypedElement Feature))
]

{ #category : 'tests - retrieving' }
OPUMLMetamodelGeneratorTest >> testUmlBootstrapModelCachingAndReset [

	| cachedModel reloadedModel |
	[
		OPUMLMetamodelGenerator resetUmlBootstrapModel.
		reloadedModel := OPUMLMetamodelGenerator umlBootstrapModel.
		cachedModel := OPUMLMetamodelGenerator umlBootstrapModel.
		self assert: reloadedModel className equals: #BootUMLPackage.
		self assert: reloadedModel name equals: 'UML'.
		self assert: cachedModel identicalTo: reloadedModel ] ensure: [ OPUMLMetamodelGenerator umlBootstrapModel ]
]
