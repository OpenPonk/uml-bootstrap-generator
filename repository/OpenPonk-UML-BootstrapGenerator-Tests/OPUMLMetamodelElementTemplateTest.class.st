"
I am a unit test class verifying the core behaviors (such as tag management, stereotype application, and OCL type checking) defined within OPUMLMetamodelElementTemplate.
"
Class {
	#name : 'OPUMLMetamodelElementTemplateTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Metamodel-Generator',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Metamodel-Generator'
}

{ #category : 'instance creation' }
OPUMLMetamodelElementTemplateTest >> newStereotypeNamed: aStereotypeName extensionEndName: anExtensionEndName baseTypeName: aBaseTypeName extraAttributeNames: aCollectionOfNames [

	| baseAttribute metaClass extraAttributes |
	baseAttribute := OPUMLProfileTestElement new
		                 name: 'base_' , aBaseTypeName;
		                 type: (OPUMLProfileTestElement new
				                  name: aBaseTypeName;
				                  yourself);
		                 opposite: (OPUMLProfileTestElement new
				                  name: anExtensionEndName;
				                  yourself);
		                 yourself.
	extraAttributes := aCollectionOfNames collect: [ :each |
			                   OPUMLProfileTestElement new
				                   name: each;
				                   yourself ].
	metaClass := OPUMLProfileTestElement new
		             name: aStereotypeName;
		             allAttributes: { baseAttribute } , extraAttributes;
		             yourself.
	^ OPUMLMetamodelTestStereotype new
		  umlClassName: aStereotypeName;
		  umlMetaClass: metaClass;
		  yourself
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testAbstractGeneralizationInitializers [

	| element |
	element := OPUMLMetamodelElementTemplate basicNew.
	self should: [ element initializeDirectGeneralizations ] raise: SubclassResponsibility.
	self should: [ element initializeSharedGeneralizations ] raise: SubclassResponsibility
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testAddTag [

	| el |
	el := OPUMLMetamodelTestChildElement new.
	self deny: (el hasTagAt: 'key') description: 'Fresh element must not have tag at #key'.
	el tagAt: 'key' put: 12.
	self assert: (el hasTagAt: 'key') description: 'Element must have tag at #key after tagAt:put:'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testApplyAndUnapplyInheritedStereotype [

	| element inheritedStereotype duplicateStereotype otherStereotype |
	element := OPUMLMetamodelTestStereotypedElement new.
	inheritedStereotype := self
		                       newStereotypeNamed: 'ChildStereo'
		                       extensionEndName: 'extension_BaseStereo'
		                       baseTypeName: 'MetamodelTestParentElement'
		                       extraAttributeNames: #( 'label' ).
	duplicateStereotype := self
		                       newStereotypeNamed: 'ChildStereo'
		                       extensionEndName: 'extension_BaseStereo'
		                       baseTypeName: 'MetamodelTestParentElement'
		                       extraAttributeNames: #( 'label' ).
	otherStereotype := self
		                   newStereotypeNamed: 'OtherStereo'
		                   extensionEndName: 'extension_OtherStereo'
		                   baseTypeName: 'MetamodelTestChildElement'
		                   extraAttributeNames: #(  ).

	element applyStereotype: inheritedStereotype.
	self assertCollection: element appliedStereotypes hasSameElements: { inheritedStereotype }.
	self assert: element extension_BaseStereo identicalTo: inheritedStereotype.

	element applyStereotype: duplicateStereotype.
	self assertCollection: element appliedStereotypes hasSameElements: { inheritedStereotype }.

	element unapplyStereotype: otherStereotype.
	self assertCollection: element appliedStereotypes hasSameElements: { inheritedStereotype }.
	self assert: element extension_OtherStereo identicalTo: nil.

	element unapplyStereotype: inheritedStereotype.
	self assertEmpty: element appliedStereotypes.
	self assert: element extension_BaseStereo identicalTo: nil
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testCompositeOwnershipProtocolAndInspectorExclusion [

	| owner element copied |
	owner := OPUMLMetamodelTestParentElement new.
	element := OPUMLMetamodelTestChildElement new.

	self assert: element compositeOwner identicalTo: nil.
	self assert: element compositeOwnerProperty identicalTo: nil.
	self deny: element compositeOwnerIsNamespaceMember description: 'Fresh element must not report namespace membership'.
	self assert: (element subsetSelectorsFor: #memberEnds) equals: #(  ).

	element basicSetCompositeOwner: owner property: #packagedElements isNamespaceMember: true.
	self assert: element compositeOwner identicalTo: owner.
	self assert: element compositeOwnerProperty equals: #packagedElements.
	self assert: element compositeOwnerIsNamespaceMember description: 'Element must report true after basicSetCompositeOwner:'.
	self
		denyCollection: element inspectorPropertiesSelectors
		includesAny: #( #compositeOwner #compositeOwnerProperty #compositeOwnerIsNamespaceMember ).

	copied := element copy.
	self assert: copied compositeOwner identicalTo: nil.
	self assert: copied compositeOwnerProperty identicalTo: nil.
	self deny: copied compositeOwnerIsNamespaceMember description: 'Copied element must clear compositeOwnerIsNamespaceMember'.
	self assert: element compositeOwner identicalTo: owner.
	self assert: element compositeOwnerProperty equals: #packagedElements.
	self assert: element compositeOwnerIsNamespaceMember description: 'Copying must not detach original composite owner'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testGeneratePrintAsClassifierNameOn [

	| unnamedElement namedElement unnamedOutput namedOutput |
	unnamedElement := OPUMLMetamodelTestParentElement new.
	namedElement := OPUMLMetamodelTestStereotypedElement new
		                name: 'Customer';
		                yourself.
	unnamedOutput := String streamContents: [ :stream | unnamedElement generateprintAsClassifierNameOn: stream ].
	namedOutput := String streamContents: [ :stream | namedElement generateprintAsClassifierNameOn: stream ].
	self assert: unnamedOutput equals: 'MetamodelTestParentElement'.
	self assert: namedOutput equals: 'MetamodelTestStereotypedElement(''Customer'')'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testGeneratePrintOn [

	| unnamedElement namedElement unnamedOutput namedOutput |
	unnamedElement := OPUMLMetamodelTestParentElement new.
	namedElement := OPUMLMetamodelTestStereotypedElement new
		                name: 'Customer';
		                yourself.
	unnamedOutput := String streamContents: [ :stream | unnamedElement generateprintOn: stream ].
	namedOutput := String streamContents: [ :stream | namedElement generateprintOn: stream ].
	self assert: unnamedOutput equals: 'an OPUMLMetamodelTestParentElement'.
	self assert: namedOutput equals: 'an OPUMLMetamodelTestStereotypedElement(''Customer'')'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testIdentity [

	| childElement parentSlice |
	childElement := OPUMLMetamodelTestChildElement new.
	parentSlice := childElement oclAsType: 'MetamodelTestParentElement'.
	self assert: childElement identity identicalTo: childElement.
	self assert: parentSlice identity identicalTo: childElement
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testInspectionPropertyAndGeneralizationPresentations [

	| builder childElement allPropsTable propsTable generalizationsTable |
	builder := SpPresenter new
		           application: SpApplication defaultApplication;
		           yourself.
	childElement := OPUMLMetamodelTestChildElement new.
	allPropsTable := childElement inspectionAllProperties: builder.
	propsTable := childElement inspectionProperties: builder.
	generalizationsTable := childElement inspectionGeneralizations: builder.
	self assert: allPropsTable class identicalTo: SpTablePresenter.
	self assert: (allPropsTable items collect: [ :each | each key -> each value ] as: Array) equals: {
			(#emptyValue -> #(  )).
			(#fromParent -> 12).
			(#nilValue -> nil).
			(#operation -> #operation) }.
	self assert: propsTable class identicalTo: SpTablePresenter.
	self assert: (propsTable items collect: [ :each | each key -> each value ] as: Array) equals: {
			(#fromParent -> 12).
			(#operation -> #operation) }.
	self assert: generalizationsTable class identicalTo: SpTablePresenter.
	self
		assert: (generalizationsTable items collect: #key as: Array)
		equals: #( #MetamodelTestChildElement #MetamodelTestParentElement )
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testInspectionTagAndStereotypePresentations [

	| builder element firstStereotype secondStereotype tagsTable stereotypesList stereotypePropsTable |
	builder := SpPresenter new
		           application: SpApplication defaultApplication;
		           yourself.
	element := OPUMLMetamodelTestStereotypedElement new.
	element tagAt: 'zeta' put: 2.
	element tagAt: 'alpha' put: 1.
	firstStereotype := (self
		                    newStereotypeNamed: 'BetaStereo'
		                    extensionEndName: 'extension_BaseStereo'
		                    baseTypeName: 'MetamodelTestParentElement'
		                    extraAttributeNames: #( 'priority' ))
		                   priority: 9;
		                   yourself.
	secondStereotype := (self
		                     newStereotypeNamed: 'AlphaStereo'
		                     extensionEndName: 'extension_OtherStereo'
		                     baseTypeName: 'MetamodelTestChildElement'
		                     extraAttributeNames: #( 'label' ))
		                    label: 'Second';
		                    yourself.
	element applyStereotype: firstStereotype.
	element applyStereotype: secondStereotype.

	tagsTable := element inspectionTags: builder.
	stereotypesList := element inspectionStereotypes: builder.
	stereotypePropsTable := element inspectionStereotypeProperties: builder.

	self assert: tagsTable class identicalTo: SpTablePresenter.
	self assert: (tagsTable items collect: #key as: Array) equals: #( 'alpha' #appliedStereotypes 'zeta' ).
	self assert: stereotypesList class identicalTo: SpListPresenter.
	self assert: stereotypesList items asArray equals: {
			secondStereotype.
			firstStereotype }.
	self assert: stereotypePropsTable class identicalTo: SpTablePresenter.
	self assert: stereotypePropsTable items asArray equals: {
			{ 'label'. 'AlphaStereo'. 'Second' }.
			{ 'priority'. 'BetaStereo'. 9 } }
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testInspectorProperties [
	self
		assert: OPUMLMetamodelTestChildElement new inspectorProperties
		equals:
			{#emptyValue -> #().
			#fromParent -> 12.
			#nilValue -> nil.
			#operation -> #operation}
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testNonEmptyInspectorProperties [
	self
		assert: OPUMLMetamodelTestChildElement new nonEmptyinspectorProperties
		equals:
			{#fromParent -> 12.
			#operation -> #operation}
]

{ #category : 'tests  - ocl-experimental' }
OPUMLMetamodelElementTemplateTest >> testOclAsType [

	| el |
	el := OPUMLMetamodelTestChildElement new.
	self assert: (el oclAsType: 'MetamodelTestParentElement') class identicalTo: OPUMLMetamodelTestParentElement
]

{ #category : 'tests  - ocl-experimental' }
OPUMLMetamodelElementTemplateTest >> testOclClassifierNameFrom [

	| element anonymousSubclass |
	element := OPUMLMetamodelTestChildElement new.
	anonymousSubclass := OPUMLMetamodelElementTemplate newAnonymousSubclass.
	anonymousSubclass class compile: 'name ^ ''OPUMLSampleClass'''.
	anonymousSubclass compile: 'name ^ ''SampleInstance'''.
	self assert: (element oclClassifierNameFrom: 'Class') equals: 'Class'.
	self assert: (element oclClassifierNameFrom: anonymousSubclass) equals: 'SampleClass'.
	self assert: (element oclClassifierNameFrom: anonymousSubclass basicNew) equals: 'SampleInstance'.
	self should: [ element oclClassifierNameFrom: 123 ] raise: Error
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testOclClassifierNameFromTemplateHierarchy [

	| element namedElement |
	element := OPUMLMetamodelTestChildElement new.
	namedElement := OPUMLMetamodelTestStereotypedElement new
		                name: 'Customer';
		                yourself.
	self assert: element metaElementClass identicalTo: OPUMLMetamodelElementTemplate.
	self assert: element umlClassPrefix equals: 'OPUML'.
	self assert: (element oclClassifierNameFrom: OPUMLMetamodelTestChildElement) equals: 'MetamodelTestChildElement'.
	self assert: (element oclClassifierNameFrom: namedElement) equals: 'Customer'.
	self assert: (element oclClassifierNameFrom: 'Class') equals: 'Class'.
	self should: [ element oclClassifierNameFrom: 123 ] raise: Error
]

{ #category : 'tests  - ocl-experimental' }
OPUMLMetamodelElementTemplateTest >> testOclIsKindOf [

	| element |
	element := OPUMLMetamodelTestChildElement new.
	self
		assert: (element oclIsKindOf: 'MetamodelTestChildElement')
		description: 'Element must satisfy oclIsKindOf: for its own classifier'.
	self assert: (element oclIsKindOf: #Element) description: 'Every metamodel element must satisfy oclIsKindOf: #Element'.
	self
		deny: (element oclIsKindOf: 'NonExistentElement')
		description: 'Element must not satisfy oclIsKindOf: for an unrelated classifier'
]

{ #category : 'tests  - ocl-experimental' }
OPUMLMetamodelElementTemplateTest >> testOclIsKindOfParent [

	| el |
	el := OPUMLMetamodelTestChildElement new.
	self
		assert: (el oclIsKindOf: 'MetamodelTestParentElement')
		description: 'Element must satisfy oclIsKindOf: for its parent classifier'
]

{ #category : 'tests  - ocl-experimental' }
OPUMLMetamodelElementTemplateTest >> testOclIsTypeOf [

	| element |
	element := OPUMLMetamodelTestChildElement new.
	self
		assert: (element oclIsTypeOf: 'MetamodelTestChildElement')
		description: 'Element must satisfy oclIsTypeOf: for its exact classifier'.
	self
		deny: (element oclIsTypeOf: 'MetamodelTestParentElement')
		description: 'Element must not satisfy oclIsTypeOf: for its parent classifier'.
	self deny: (element oclIsTypeOf: #Element) description: 'Element must not satisfy oclIsTypeOf: #Element'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testPostCopyClonesGeneralizationsTagsAndCollections [

	| original copy originalParentSlice copyParentSlice uninitialized uninitializedCopy |
	original := OPUMLMetamodelTestStereotypedElement new.
	original name: 'Original'.
	original extension_BaseStereo: (OrderedCollection with: #item1).
	original tagAt: #custom put: 'value1'.
	original tagAt: #appliedStereotypes put: (OrderedCollection with: #fakeStereo).
	original tagAt: #extension_Demo put: #fakeExtension.
	original uuid.

	copy := original copy.
	self deny: copy identicalTo: original.
	self deny: copy uuid equals: original uuid.
	self assert: copy identity identicalTo: copy.
	self deny: (copy instVarNamed: #sharedGeneralizations) identicalTo: (original instVarNamed: #sharedGeneralizations).

	originalParentSlice := original oclAsType: #MetamodelTestParentElement.
	copyParentSlice := copy oclAsType: #MetamodelTestParentElement.
	self deny: copyParentSlice identicalTo: originalParentSlice.
	self assert: copyParentSlice identity identicalTo: copy.
	self assert: (copy instVarNamed: #directGeneralizations) first identicalTo: copyParentSlice.

	copy name: 'Renamed'.
	self assert: original name equals: 'Original'.
	self assert: copy name equals: 'Renamed'.

	copy extension_BaseStereo add: #item2.
	self assert: original extension_BaseStereo asArray equals: #( #item1 ).
	self assert: copy extension_BaseStereo asArray equals: #( #item1 #item2 ).

	self assert: (copy tagAt: #custom) equals: 'value1'.
	self deny: (copy hasTagAt: #appliedStereotypes) description: 'Copied element must not retain appliedStereotypes tag'.
	self deny: (copy hasTagAt: #extension_Demo) description: 'Copied element must not retain extension_* tags'.
	copy tagAt: #custom put: 'changed'.
	self assert: (original tagAt: #custom) equals: 'value1'.

	uninitialized := OPUMLMetamodelTestStereotypedElement basicNew.
	uninitialized extension_BaseStereo: (OrderedCollection with: #onlyItem).
	uninitializedCopy := uninitialized copy.
	uninitializedCopy extension_BaseStereo add: #extraItem.
	self assert: uninitialized extension_BaseStereo asArray equals: #( #onlyItem ).
	self assert: uninitializedCopy extension_BaseStereo asArray equals: #( #onlyItem #extraItem )
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testPresentedSelectors [

	self
		assert: OPUMLMetamodelTestChildElement new inspectorPropertiesSelectors
		equals: #( emptyValue fromParent nilValue operation )
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testRemoveTag [

	| el |
	el := OPUMLMetamodelTestChildElement new.
	el tagAt: 'key' put: 12.
	el removeTagAt: 'key'.
	self deny: (el hasTagAt: 'key') description: 'Element must not have tag at #key after removeTagAt:'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testRetrieveTag [
	| el |
	el := OPUMLMetamodelTestChildElement new.
	el tagAt: 'key' put: 12.
	self assert: (el tagAt: 'key') equals: 12
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testStereotypeProperties [

	| element firstStereotype secondStereotype |
	element := OPUMLMetamodelTestStereotypedElement new.
	firstStereotype := (self
		                    newStereotypeNamed: 'AlphaStereo'
		                    extensionEndName: 'extension_BaseStereo'
		                    baseTypeName: 'MetamodelTestParentElement'
		                    extraAttributeNames: #( 'label' 'priority' ))
		                   label: 'Primary';
		                   priority: 1;
		                   yourself.
	secondStereotype := (self
		                     newStereotypeNamed: 'BetaStereo'
		                     extensionEndName: 'extension_OtherStereo'
		                     baseTypeName: 'MetamodelTestChildElement'
		                     extraAttributeNames: #( 'label' ))
		                    label: 'Secondary';
		                    yourself.
	element applyStereotype: firstStereotype.
	element applyStereotype: secondStereotype.
	self assertCollection: element stereotypeProperties hasSameElements: {
			{ 'label'. 'AlphaStereo'. 'Primary' }.
			{ 'priority'. 'AlphaStereo'. 1 }.
			{ 'label'. 'BetaStereo'. 'Secondary' } }
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testTagAtIfAbsent [

	| element |
	element := OPUMLMetamodelTestChildElement new.
	self assert: (element tagAt: 'missing' ifAbsent: [ #fallback ]) equals: #fallback.
	element tagAt: 'present' put: 42.
	self assert: (element tagAt: 'present' ifAbsent: [ #fallback ]) equals: 42
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testTags [

	| element |
	element := OPUMLMetamodelTestChildElement new.
	self assertEmpty: element tags.
	element tagAt: 'key' put: 12.
	self assert: element tags equals: (OrderedDictionary with: 'key' -> 12)
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testUmlClassName [

	self assert: OPUMLMetamodelTestChildElement new umlClassName equals: 'MetamodelTestChildElement'
]

{ #category : 'tests' }
OPUMLMetamodelElementTemplateTest >> testUuid [

	| element generatedUuid customUuid |
	element := OPUMLMetamodelTestChildElement new.
	generatedUuid := element uuid.
	self assert: generatedUuid class identicalTo: UUID.
	self assert: element uuid identicalTo: generatedUuid.
	customUuid := UUID new.
	element uuid: customUuid.
	self assert: element uuid identicalTo: customUuid
]
