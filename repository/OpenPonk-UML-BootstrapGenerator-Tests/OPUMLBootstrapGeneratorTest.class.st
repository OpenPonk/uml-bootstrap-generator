"
I am a unit test class verifying the foundational generation of classes, accessors, delegations, and associations from the raw UML XMI by OPUMLBootstrapGenerator.
"
Class {
	#name : 'OPUMLBootstrapGeneratorTest',
	#superclass : 'TestCase',
	#instVars : [
		'generator',
		'preexistingPackages'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Bootstrap-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Bootstrap-Generator'
}

{ #category : 'running' }
OPUMLBootstrapGeneratorTest >> setUp [

	super setUp.
	preexistingPackages := #( 'Generated-UMLBootstrapTest' ) select: [ :each | self packageOrganizer hasPackage: each ].
	generator := OPUMLBootstrapGenerator new.
	generator sourceXmi: OPUMLBootstrapGenerator umlSpecs.
	generator classPrefix: 'BUT'.
	generator packageName: 'Generated-UMLBootstrapTest'
]

{ #category : 'running' }
OPUMLBootstrapGeneratorTest >> tearDown [

	| existing |
	existing := preexistingPackages ifNil: [ #(  ) ].
	#( 'Generated-UMLBootstrapTest' ) do: [ :each |
			(existing includes: each) ifFalse: [
					self packageOrganizer
						packageNamed: each
						ifPresent: [ :package | package isEmpty ifTrue: [ self packageOrganizer removePackage: package ] ] ] ].
	super tearDown
]

{ #category : 'tests - selecting' }
OPUMLBootstrapGeneratorTest >> testClassNameFor [
	self assert: (generator classNameFor: 'Hello') equals: 'BUTHello'
]

{ #category : 'tests' }
OPUMLBootstrapGeneratorTest >> testCreateAccessors [
	| class |
	class := CBClass new.
	generator createAccessorsFrom: self xmiClassAttribute in: class.
	self assert: class instanceVariables equals: #(body).
	self assert: class selectors equals: #(body body:)
]

{ #category : 'tests' }
OPUMLBootstrapGeneratorTest >> testCreateAccessorsForClassAttribute [
	| class attribute |
	"'class' is a prohibited attribute/method name, make sure we don't generate it"
	attribute := OPXMIObjectElement new
		xmiName: 'ownedAttribute';
		containedItems:
			{OPXMIValueElement xmiName: 'name' value: 'class'.
			OPXMIObjectElement new
				xmiName: 'type';
				containedItems:
					{OPXMIValueElement xmiName: 'xmi:type' value: 'uml:PrimitiveType'.
					OPXMIValueElement
						xmiName: 'href'
						value: 'http://www.omg.org/spec/UML/20131001/PrimitiveTypes.xmi#String'}}.
	class := CBClass new.
	generator createAccessorsFrom: attribute in: class.
	self assert: class instanceVariables equals: #(owningClass).
	self assert: class selectors equals: #(owningClass owningClass:)
]

{ #category : 'tests' }
OPUMLBootstrapGeneratorTest >> testCreateAssociation [
	| association element comment |
	association := self xmiAssociation containedItems
		detect: [ :each | each xmiType = 'uml:Association' ].
	element := generator ensureCreateClass: 'Element' in: 'Wherever'.
	comment := generator ensureCreateClass: 'Comment' in: 'Wherever'.
	generator createAssociationFrom: association.
	self assert: element instanceVariables equals: #(comment).
	self assert: element selectors equals: #(comment comment:).
	self assert: comment instanceVariables equals: #(annotatedElement).
	self assert: comment selectors equals: #(annotatedElement annotatedElement:)
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testCreateClass [
	| result |
	result := generator createClassFrom: self xmiComplexElement in: 'CommonStructure'.
	self assert: result name equals: 'BUTComment'.
	self assert: result categoryName equals: 'Generated-UMLBootstrapTest-CommonStructure'
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testCreateDelegationMethods [

	| parent child |
	parent := generator ensureCreateClass: 'GeneratedParentClass' in: 'Package'.
	child := generator ensureCreateClass: 'GeneratedChildClass' in: 'Package'.
	parent addMethod: (CBMethod new getter: 'property').
	parent addMethod: (CBMethod new setter: 'property' argument: 'Property').
	generator createDelegationMethods: #( #( #GeneratedParentClass #MissingSuperClass ) ) for: #GeneratedChildClass.
	self assert: (child methods collect: #selector as: Array) sorted equals: #( #property #property: ).
	self
		assert: (child methods collect: #protocolName as: Array)
		equals: #( 'accessing - GeneratedParentClass' 'accessing - GeneratedParentClass' )
]

{ #category : 'tests - initialization' }
OPUMLBootstrapGeneratorTest >> testDefaultConfiguration [

	| defaultGenerator |
	defaultGenerator := OPUMLBootstrapGenerator new.
	self assert: defaultGenerator classPrefix equals: 'BootUML'.
	self assert: defaultGenerator packageName equals: 'OpenPonk-UML-Bootstrap'.
	self assert: defaultGenerator rootClassName equals: 'OPUMLBootstrapObject'.
	self assert: generator classPrefix equals: 'BUT'.
	self assert: generator packageName equals: 'Generated-UMLBootstrapTest'.
	self assert: generator rootClassName equals: 'OPUMLBootstrapObject'.
	self assert: generator sourceXmi identicalTo: OPUMLBootstrapGenerator umlSpecs.
	self assert: generator sourceXmi class identicalTo: OPXMIObjectElement
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testEnsureCreateClass [

	| result1 result2 |
	result1 := generator ensureCreateClass: 'GeneratedClassXXX' in: 'Package'.
	self assert: result1 name equals: 'BUTGeneratedClassXXX'.
	self assert: result1 categoryName equals: 'Generated-UMLBootstrapTest-Package'.
	self assert: result1 parent equals: generator rootClassName.
	result2 := generator ensureCreateClass: 'GeneratedClassXXX' in: 'Package'.
	self assert: result1 identicalTo: result2
]

{ #category : 'tests - selecting' }
OPUMLBootstrapGeneratorTest >> testGeneralizationsInClass [

	| parent child |
	parent := OPXMIObjectElement new containedItems: { (OPXMIValueElement xmiName: 'name' value: 'Parent') }.
	child := OPXMIObjectElement new containedItems: {
			         (OPXMIValueElement xmiName: 'name' value: 'Child').
			         (OPXMIObjectElement new
				          xmiName: 'generalization';
				          containedItems: { (OPXMIReferenceAttribute new
						           xmiName: 'general';
						           referencedElements: { parent }) }) }.
	self assertEmpty: (generator collectGeneralizationsInClass: parent).
	self assert: (generator collectGeneralizationsInClass: child) equals: { ('Child' -> 'Parent') }
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testGenerateAll [

	| result |
	result := generator generateAll.
	self denyEmpty: result
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testNewDefaultAndBuildClasses [

	| defaultGenerator |
	defaultGenerator := OPUMLBootstrapGenerator newDefault.
	self assert: defaultGenerator classPrefix equals: 'BootUML'.
	self assert: defaultGenerator packageName equals: 'OpenPonk-UML-Bootstrap'.
	self assert: defaultGenerator sourceXmi identicalTo: OPUMLBootstrapGenerator umlSpecs.
	defaultGenerator buildClasses.
	self assert: defaultGenerator classes size equals: 44.
	self assert: ((defaultGenerator classes at: 'LiteralInteger') methodNamed: #value) protocolName equals: 'evaluating'.
	self assert: ((defaultGenerator classes at: 'Parameter') methodNamed: #isStream) protocolName equals: 'testing'
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testReconcileSuperclassProtocolsIgnoresUnknownParent [

	| cls |
	generator rootClassName: 'UnknownBootstrapSuperclass'.
	cls := generator ensureCreateClass: 'Sample' in: 'Values'.
	cls addMethod: (CBMethod new getter: 'value').
	generator reconcileSuperclassProtocols.
	self assert: (cls methodNamed: #value) protocolName equals: 'accessing'
]

{ #category : 'tests - generating' }
OPUMLBootstrapGeneratorTest >> testRootClassNameAccessor [

	| generatedClass |
	generator rootClassName: 'CustomBootstrapRoot'.
	self assert: generator rootClassName equals: 'CustomBootstrapRoot'.
	generatedClass := generator ensureCreateClass: 'CustomRootedClass' in: 'Package'.
	self assert: generatedClass parent equals: 'CustomBootstrapRoot'
]

{ #category : 'tests - retrieving' }
OPUMLBootstrapGeneratorTest >> testTypeOfPrimitive [
	self
		assert:
			(generator
				typeOf:
					(OPXMIObjectElement new
						containedItems:
							{OPXMIValueElement xmiName: 'xmi:type' value: 'uml:PrimitiveType'.
							OPXMIValueElement xmiName: 'href' value: 'uri#String'}))
		equals: 'String'
]

{ #category : 'tests - retrieving' }
OPUMLBootstrapGeneratorTest >> testTypeOfReference [
	self
		assert:
			(generator
				typeOf:
					(OPXMIReferenceAttribute new
						referencedElements:
							{OPXMIObjectElement new
								containedItems: {OPXMIValueElement xmiName: 'name' value: 'Element'}}))
		equals: 'Element'
]

{ #category : 'instance creation' }
OPUMLBootstrapGeneratorTest >> xmiAssociation [
	| s |
	s := '<xmi>
	<packagedElement xmi:type="uml:Class" xmi:id="Comment">
		<name>Comment</name>
	</packagedElement>
	<packagedElement xmi:type="uml:Class" xmi:id="Element">
		<name>Element</name>
	</packagedElement>
	<packagedElement xmi:type="uml:Association" xmi:id="Assoc" name="Assoc" memberEnd="Assoc_attrib Assoc_end">
		<ownedEnd xmi:type="uml:Property" xmi:id="Assoc_end" name="comment" type="Comment" association="Assoc">
		</ownedEnd>
	</packagedElement>
	<ownedAttribute xmi:type="uml:Property" xmi:id="Assoc_attrib" name="annotatedElement" type="Element" association="Assoc">
	</ownedAttribute>
</xmi>'.
	^ OPXMIReader readFrom: s readStream
]

{ #category : 'instance creation' }
OPUMLBootstrapGeneratorTest >> xmiClassAttribute [
	^ OPXMIObjectElement new
		xmiName: 'ownedAttribute';
		containedItems:
			{OPXMIValueElement xmiName: 'name' value: 'body'.
			OPXMIObjectElement new
				xmiName: 'ownedComment';
				containedItems: {OPXMIValueElement xmiName: 'body' value: 'Comment of a Comment body.'}.
			OPXMIObjectElement new
				xmiName: 'type';
				containedItems:
					{OPXMIValueElement xmiName: 'xmi:type' value: 'uml:PrimitiveType'.
					OPXMIValueElement
						xmiName: 'href'
						value: 'http://www.omg.org/spec/UML/20131001/PrimitiveTypes.xmi#String'}}
]

{ #category : 'instance creation' }
OPUMLBootstrapGeneratorTest >> xmiComplexElement [
	^ OPXMIObjectElement new
		xmiName: 'packagedElement';
		containedItems:
			{OPXMIValueElement xmiName: 'xmi:type' value: 'uml:Class'.
			OPXMIValueElement xmiName: 'name' value: 'Comment'.
			OPXMIObjectElement new
				xmiName: 'ownedComment';
				containedItems: {OPXMIValueElement xmiName: 'body' value: 'Comment of a Comment.'}.
			OPXMIObjectElement new
				xmiName: 'ownedAttribute';
				containedItems:
					{OPXMIValueElement xmiName: 'name' value: 'body'.
					OPXMIObjectElement new
						xmiName: 'ownedComment';
						containedItems: {OPXMIValueElement xmiName: 'body' value: 'Comment of a Comment body.'}.
					OPXMIObjectElement new
						xmiName: 'type';
						containedItems:
							{OPXMIValueElement xmiName: 'xmi:type' value: 'uml:PrimitiveType'.
							OPXMIValueElement
								xmiName: 'href'
								value: 'http://www.omg.org/spec/UML/20131001/PrimitiveTypes.xmi#String'}}}
]
