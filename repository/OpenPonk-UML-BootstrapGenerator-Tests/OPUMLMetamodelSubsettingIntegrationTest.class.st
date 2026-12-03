"
Integration tests exercising concrete subsetting, derived unions, composite auto-detachment, and derived non-union properties on the live regenerated UML 2.5 metamodel.
"
Class {
	#name : 'OPUMLMetamodelSubsettingIntegrationTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Metamodel-Generator'
}

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testAssociationMultiLevelSubsettingAndOrderPreservation [

	| association sourceClass targetClass sourceEnd targetEnd |
	association := OPUMLAssociation new name: 'Orders'.
	sourceClass := OPUMLClass new name: 'Customer'.
	targetClass := OPUMLClass new name: 'Order'.
	sourceEnd := OPUMLProperty new
		             name: 'customer';
		             type: sourceClass;
		             yourself.
	targetEnd := OPUMLProperty new
		             name: 'orders';
		             type: targetClass;
		             yourself.

	association memberEnds add: sourceEnd.
	association memberEnds add: targetEnd.
	sourceEnd owningAssociation: association.
	self assert: association memberEnds asArray equals: {
			sourceEnd.
			targetEnd }.
	self assert: association ownedEnds asArray equals: { sourceEnd }.

	association navigableOwnedEnds add: sourceEnd.
	self assert: association navigableOwnedEnds asArray equals: { sourceEnd }.

	"Reordering memberEnds via replaceAllWith: preserves ownedEnds and navigableOwnedEnds"
	association memberEnds: {
			targetEnd.
			sourceEnd }.
	self assert: association memberEnds asArray equals: {
			targetEnd.
			sourceEnd }.
	self assert: association ownedEnds asArray equals: { sourceEnd }.
	self assert: association navigableOwnedEnds asArray equals: { sourceEnd }.
	self assert: sourceEnd owningAssociation identicalTo: association.

	"Removing from ownedEnds clears navigableOwnedEnds but keeps memberEnds"
	association ownedEnds remove: sourceEnd.
	self assertEmpty: association ownedEnds.
	self assertEmpty: association navigableOwnedEnds.
	self assert: sourceEnd owningAssociation identicalTo: nil.
	self assert: sourceEnd association identicalTo: association.
	self assert: association memberEnds asArray equals: {
			targetEnd.
			sourceEnd }.

	"Removing from memberEnds clears association"
	association memberEnds remove: sourceEnd.
	self assert: sourceEnd association identicalTo: nil.
	self assert: association memberEnds asArray equals: { targetEnd }
]

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testCompositeAutoDetachmentAndOwnerVsNamespace [

	| packageOne packageTwo classElement assocClass property constraint spec |
	packageOne := OPUMLPackage new name: 'One'.
	packageTwo := OPUMLPackage new name: 'Two'.
	classElement := OPUMLClass new name: 'Person'.

	packageOne packagedElements add: classElement.
	self assert: classElement owner identicalTo: packageOne.
	self assert: classElement namespace identicalTo: packageOne.

	packageTwo packagedElements add: classElement.
	self assertEmpty: packageOne packagedElements.
	self assert: packageTwo packagedElements asArray equals: { classElement }.
	self assert: classElement owner identicalTo: packageTwo.
	self assert: classElement namespace identicalTo: packageTwo.

	"Disjoint same-owner composite slots on AssociationClass auto-detach while keeping memberEnds"
	assocClass := OPUMLAssociationClass new name: 'Enrollment'.
	property := OPUMLProperty new name: 'student'.
	assocClass ownedAttributes add: property.
	assocClass memberEnds add: property.
	assocClass ownedEnds add: property.
	self assertEmpty: assocClass ownedAttributes.
	self assert: assocClass ownedEnds asArray equals: { property }.
	self assert: assocClass memberEnds asArray equals: { property }.
	self assert: property owningClass identicalTo: nil.
	self assert: property owningAssociation identicalTo: assocClass.

	"Non-ownedMember composite slot sets owner but leaves namespace nil"
	constraint := OPUMLConstraint new name: 'positive'.
	spec := OPUMLLiteralBoolean new value: true.
	constraint specification: spec.
	classElement ownedRules add: constraint.
	self assert: spec owner identicalTo: constraint.
	self assert: spec namespace identicalTo: nil.
	self assert: constraint owner identicalTo: classElement.
	self assert: constraint namespace identicalTo: classElement.
	self assertCollection: packageTwo allOwnedElements hasSameElements: {
			classElement.
			constraint.
			spec }
]

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testDerivedNonUnionGettersPackageOppositesAndInverseIndex [

	| profile subPackage parentClass childClass stereotype association endOne endTwo stateA stateB transition connectorEnd part |
	profile := OPUMLProfile new name: 'DemoProfile'.
	subPackage := OPUMLPackage new name: 'Sub'.
	parentClass := OPUMLClass new name: 'Base'.
	childClass := OPUMLClass new name: 'Derived'.
	stereotype := OPUMLStereotype new name: 'Tag'.
	subPackage nestingPackage: profile.
	parentClass package: profile.
	childClass package: profile.
	stereotype package: subPackage.

	self assert: profile nestedPackages equals: { subPackage }.
	self assert: profile ownedTypes equals: {
			parentClass.
			childClass }.
	self assert: subPackage ownedStereotypes equals: { stereotype }.
	self assert: stereotype profile identicalTo: profile.
	self assert: subPackage nestingPackage identicalTo: profile.
	self assert: parentClass package identicalTo: profile.

	OPUMLGeneralization new
		specific: childClass;
		general: parentClass.
	self assert: childClass generals equals: { parentClass }.
	self assert: childClass superClasses equals: { parentClass }.
	self should: [ childClass superClasses add: parentClass ] raise: ShouldNotImplement.

	"Association endTypes supports another Association as end type"
	association := OPUMLAssociation new name: 'Derivation'.
	endOne := OPUMLProperty new
		          owningAssociation: association;
		          type: parentClass;
		          yourself.
	endTwo := OPUMLProperty new
		          owningAssociation: association;
		          type: association;
		          yourself.
	self assert: association endTypes equals: {
			parentClass.
			association }.
	self assertCollection: association relatedElements hasSameElements: {
			parentClass.
			association }.

	"Inverse-index read-only Arrays"
	stateA := OPUMLState new name: 'A'.
	stateB := OPUMLState new name: 'B'.
	transition := OPUMLTransition new
		              source: stateA;
		              target: stateB;
		              yourself.
	self assert: stateA outgoings equals: { transition }.
	self assert: stateB incomings equals: { transition }.
	self should: [ stateA outgoings add: transition ] raise: ShouldNotImplement.

	part := OPUMLProperty new name: 'portPart'.
	connectorEnd := OPUMLConnectorEnd new
		                role: part;
		                yourself.
	self assert: part ends equals: { connectorEnd }.
	self should: [ part ends add: connectorEnd ] raise: ShouldNotImplement
]

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testExtensionMemberEndsRemovalClearsOwnedEndWithoutMNU [

	| stereotype baseClass extension baseProperty extensionEnd |
	stereotype := OPUMLStereotype new name: 'Tagged'.
	baseClass := OPUMLClass new name: 'Class'.
	extension := OPUMLExtension new name: 'Class_Tagged'.
	baseProperty := OPUMLProperty new
		                name: 'base_Class';
		                owningClass: stereotype;
		                type: baseClass;
		                yourself.
	extensionEnd := OPUMLExtensionEnd new
		                name: 'extension_Tagged';
		                type: stereotype;
		                yourself.

	extension ownedEnd: extensionEnd.
	extension memberEnds: {
			baseProperty.
			extensionEnd }.
	self assert: extension ownedEnd identicalTo: extensionEnd.
	self assert: extension ownedEnds asArray equals: { extensionEnd }.
	self assert: extension memberEnds asArray equals: {
			baseProperty.
			extensionEnd }.
	self assert: extensionEnd owningAssociation identicalTo: extension.
	self assert: extensionEnd association identicalTo: extension.
	self assert: extensionEnd owner identicalTo: extension.

	extension memberEnds remove: extensionEnd.
	self assert: extension ownedEnd identicalTo: nil.
	self assertEmpty: extension ownedEnds.
	self assert: extension memberEnds asArray equals: { baseProperty }.
	self assert: extensionEnd owningAssociation identicalTo: nil.
	self assert: extensionEnd association identicalTo: nil.
	self assert: extensionEnd owner identicalTo: nil
]

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testOperationOwnedRulesRemovalCascadesToPrePostAndBodyCondition [

	| operation preConstraint postConstraint bodyConstraint |
	operation := OPUMLOperation new name: 'compute'.
	preConstraint := OPUMLConstraint new name: 'pre'.
	postConstraint := OPUMLConstraint new name: 'post'.
	bodyConstraint := OPUMLConstraint new name: 'body'.

	operation preconditions add: preConstraint.
	operation postconditions add: postConstraint.
	operation bodyCondition: bodyConstraint.

	self assertCollection: operation ownedRules hasSameElements: {
			preConstraint.
			postConstraint.
			bodyConstraint }.
	self assert: preConstraint owner identicalTo: operation.
	self assert: preConstraint namespace identicalTo: operation.
	self assert: bodyConstraint owner identicalTo: operation.
	self assert: bodyConstraint namespace identicalTo: operation.
	self assertCollection: operation ownedElements includesAll: {
			preConstraint.
			postConstraint.
			bodyConstraint }.

	"Asymmetric removal: removing from subset keeps superset intact"
	operation preconditions remove: preConstraint.
	self assertEmpty: operation preconditions.
	self assertCollection: operation ownedRules includesAll: { preConstraint }.

	"Superset removal cascades to all subsets"
	operation ownedRules remove: preConstraint.
	operation ownedRules remove: postConstraint.
	operation ownedRules remove: bodyConstraint.
	self assertEmpty: operation ownedRules.
	self assertEmpty: operation postconditions.
	self assert: operation bodyCondition identicalTo: nil.
	self assert: bodyConstraint owner identicalTo: nil.
	self assert: bodyConstraint namespace identicalTo: nil
]

