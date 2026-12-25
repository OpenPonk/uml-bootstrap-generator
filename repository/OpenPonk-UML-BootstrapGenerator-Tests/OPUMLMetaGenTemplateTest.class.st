"
I am a unit test class verifying that the template injection system accurately identifies supported classes and extracts the correct methods to be injected.
"
Class {
	#name : 'OPUMLMetaGenTemplateTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-UML-BootstrapGenerator-Tests-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator-Tests',
	#tag : 'Templates'
}

{ #category : 'instance creation' }
OPUMLMetaGenTemplateTest >> newAnonymousTemplateSubclassFor: aTemplateClass withAccessors: slotNames [

	| subclass existingSlotNames |
	subclass := aTemplateClass newAnonymousSubclass.
	existingSlotNames := aTemplateClass allInstVarNames.
	slotNames do: [ :slotName |
			(existingSlotNames includes: slotName) ifFalse: [ subclass addInstVarNamed: slotName ].
			subclass compile: (String streamContents: [ :stream |
						 stream << slotName.
						 stream cr.
						 stream tab.
						 stream << '^ '.
						 stream << slotName ]).
			subclass compile: (String streamContents: [ :stream |
						 stream << slotName << ': aValue'.
						 stream cr.
						 stream tab.
						 stream << slotName << ' := aValue' ]) ].
	^ subclass
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testAssociationTemplate [

	| associationClass association prefix classA classB endA endNil endB printed |
	associationClass := self
		                    newAnonymousTemplateSubclassFor: OPUMLMetaGenAssociationTemplate
		                    withAccessors: #( #name #memberEnds #ownedEnds ).
	prefix := 'an ' , associationClass name.
	association := associationClass new
		               memberEnds: #(  );
		               ownedEnds: #(  );
		               yourself.
	printed := String streamContents: [ :stream | association generateprintOn: stream ].
	self assert: printed equals: prefix , '(nil -> nil)'.

	association name: ''.
	printed := String streamContents: [ :stream | association generateprintOn: stream ].
	self assert: printed equals: prefix , '(nil -> nil)'.

	classA := OPUMLClass new
		          name: 'Alpha';
		          yourself.
	classB := OPUMLClass new
		          name: 'Beta';
		          yourself.
	endA := OPUMLMetaGenTestDouble new
		        type: classA;
		        yourself.
	endNil := OPUMLMetaGenTestDouble new.
	endB := OPUMLMetaGenTestDouble new
		        type: classB;
		        yourself.
	association
		name: 'links';
		memberEnds: {
				endA.
				endNil };
		ownedEnds: {
				endA.
				endB }.
	printed := String streamContents: [ :stream | association generateprintOn: stream ].
	self assert: printed equals: prefix , '(''links'': Class(''Alpha'') -> nil -> Class(''Beta''))'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testAssociationTemplateEndTypes [

	| associationClass association classA assocB endA endB endNil endDup |
	associationClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenAssociationTemplate withAccessors: #( #memberEnds ).
	classA := OPUMLMetaGenTestDouble new.
	assocB := OPUMLMetaGenTestDouble new.
	endA := OPUMLMetaGenTestDouble new
		        type: classA;
		        yourself.
	endB := OPUMLMetaGenTestDouble new
		        type: assocB;
		        yourself.
	endNil := OPUMLMetaGenTestDouble new.
	endDup := OPUMLMetaGenTestDouble new
		          type: classA;
		          yourself.
	association := associationClass new
		               memberEnds: {
				               endA.
				               endNil.
				               endB.
				               endDup };
		               yourself.

	self assert: association generateendTypes equals: {
			classA.
			assocB }.
	self assert: association generateendTypes class identicalTo: Array
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testClassTemplateSuperClasses [

	| classTemplateSubclass umlClass superClassA superInterface superClassB |
	classTemplateSubclass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenClassTemplate withAccessors: #( #generals ).
	superClassA := OPUMLMetaGenTestDouble new
		               kinds: #( #Class #Classifier );
		               yourself.
	superInterface := OPUMLMetaGenTestDouble new
		                  kinds: #( #Interface #Classifier );
		                  yourself.
	superClassB := OPUMLMetaGenTestDouble new
		               kinds: #( #Class #Classifier );
		               yourself.
	umlClass := classTemplateSubclass new
		            generals: {
				            superClassA.
				            superInterface.
				            superClassB };
		            yourself.

	self assert: umlClass generatesuperClasses equals: {
			superClassA.
			superClassB }.
	self assert: umlClass generatesuperClasses class identicalTo: Array
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testClassifierTemplate [

	| classifierClass root parentA parentB child singleChild genRoot genA genB genSingle |
	classifierClass := self
		                   newAnonymousTemplateSubclassFor: OPUMLMetaGenClassifierTemplate
		                   withAccessors: #( #attributes #generalizations ).
	root := classifierClass new
		        attributes: #( #rootAttr );
		        generalizations: #(  );
		        yourself.
	genRoot := OPUMLMetaGenTestDouble new
		           general: root;
		           yourself.
	parentA := classifierClass new
		           attributes: #( #parentAAttr #sharedAttr );
		           generalizations: { genRoot };
		           yourself.
	parentB := classifierClass new
		           attributes: #( #parentBAttr #sharedAttr );
		           generalizations: { genRoot };
		           yourself.
	genA := OPUMLMetaGenTestDouble new
		        general: parentA;
		        yourself.
	genB := OPUMLMetaGenTestDouble new
		        general: parentB;
		        yourself.
	child := classifierClass new
		         attributes: #( #ownAttr );
		         generalizations: {
				         genA.
				         genB };
		         yourself.
	genSingle := OPUMLMetaGenTestDouble new
		             general: parentA;
		             yourself.
	singleChild := classifierClass new
		               attributes: #( #singleAttr );
		               generalizations: { genSingle };
		               yourself.

	self assertCollection: child parents hasSameElements: {
			parentA.
			parentB }.
	self assertCollection: child general hasSameElements: {
			parentA.
			parentB }.
	self assertCollection: child allParents hasSameElements: {
			parentA.
			parentB.
			root }.
	self assert: root allAttributes equals: #( #rootAttr ).
	self assert: child allAttributes first equals: #ownAttr.
	self assert: child allAttributes size equals: 5.
	self assertCollection: child allAttributes hasSameElements: #( #ownAttr #parentAAttr #parentBAttr #sharedAttr #rootAttr ).
	self assert: singleChild allAttributes equals: #( #singleAttr #parentAAttr #sharedAttr #rootAttr )
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testClassifierTemplateGeneralsAndAllAttributes [

	| classifierClass root parentA parentB child genRoot genA genB genNil genDup |
	classifierClass := self
		                   newAnonymousTemplateSubclassFor: OPUMLMetaGenClassifierTemplate
		                   withAccessors: #( #attributes #generalizations ).
	root := classifierClass new
		        attributes: #( #rootAttr );
		        generalizations: #(  );
		        yourself.
	genRoot := OPUMLMetaGenTestDouble new
		           general: root;
		           yourself.
	parentA := classifierClass new
		           attributes: #( #parentAAttr #sharedAttr );
		           generalizations: { genRoot };
		           yourself.
	parentB := classifierClass new
		           attributes: #( #parentBAttr #sharedAttr );
		           generalizations: { genRoot };
		           yourself.
	genA := OPUMLMetaGenTestDouble new
		        general: parentA;
		        yourself.
	genB := OPUMLMetaGenTestDouble new
		        general: parentB;
		        yourself.
	genNil := OPUMLMetaGenTestDouble new.
	genDup := OPUMLMetaGenTestDouble new
		          general: parentA;
		          yourself.
	child := classifierClass new
		         attributes: #( #ownAttr );
		         generalizations: {
				         genA.
				         genNil.
				         genB.
				         genDup };
		         yourself.

	self assert: child generategenerals equals: {
			parentA.
			parentB }.
	self assert: child generategenerals class identicalTo: Array.
	self assert: child allAttributes size equals: 5.
	self assert: child allAttributes first equals: #ownAttr.
	self assertCollection: child allAttributes hasSameElements: #( #ownAttr #parentAAttr #parentBAttr #sharedAttr #rootAttr )
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testCustomMethods [

	self
		assertCollection: (OPUMLMetaGenAssociationTemplate new customMethods collect: #selector)
		hasSameElements: #( #generateendTypes #generateprintOn: ).
	self
		assertCollection: (OPUMLMetaGenClassTemplate new customMethods collect: #selector)
		hasSameElements: #( #generatesuperClasses ).
	self
		assertCollection: (OPUMLMetaGenClassifierTemplate new customMethods collect: #selector)
		hasSameElements: #( #generategenerals ).
	self
		assertCollection: (OPUMLMetaGenEnumerationLiteralTemplate new customMethods collect: #selector)
		hasSameElements: #( #generateclassifier ).
	self
		assertCollection: (OPUMLMetaGenExtensionEndTemplate new customMethods collect: #selector)
		hasSameElements: #( #generatelower ).
	self
		assertCollection: (OPUMLMetaGenGeneralizationTemplate new customMethods collect: #selector)
		hasSameElements: #( #generateprintOn: ).
	self
		assertCollection: (OPUMLMetaGenPackageTemplate new customMethods collect: #selector)
		hasSameElements:
		#( #generatenestedPackages #generatenestingPackage #generatenestingPackage: #generateownedStereotypes #generateownedTypes ).
	self
		assertCollection: (OPUMLMetaGenParameterTemplate new customMethods collect: #selector)
		hasSameElements: #( #generatedefault ).
	self
		assertCollection: (OPUMLMetaGenPropertyTemplate new customMethods collect: #selector)
		hasSameElements: #( #generateprintOn: ).
	self
		assertCollection: (OPUMLMetaGenStereotypeTemplate new customMethods collect: #selector)
		hasSameElements: #( #generateprofile ).
	self
		assertCollection: (OPUMLMetaGenTypeTemplate new customMethods collect: #selector)
		hasSameElements: #( #generatepackage #generatepackage: ).
	self assertEmpty: OPUMLMetaGenElementTemplate new customMethods.
	self assertEmpty: OPUMLMetaGenExtensionTemplate new customMethods.
	self assertEmpty: OPUMLMetamodelGeneratorValuesTemplates new customMethods
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testElementTemplateAllOwnedElements [

	| elementClass root childA childB grandChild |
	elementClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenElementTemplate withAccessors: #( #ownedElements ).
	elementClass compile: 'identity ^ self'.
	grandChild := OPUMLMetaGenTestDouble new.
	childA := OPUMLMetaGenTestDouble new
		          ownedElements: { grandChild };
		          yourself.
	childB := OPUMLMetaGenTestDouble new
		          ownedElements: { grandChild };
		          yourself.
	root := elementClass new
		        ownedElements: {
				        childA.
				        childB };
		        yourself.
	grandChild ownedElements: { root }.

	self assert: root allOwnedElements equals: {
			childA.
			childB.
			grandChild }.
	self assert: root allOwnedElements class identicalTo: Array
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testEnumerationLiteralAndParameterTemplates [

	| literalClass enum literal parameterClass parameter |
	literalClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenEnumerationLiteralTemplate withAccessors: #( #enumeration ).
	enum := OPUMLMetaGenTestDouble new.
	literal := literalClass new
		           enumeration: enum;
		           yourself.
	self assert: literal generateclassifier identicalTo: enum.

	parameterClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenParameterTemplate withAccessors: #( #defaultValue ).
	parameter := parameterClass new.
	self assert: parameter generatedefault identicalTo: nil.
	parameter defaultValue: (OPUMLMetaGenTestDouble new
			 stringValue: 'hello';
			 yourself).
	self assert: parameter generatedefault equals: 'hello'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testExtensionEndTemplate [

	| extensionEndClass extensionEnd |
	extensionEndClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenExtensionEndTemplate withAccessors: #( #lowerValue ).
	extensionEnd := extensionEndClass new.
	self assert: extensionEnd lowerBound equals: 0.
	extensionEnd lowerValue: (OPUMLMetaGenTestDouble new
			 integerValue: 1;
			 yourself).
	self assert: extensionEnd lowerBound equals: 1
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testExtensionEndTemplateLower [

	| extensionEndClass extensionEnd |
	extensionEndClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenExtensionEndTemplate withAccessors: #( #lowerValue ).
	extensionEnd := extensionEndClass new.
	self assert: extensionEnd generatelower equals: 0.
	extensionEnd lowerValue: (OPUMLMetaGenTestDouble new
			 integerValue: 1;
			 yourself).
	self assert: extensionEnd generatelower equals: 1
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testExtensionTemplate [

	| extensionClass extensionEndClass ownedEnd metaclass metaclassEnd extension |
	extensionClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenExtensionTemplate withAccessors: #( #ownedEnd #memberEnds ).
	extensionEndClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenExtensionEndTemplate withAccessors: #( #lowerValue ).
	ownedEnd := extensionEndClass new.
	metaclass := OPUMLMetaGenTestDouble new.
	metaclassEnd := OPUMLMetaGenTestDouble new
		                type: metaclass;
		                yourself.
	extension := extensionClass new
		             ownedEnd: ownedEnd;
		             memberEnds: {
				             ownedEnd.
				             metaclassEnd };
		             yourself.

	self assert: extension metaclassEnd identicalTo: metaclassEnd.
	self assert: extension metaclass identicalTo: metaclass.
	self deny: extension isRequired description: 'Extension with lowerValue = nil must not be required'.

	ownedEnd lowerValue: (OPUMLMetaGenTestDouble new
			 integerValue: 1;
			 yourself).
	self assert: extension isRequired description: 'Extension with lowerBound = 1 must be required'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testGeneralizationTemplate [

	| generalizationClass generalization specificClass generalClass basePrefix printed |
	generalizationClass := self
		                       newAnonymousTemplateSubclassFor: OPUMLMetaGenGeneralizationTemplate
		                       withAccessors: #( #specific #general ).
	generalization := generalizationClass new.
	basePrefix := String streamContents: [ :stream | generalization printOn: stream ].
	printed := String streamContents: [ :stream | generalization generateprintOn: stream ].
	self assert: printed equals: basePrefix , '(nil -> nil)'.

	specificClass := OPUMLClass new
		                 name: 'Sub';
		                 yourself.
	generalClass := OPUMLClass new
		                name: 'Super';
		                yourself.
	generalization
		specific: specificClass;
		general: generalClass.
	printed := String streamContents: [ :stream | generalization generateprintOn: stream ].
	self assert: printed equals: basePrefix , '(Class(''Sub'') -> Class(''Super''))'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testImplementedMethods [

	self
		assertCollection: (OPUMLMetaGenClassifierTemplate new implementedMethods collect: #key)
		hasSameElements: #( #allAttributes #allParents #general #parents ).
	self assertCollection: (OPUMLMetaGenElementTemplate new implementedMethods collect: #key) hasSameElements: #( #allOwnedElements ).
	self
		assertCollection: (OPUMLMetaGenExtensionTemplate new implementedMethods collect: #key)
		hasSameElements: #( #isRequired #metaclass #metaclassEnd ).
	self assertCollection: (OPUMLMetaGenExtensionEndTemplate new implementedMethods collect: #key) hasSameElements: #( #lowerBound ).
	self
		assertCollection: (OPUMLMetaGenMultiplicityElementTemplate new implementedMethods collect: #key)
		hasSameElements: #( #isMultivalued #lower #lowerBound #upper #upperBound ).
	self
		assertCollection: (OPUMLMetaGenPackageTemplate new implementedMethods collect: #key)
		hasSameElements: #( #mustBeOwned #nestedPackage #ownedStereotype #ownedType ).
	self
		assertCollection: (OPUMLMetaGenPropertyTemplate new implementedMethods collect: #key)
		hasSameElements: #( #isComposite #isNavigable #opposite )
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testMethodsForInClassNamed [

	| valuesTemplate propertyTemplate operation missingOperation result |
	valuesTemplate := OPUMLMetamodelGeneratorValuesTemplates new.
	propertyTemplate := OPUMLMetaGenPropertyTemplate new.
	operation := OPUMLProfileTestElement new
		             name: 'isNull';
		             yourself.
	missingOperation := OPUMLProfileTestElement new
		                    name: 'nonExistent';
		                    yourself.

	self assertEmpty: (valuesTemplate methodsFor: operation inClassNamed: 'Class').
	self assertEmpty: (valuesTemplate methodsFor: missingOperation inClassNamed: 'ValueSpecification').
	result := valuesTemplate methodsFor: operation inClassNamed: 'ValueSpecification'.
	self assert: result size equals: 1.
	self assert: result first body equals: #( '^ false' ).
	self assert: result first language equals: #( #Pharo ).

	self assertEmpty: (propertyTemplate methodsFor: missingOperation inClassNamed: 'Class').
	self assertEmpty: (propertyTemplate methodsFor: missingOperation inClassNamed: 'Property').
	result := propertyTemplate
		          methodsFor: (OPUMLProfileTestElement new
				           name: 'opposite';
				           yourself)
		          inClassNamed: 'Property'.
	self assert: result size equals: 1.
	self assert: result first language equals: #( #Pharo )
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testMultiplicityElementTemplate [

	| multiplicityClass element |
	multiplicityClass := self
		                     newAnonymousTemplateSubclassFor: OPUMLMetaGenMultiplicityElementTemplate
		                     withAccessors: #( #lowerValue #upperValue ).
	element := multiplicityClass new.
	self assert: element lowerBound equals: 1.
	self assert: element lower equals: 1.
	self assert: element upperBound equals: 1.
	self assert: element upper equals: 1.
	self deny: element isMultivalued description: 'Default multiplicity 1..1 must not be multivalued'.

	element lowerValue: OPUMLMetaGenTestDouble new.
	element upperValue: OPUMLMetaGenTestDouble new.
	self assert: element lowerBound equals: 1.
	self assert: element upperBound equals: 1.

	element lowerValue: (OPUMLMetaGenTestDouble new
			 integerValue: 0;
			 yourself).
	element upperValue: (OPUMLMetaGenTestDouble new
			 unlimitedValue: 2;
			 yourself).
	self assert: element lowerBound equals: 0.
	self assert: element upperBound equals: 2.
	self assert: element isMultivalued description: 'Multiplicity with upperBound = 2 must be multivalued'.

	element upperValue: (OPUMLMetaGenTestDouble new
			 unlimitedValue: '*';
			 yourself).
	self assert: element upperBound equals: '*'.
	self assert: element isMultivalued description: 'Multiplicity with upperBound = ''*'' must be multivalued'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testPackageTemplate [

	| packageClass umlPackage nestedPackage stereotype typeOnly comment castPackage castStereotype castType |
	packageClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenPackageTemplate withAccessors: #( #packagedElements ).
	castPackage := OPUMLMetaGenTestDouble new.
	castStereotype := OPUMLMetaGenTestDouble new.
	castType := OPUMLMetaGenTestDouble new.
	nestedPackage := OPUMLMetaGenTestDouble new
		                 kinds: #( #Package );
		                 castTarget: castPackage;
		                 yourself.
	stereotype := OPUMLMetaGenTestDouble new
		              kinds: #( #Stereotype #Type );
		              castTarget: castStereotype;
		              yourself.
	typeOnly := OPUMLMetaGenTestDouble new
		            kinds: #( #Type );
		            castTarget: castType;
		            yourself.
	comment := OPUMLMetaGenTestDouble new
		           kinds: #( #Comment );
		           yourself.
	umlPackage := packageClass new
		              packagedElements: {
				              nestedPackage.
				              stereotype.
				              typeOnly.
				              comment };
		              yourself.

	self deny: umlPackage mustBeOwned description: 'Package mustBeOwned must return false'.
	self assertCollection: umlPackage nestedPackage hasSameElements: { castPackage }.
	self assertCollection: umlPackage ownedStereotype hasSameElements: { castStereotype }.
	self assertCollection: umlPackage ownedType hasSameElements: {
			castStereotype.
			castType }
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testPackageTemplateDerivedPluralGettersAndNestingPackage [

	| packageClass umlPackage nestedPackage stereotype typeOnly comment outerPackage secondOuterPackage |
	packageClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenPackageTemplate withAccessors: #( #packagedElements
	                   #owner ).
	packageClass compile: 'identity ^ self'.
	packageClass compile: 'nestingPackage ^ self generatenestingPackage'.
	nestedPackage := OPUMLMetaGenTestDouble new
		                 kinds: #( #Package );
		                 yourself.
	stereotype := OPUMLMetaGenTestDouble new
		              kinds: #( #Stereotype #Type );
		              yourself.
	typeOnly := OPUMLMetaGenTestDouble new
		            kinds: #( #Type );
		            yourself.
	comment := OPUMLMetaGenTestDouble new
		           kinds: #( #Comment );
		           yourself.
	umlPackage := packageClass new
		              packagedElements: {
				              nestedPackage.
				              stereotype.
				              typeOnly.
				              comment };
		              yourself.

	self assert: umlPackage generatenestedPackages equals: { nestedPackage }.
	self assert: umlPackage generateownedStereotypes equals: { stereotype }.
	self assert: umlPackage generateownedTypes equals: {
			stereotype.
			typeOnly }.
	self assert: umlPackage generateownedTypes class identicalTo: Array.

	outerPackage := OPUMLMetaGenTestDouble new
		                kinds: #( #Package );
		                packagedElements: OrderedCollection new;
		                yourself.
	secondOuterPackage := OPUMLMetaGenTestDouble new
		                      kinds: #( #Package );
		                      packagedElements: OrderedCollection new;
		                      yourself.
	self assert: umlPackage generatenestingPackage identicalTo: nil.
	umlPackage owner: comment.
	self assert: umlPackage generatenestingPackage identicalTo: nil.
	umlPackage owner: nil.

	umlPackage generatenestingPackage: outerPackage.
	self assert: outerPackage packagedElements asArray equals: { umlPackage }.
	umlPackage owner: outerPackage.
	self assert: umlPackage generatenestingPackage identicalTo: outerPackage.

	umlPackage generatenestingPackage: outerPackage.
	self assert: outerPackage packagedElements asArray equals: { umlPackage }.

	umlPackage generatenestingPackage: secondOuterPackage.
	self assertEmpty: outerPackage packagedElements.
	self assert: secondOuterPackage packagedElements asArray equals: { umlPackage }.
	umlPackage owner: secondOuterPackage.

	umlPackage generatenestingPackage: nil.
	self assertEmpty: secondOuterPackage packagedElements.

	umlPackage generatenestingPackage: nil.
	self assertEmpty: secondOuterPackage packagedElements
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testPropertyTemplate [

	| propertyClass property otherProperty thirdProperty association generator isCompositeBody cbClass operation |
	propertyClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenPropertyTemplate withAccessors: #( #owningClass #association ).
	propertyClass compile: 'identity ^ self'.
	property := propertyClass new.
	otherProperty := propertyClass new.
	thirdProperty := propertyClass new.

	self assert: property opposite identicalTo: nil.
	self deny: property isNavigable description: 'Property with nil owningClass and nil association must not be navigable'.

	association := OPUMLMetaGenTestDouble new
		               memberEnds: { property };
		               navigableOwnedEnds: #(  );
		               yourself.
	property association: association.
	self assert: property opposite identicalTo: nil.
	self deny: property isNavigable description: 'Property without owningClass and not in navigableOwnedEnds must not be navigable'.

	association memberEnds: {
			property.
			otherProperty.
			thirdProperty }.
	self assert: property opposite identicalTo: nil.

	association memberEnds: {
			property.
			otherProperty }.
	association navigableOwnedEnds: { property }.
	self assert: property opposite identicalTo: otherProperty.
	self assert: property isNavigable description: 'Property in association navigableOwnedEnds must be navigable'.

	property association: nil.
	property owningClass: OPUMLMetaGenTestDouble new.
	self assert: property isNavigable description: 'Property with non-nil owningClass must be navigable'.

	isCompositeBody := OPUMLMetaGenPropertyTemplate new implementedMethods asDictionary at: #isComposite.
	generator := OPUMLMetamodelGenerator new
		             classPrefix: 'MBUT';
		             yourself.
	self assert: (generator prefixClassNamesInText: isCompositeBody) equals: '^ self aggregation = MBUTAggregationKind composite'.
	cbClass := CBClass new.
	operation := BootUMLOperation new
		             name: 'isComposite';
		             method: { (BootUMLOpaqueExpression new
				              body: { isCompositeBody };
				              language: #( #Pharo );
				              yourself) };
		             yourself.
	generator addRealOperation: operation to: cbClass.
	self assert: (OCParser parseMethod: (cbClass methodNamed: #isComposite) source) selector equals: #isComposite
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testPropertyTemplateDelegatedIdentity [

	| propertyClass innerProperty outerIdentity otherEnd association |
	propertyClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenPropertyTemplate withAccessors: #( #owningClass #association ).
	propertyClass addInstVarNamed: #outerIdentity.
	propertyClass compile: 'identity ^ outerIdentity'.
	outerIdentity := OPUMLMetaGenTestDouble new.
	otherEnd := OPUMLMetaGenTestDouble new.
	innerProperty := propertyClass new.
	innerProperty instVarNamed: #outerIdentity put: outerIdentity.
	association := OPUMLMetaGenTestDouble new
		               memberEnds: {
				               outerIdentity.
				               otherEnd };
		               navigableOwnedEnds: { outerIdentity };
		               yourself.
	innerProperty association: association.

	self assert: innerProperty opposite identicalTo: otherEnd.
	self
		assert: innerProperty isNavigable
		description: 'Delegated Property slice whose outer identity is in navigableOwnedEnds must be navigable'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testPropertyTemplatePrintOn [

	| propertyClass property prefix typeClass printed |
	propertyClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenPropertyTemplate withAccessors: #( #name #type ).
	prefix := 'an ' , propertyClass name.
	property := propertyClass new.
	printed := String streamContents: [ :stream | property generateprintOn: stream ].
	self assert: printed equals: prefix , '()'.

	typeClass := OPUMLClass new
		             name: 'Target';
		             yourself.
	property
		name: '';
		type: typeClass.
	printed := String streamContents: [ :stream | property generateprintOn: stream ].
	self assert: printed equals: prefix , '(Class(''Target''))'.

	property
		name: 'role';
		type: nil.
	printed := String streamContents: [ :stream | property generateprintOn: stream ].
	self assert: printed equals: prefix , '(role)'.

	property type: typeClass.
	printed := String streamContents: [ :stream | property generateprintOn: stream ].
	self assert: printed equals: prefix , '(role: Class(''Target''))'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testStereotypeTemplateProfile [

	| stereotypeClass profile subPackage plainPackage stereotype |
	stereotypeClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenStereotypeTemplate withAccessors: #( #owner ).
	profile := OPUMLMetaGenTestDouble new
		           kinds: #( #Profile #Package );
		           yourself.
	subPackage := OPUMLMetaGenTestDouble new
		              kinds: #( #Package );
		              owner: profile;
		              yourself.
	plainPackage := OPUMLMetaGenTestDouble new
		                kinds: #( #Package );
		                yourself.
	stereotype := stereotypeClass new.

	self assert: stereotype generateprofile identicalTo: nil.
	stereotype owner: plainPackage.
	self assert: stereotype generateprofile identicalTo: nil.
	stereotype owner: profile.
	self assert: stereotype generateprofile identicalTo: profile.
	stereotype owner: subPackage.
	self assert: stereotype generateprofile identicalTo: profile
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testSupportedClasses [

	self assert: OPUMLMetaGenAssociationTemplate new supportedClasses equals: #( #Association ).
	self assert: OPUMLMetaGenClassTemplate new supportedClasses equals: #( #Class ).
	self assert: OPUMLMetaGenClassifierTemplate new supportedClasses equals: #( #Classifier ).
	self assert: OPUMLMetaGenElementTemplate new supportedClasses equals: #( #Element ).
	self assert: OPUMLMetaGenEnumerationLiteralTemplate new supportedClasses equals: #( #EnumerationLiteral ).
	self assert: OPUMLMetaGenExtensionTemplate new supportedClasses equals: #( #Extension ).
	self assert: OPUMLMetaGenExtensionEndTemplate new supportedClasses equals: #( #ExtensionEnd ).
	self assert: OPUMLMetaGenGeneralizationTemplate new supportedClasses equals: #( #Generalization ).
	self assert: OPUMLMetaGenMultiplicityElementTemplate new supportedClasses equals: #( #MultiplicityElement ).
	self assert: OPUMLMetaGenPackageTemplate new supportedClasses equals: #( #Package ).
	self assert: OPUMLMetaGenParameterTemplate new supportedClasses equals: #( #Parameter ).
	self assert: OPUMLMetaGenPropertyTemplate new supportedClasses equals: #( #Property ).
	self assert: OPUMLMetaGenStereotypeTemplate new supportedClasses equals: #( #Stereotype ).
	self assert: OPUMLMetaGenTypeTemplate new supportedClasses equals: #( #Type ).
	self
		assertCollection: OPUMLMetamodelGeneratorValuesTemplates new supportedClasses
		hasSameElements:
		#( #LiteralBoolean #LiteralInteger #LiteralNull #LiteralReal #LiteralString #LiteralUnlimitedNatural #ValueSpecification )
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testSupports [

	self
		assert: (OPUMLMetaGenPropertyTemplate new supportsClass: 'Property')
		description: 'OPUMLMetaGenPropertyTemplate must support Property class'.
	self
		deny: (OPUMLMetaGenPropertyTemplate new supportsClass: 'Class')
		description: 'OPUMLMetaGenPropertyTemplate must not support Class'.
	self
		assert: (OPUMLMetaGenClassifierTemplate new supportsClass: 'Classifier')
		description: 'OPUMLMetaGenClassifierTemplate must support Classifier class'.
	self
		assert: (OPUMLMetamodelGeneratorValuesTemplates new supportsClass: 'LiteralString')
		description: 'OPUMLMetamodelGeneratorValuesTemplates must support LiteralString'.
	self
		deny: (OPUMLMetamodelGeneratorValuesTemplates new supportsClass: 'UseMethodPerAccessor')
		description: 'OPUMLMetamodelGeneratorValuesTemplates must not support deleted UseMethodPerAccessor'
]

{ #category : 'tests' }
OPUMLMetaGenTemplateTest >> testTypeTemplatePackage [

	| typeClass umlType nonPackageOwner packageA packageB |
	typeClass := self newAnonymousTemplateSubclassFor: OPUMLMetaGenTypeTemplate withAccessors: #( #owner ).
	typeClass compile: 'identity ^ self'.
	typeClass compile: 'package ^ self generatepackage'.
	nonPackageOwner := OPUMLMetaGenTestDouble new
		                   kinds: #( #Class );
		                   yourself.
	packageA := OPUMLMetaGenTestDouble new
		            kinds: #( #Package );
		            packagedElements: OrderedCollection new;
		            yourself.
	packageB := OPUMLMetaGenTestDouble new
		            kinds: #( #Package );
		            packagedElements: OrderedCollection new;
		            yourself.
	umlType := typeClass new.

	self assert: umlType generatepackage identicalTo: nil.
	umlType owner: nonPackageOwner.
	self assert: umlType generatepackage identicalTo: nil.
	umlType owner: nil.

	umlType generatepackage: packageA.
	self assert: packageA packagedElements asArray equals: { umlType }.
	umlType owner: packageA.
	self assert: umlType generatepackage identicalTo: packageA.

	umlType generatepackage: packageA.
	self assert: packageA packagedElements asArray equals: { umlType }.

	umlType generatepackage: packageB.
	self assertEmpty: packageA packagedElements.
	self assert: packageB packagedElements asArray equals: { umlType }.
	umlType owner: packageB.

	umlType generatepackage: nil.
	self assertEmpty: packageB packagedElements.

	umlType generatepackage: nil.
	self assertEmpty: packageB packagedElements
]
