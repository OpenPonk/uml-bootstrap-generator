"
Unit tests verifying pure metamodel property classification, concrete subsetting, redefinition aliasing, and derived-union contributor resolution across the UML 2.5 bootstrap graph.
"
Class {
	#name : 'OPUMLMetamodelPropertyResolverTest',
	#superclass : 'TestCase',
	#instVars : [
		'resolver'
	],
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Metamodel-Generator'
}

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolverTest >> attribute: anAttributeName inClass: aClassName [

	^ (self classNamed: aClassName) ownedAttribute detect: [ :each | each name = anAttributeName ]
]

{ #category : 'accessing' }
OPUMLMetamodelPropertyResolverTest >> classNamed: aClassName [

	^ (OPUMLMetamodelGeneratorTest umlBootstrapModel packagedElement flatCollect: #packagedElement) detect: [ :each |
		  (each isKindOf: BootUMLClass) and: [ each name = aClassName ] ]
]

{ #category : 'running' }
OPUMLMetamodelPropertyResolverTest >> setUp [

	super setUp.
	resolver := OPUMLMetamodelPropertyResolver on: OPUMLMetamodelGeneratorTest umlBootstrapModel
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testConcreteSupersetAndSubsetResolution [

	| associationMap associationClassMap operationMap profileMap protocolTransitionMap activityMap extensionMap |
	self assert: (resolver concreteSupersetSelectorsOf: (self attribute: 'ownedEnd' inClass: 'Association')) equals: #( #memberEnds ).
	self
		assert: (resolver concreteSupersetSelectorsOf: (self attribute: 'navigableOwnedEnd' inClass: 'Association'))
		equals: #( #ownedEnds ).
	self
		assert: (resolver concreteSupersetSelectorsOf: (self attribute: 'owningAssociation' inClass: 'Property'))
		equals: #( #association: ).
	self
		assert: (resolver concreteSupersetSelectorsOf: (self attribute: 'structuredNode' inClass: 'Activity'))
		equals: #( #groups #nodes ).
	self
		assert: (resolver concreteSupersetSelectorsOf: (self attribute: 'preCondition' inClass: 'ProtocolTransition'))
		equals: #( #guard: ).
	self
		assert: (resolver hasAnyConcreteSubsets: (self attribute: 'supplier' inClass: 'Dependency'))
		description: 'Dependency::supplier has concrete subsets on subclasses'.
	self
		assert: (resolver hasAnyConcreteSubsets: (self attribute: 'redefinedProperty' inClass: 'Property'))
		description: 'Property::redefinedProperty has concrete subset Port::redefinedPort'.
	self
		deny: (resolver hasAnyConcreteSubsets: (self attribute: 'ownedComment' inClass: 'Element'))
		description: 'Element::ownedComment has no concrete subsets'.

	associationMap := resolver subsetSelectorsMapFor: (self classNamed: 'Association').
	self assert: (associationMap at: #memberEnds) equals: #( #ownedEnds ).
	self assert: (associationMap at: #ownedEnds) equals: #( #navigableOwnedEnds ).

	associationClassMap := resolver subsetSelectorsMapFor: (self classNamed: 'AssociationClass').
	self assert: (associationClassMap at: #memberEnds) equals: #( #ownedEnds ).
	self assert: (associationClassMap at: #ownedBehaviors) equals: #( #classifierBehavior: ).

	operationMap := resolver subsetSelectorsMapFor: (self classNamed: 'Operation').
	self assert: (operationMap at: #ownedRules) equals: #( #bodyCondition: #postconditions #preconditions ).

	profileMap := resolver subsetSelectorsMapFor: (self classNamed: 'Profile').
	self assert: (profileMap at: #elementImports) equals: #( #metaclassReferences ).
	self assert: (profileMap at: #packageImports) equals: #( #metamodelReferences ).

	protocolTransitionMap := resolver subsetSelectorsMapFor: (self classNamed: 'ProtocolTransition').
	self assert: (protocolTransitionMap at: #guard:) equals: #( #preCondition: ).
	self assert: (protocolTransitionMap at: #ownedRules) equals: #( #guard: #postCondition: ).

	activityMap := resolver subsetSelectorsMapFor: (self classNamed: 'Activity').
	self assert: (activityMap at: #groups) equals: #( #partitions #structuredNodes ).
	self assert: (activityMap at: #nodes) equals: #( #structuredNodes ).

	extensionMap := resolver subsetSelectorsMapFor: (self classNamed: 'Extension').
	self assert: (extensionMap at: #memberEnds) equals: #( #ownedEnds )
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testDerivedUnionContributorsAndRedefinitionPruning [

	| attributesDU featuresDU relatedElementsDU featuringClassifierDU redefinitionContextDU ownedMembersDU classAttributes extensionFeatures propertyFeaturing propertyRedefContext regionRedefContext associationRelated associationClassFeatures |
	attributesDU := self attribute: 'attribute' inClass: 'Classifier'.
	featuresDU := self attribute: 'feature' inClass: 'Classifier'.
	relatedElementsDU := self attribute: 'relatedElement' inClass: 'Relationship'.
	featuringClassifierDU := self attribute: 'featuringClassifier' inClass: 'Feature'.
	redefinitionContextDU := self attribute: 'redefinitionContext' inClass: 'RedefinableElement'.
	ownedMembersDU := self attribute: 'ownedMember' inClass: 'Namespace'.

	classAttributes := (resolver derivedUnionContributorsOf: attributesDU inClass: (self classNamed: 'Class')) collect: [ :each |
		                   resolver selectorFor: each ].
	self assert: classAttributes equals: #( #ownedAttributes ).

	extensionFeatures := (resolver derivedUnionContributorsOf: featuresDU inClass: (self classNamed: 'Extension')) collect: [ :each |
		                     resolver selectorFor: each ].
	self assert: extensionFeatures equals: #( #ownedEnd ).

	propertyFeaturing := (resolver derivedUnionContributorsOf: featuringClassifierDU inClass: (self classNamed: 'Property'))
		                     collect: [ :each | resolver selectorFor: each ].
	self assert: propertyFeaturing equals: #( #datatype #interface #owningAssociation #owningClass ).

	propertyRedefContext := (resolver derivedUnionContributorsOf: redefinitionContextDU inClass: (self classNamed: 'Property'))
		                        collect: [ :each | resolver selectorFor: each ].
	self assert: propertyRedefContext equals: #( #datatype #interface #owningAssociation #owningClass ).

	regionRedefContext := (resolver derivedUnionContributorsOf: redefinitionContextDU inClass: (self classNamed: 'Region')) collect: [
		                      :each | resolver selectorFor: each ].
	self assert: regionRedefContext equals: #( #redefinitionContext ).

	associationRelated := (resolver derivedUnionContributorsOf: relatedElementsDU inClass: (self classNamed: 'Association'))
		                      collect: [ :each | resolver selectorFor: each ].
	self assert: associationRelated equals: #( #endTypes ).

	associationClassFeatures := (resolver derivedUnionContributorsOf: featuresDU inClass: (self classNamed: 'AssociationClass'))
		                            collect: [ :each | resolver selectorFor: each ].
	self assert: associationClassFeatures equals: #( #ownedAttributes #ownedConnectors #ownedEnds #ownedOperations #ownedReceptions ).

	self
		assert: ((resolver derivedUnionContributorsOf: ownedMembersDU inClass: (self classNamed: 'Extension')) collect: [ :each |
				 resolver selectorFor: each ])
		equals: #( #ownedEnd #ownedRules #ownedUseCases )
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testDerivedUnionsForClassExcludesOwnerAndNamespace [

	| classUnionSelectors |
	classUnionSelectors := (resolver derivedUnionsFor: (self classNamed: 'Class')) collect: [ :each | resolver selectorFor: each ].
	self
		assert: classUnionSelectors
		equals: #( #attributes #features #members #ownedElements #ownedMembers #redefinedElements #redefinitionContexts
		   #roles )
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testLinkUsagePredicates [

	self
		assert: (resolver usesToManyLinks: (self attribute: 'ownedComment' inClass: 'Element'))
		description: 'Composite non-navigable Element::ownedComment must use OPUMLToManyLinks'.
	self
		assert: (resolver usesToManyLinks: (self attribute: 'supplier' inClass: 'Dependency'))
		description: 'Concrete superset Dependency::supplier must use OPUMLToManyLinks'.
	self
		assert: (resolver usesToManyLinks: (self attribute: 'navigableOwnedEnd' inClass: 'Association'))
		description: 'Concrete subset Association::navigableOwnedEnd must use OPUMLToManyLinks'.
	self
		deny: (resolver usesToManyLinks: (self attribute: 'annotatedElement' inClass: 'Comment'))
		description: 'Plain non-composite non-subset Comment::annotatedElement must stay OrderedCollection'.
	self
		deny: (resolver usesToManyLinks: (self attribute: 'name' inClass: 'NamedElement'))
		description: 'Single-valued property must not use OPUMLToManyLinks'.
	self
		assert: (resolver usesToOneLink: (self attribute: 'specification' inClass: 'Constraint'))
		description: 'Single-valued composite Constraint::specification must use OPUMLToOneLink'.
	self
		assert: (resolver usesToOneLink: (self attribute: 'contract' inClass: 'InterfaceRealization'))
		description: 'Single-valued subset InterfaceRealization::contract must use OPUMLToOneLink'.
	self
		assert: (resolver usesToOneLink: (self attribute: 'default' inClass: 'TemplateParameter'))
		description: 'Single-valued superset TemplateParameter::default must use OPUMLToOneLink'.
	self
		deny: (resolver usesToOneLink: (self attribute: 'instance' inClass: 'InstanceValue'))
		description: 'Plain unidirectional InstanceValue::instance must not use OPUMLToOneLink'.
	self
		deny: (resolver usesToOneLink: (self attribute: 'type' inClass: 'TypedElement'))
		description: 'Plain unidirectional TypedElement::type must not use OPUMLToOneLink'.
	self
		deny: (resolver usesToOneLink: (self attribute: 'ownedComment' inClass: 'Element'))
		description: 'Multivalued property must not use OPUMLToOneLink'
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testPropertyMetadataAndNamespaceMembership [

	| ownedEnd memberEnd ownedComments ownedParameters specification bodyCondition |
	ownedEnd := self attribute: 'ownedEnd' inClass: 'Association'.
	memberEnd := self attribute: 'memberEnd' inClass: 'Association'.
	ownedComments := self attribute: 'ownedComment' inClass: 'Element'.
	ownedParameters := self attribute: 'ownedParameter' inClass: 'Operation'.
	specification := self attribute: 'specification' inClass: 'IntervalConstraint'.
	bodyCondition := self attribute: 'bodyCondition' inClass: 'Operation'.

	self assert: (resolver isComposite: ownedEnd) description: 'Association::ownedEnd must be composite'.
	self assert: (resolver isNamespaceMember: ownedEnd) description: 'Association::ownedEnd must be a namespace member'.
	self deny: (resolver isComposite: memberEnd) description: 'Association::memberEnd must not be composite'.
	self deny: (resolver isNamespaceMember: memberEnd) description: 'Association::memberEnd must not be a namespace member'.
	self assert: (resolver isComposite: ownedComments) description: 'Element::ownedComment must be composite'.
	self deny: (resolver isNamespaceMember: ownedComments) description: 'Element::ownedComment must not be a namespace member'.
	self
		assert: (resolver isNamespaceMember: ownedParameters)
		description:
		'Operation::ownedParameter must inherit namespace membership through redefinition of BehavioralFeature::ownedParameter'.
	self assert: (resolver isComposite: specification) description: 'IntervalConstraint::specification must be composite'.
	self
		deny: (resolver isNamespaceMember: specification)
		description: 'IntervalConstraint::specification must not be a namespace member'.
	self assert: (resolver isComposite: bodyCondition) description: 'Operation::bodyCondition must be composite'.
	self assert: (resolver isNamespaceMember: bodyCondition) description: 'Operation::bodyCondition must be a namespace member'.
	self assert: (resolver slotSelectorFor: ownedEnd) equals: #ownedEnds.
	self assert: (resolver slotSelectorFor: bodyCondition) equals: #bodyCondition:.
	self assert: (resolver selectorFor: (self attribute: 'class' inClass: 'Property')) equals: #owningClass
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testRedefinedAliasDetectionAndExclusions [

	| extensionOwnedEnd associationOwnedEnd sequenceNodes structuredNodes rtsClassifier templateSignatureTemplate sanActivity classOwnedAttribute |
	extensionOwnedEnd := self attribute: 'ownedEnd' inClass: 'Extension'.
	associationOwnedEnd := self attribute: 'ownedEnd' inClass: 'Association'.
	sequenceNodes := self attribute: 'executableNode' inClass: 'SequenceNode'.
	structuredNodes := self attribute: 'node' inClass: 'StructuredActivityNode'.
	rtsClassifier := self attribute: 'classifier' inClass: 'RedefinableTemplateSignature'.
	templateSignatureTemplate := self attribute: 'template' inClass: 'TemplateSignature'.
	sanActivity := self attribute: 'activity' inClass: 'StructuredActivityNode'.
	classOwnedAttribute := self attribute: 'ownedAttribute' inClass: 'Class'.

	self assert: (resolver redefinedAliasTargetOf: extensionOwnedEnd) identicalTo: associationOwnedEnd.
	self assert: (resolver redefinedAliasTargetOf: sequenceNodes) identicalTo: structuredNodes.
	self assert: (resolver redefinedAliasTargetOf: rtsClassifier) identicalTo: templateSignatureTemplate.
	self assert: (resolver redefinedAliasTargetOf: sanActivity) identicalTo: nil.
	self assert: (resolver redefinedAliasTargetOf: classOwnedAttribute) identicalTo: nil
]

{ #category : 'tests' }
OPUMLMetamodelPropertyResolverTest >> testStructuralSpecialPropertyCategories [

	| ends incomings outgoings clientDependencies typePackage nestingPackage |
	ends := self attribute: 'end' inClass: 'ConnectableElement'.
	incomings := self attribute: 'incoming' inClass: 'Vertex'.
	outgoings := self attribute: 'outgoing' inClass: 'Vertex'.
	clientDependencies := self attribute: 'clientDependency' inClass: 'NamedElement'.
	typePackage := self attribute: 'package' inClass: 'Type'.
	nestingPackage := self attribute: 'nestingPackage' inClass: 'Package'.

	self assert: (resolver isInverseIndexProperty: ends) description: 'ConnectableElement::end must be classified as inverse-index'.
	self assert: (resolver isInverseIndexProperty: incomings) description: 'Vertex::incoming must be classified as inverse-index'.
	self assert: (resolver isInverseIndexProperty: outgoings) description: 'Vertex::outgoing must be classified as inverse-index'.
	self assert: (resolver inverseIndexHelperSelectorFor: ends) equals: #basicEnds.
	self assert: (resolver inverseIndexHelperSelectorFor: incomings) equals: #basicIncomings.
	self assert: (resolver inverseIndexHelperSelectorFor: outgoings) equals: #basicOutgoings.
	self
		assert: (resolver isWritableDerivedManyToMany: clientDependencies)
		description: 'NamedElement::clientDependency must be classified as writable derived many-to-many'.
	self
		deny: (resolver isInverseIndexProperty: clientDependencies)
		description: 'NamedElement::clientDependency must not be classified as inverse-index'.
	self
		assert: (resolver isPackageOppositeProperty: typePackage)
		description: 'Type::package must be classified as package-opposite'.
	self
		assert: (resolver isPackageOppositeProperty: nestingPackage)
		description: 'Package::nestingPackage must be classified as package-opposite'.
	self
		deny: (resolver isPackageOppositeProperty: (self attribute: 'owningAssociation' inClass: 'Property'))
		description: 'Property::owningAssociation must not be classified as package-opposite'
]