{ #category : 'tests' }
OPUMLMetamodelSubsettingIntegrationTest >> testProfileAndInterfaceRealizationCrossClassSubsets [

	| profile importedPackage metaclass packageImport elementImport realization interface |
	profile := OPUMLProfile new name: 'CustomProfile'.
	importedPackage := OPUMLPackage new name: 'UML'.
	metaclass := OPUMLClass new name: 'Class'.
	packageImport := OPUMLPackageImport new
		                 importedPackage: importedPackage;
		                 yourself.
	elementImport := OPUMLElementImport new
		                 importedElement: metaclass;
		                 yourself.

	profile metamodelReferences add: packageImport.
	profile metaclassReferences add: elementImport.
	self assert: profile packageImports asArray equals: { packageImport }.
	self assert: profile elementImports asArray equals: { elementImport }.
	self assert: packageImport owner identicalTo: profile.
	self assert: elementImport owner identicalTo: profile.

	profile packageImports remove: packageImport.
	profile elementImports remove: elementImport.
	self assertEmpty: profile metamodelReferences.
	self assertEmpty: profile metaclassReferences.

	realization := OPUMLInterfaceRealization new.
	interface := OPUMLInterface new name: 'Serializable'.
	realization contract: interface.
	self assert: realization suppliers asArray equals: { interface }.
	realization suppliers remove: interface.
	self assert: realization contract identicalTo: nil
]
