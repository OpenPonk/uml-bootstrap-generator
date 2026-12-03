"
I provide custom Pharo template methods (handling ownership, nested packages, and contained types) that are injected into generated UML Package instances.
"
Class {
	#name : 'OPUMLMetaGenPackageTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenPackageTemplate >> generatenestedPackages [
	"References the packaged elements that are Packages."

	^ (self packagedElements select: [ :each | each oclIsKindOf: #Package ]) asArray
]

{ #category : 'accessing' }
OPUMLMetaGenPackageTemplate >> generatenestingPackage [
	"References the Package that owns this Package."

	| currentOwner |
	currentOwner := self owner.
	(currentOwner isNotNil and: [ currentOwner oclIsKindOf: #Package ]) ifTrue: [ ^ currentOwner ].
	^ nil
]

{ #category : 'accessing' }
OPUMLMetaGenPackageTemplate >> generatenestingPackage: aPackage [
	"References the Package that owns this Package."

	| oldPackage |
	oldPackage := self nestingPackage.
	oldPackage = aPackage ifTrue: [ ^ self ].
	oldPackage ifNotNil: [ oldPackage packagedElements remove: self identity ifAbsent: [ ] ].
	aPackage ifNotNil: [ aPackage packagedElements add: self identity ]
]

{ #category : 'accessing' }
OPUMLMetaGenPackageTemplate >> generateownedStereotypes [
	"References the Stereotypes that are owned by the Package."

	^ (self packagedElements select: [ :each | each oclIsKindOf: #Stereotype ]) asArray
]

{ #category : 'accessing' }
OPUMLMetaGenPackageTemplate >> generateownedTypes [
	"References the packaged elements that are Types."

	^ (self packagedElements select: [ :each | each oclIsKindOf: #Type ]) asArray
]

{ #category : 'implementation' }
OPUMLMetaGenPackageTemplate >> mustBeOwned [
	^ false
]

{ #category : 'implementation' }
OPUMLMetaGenPackageTemplate >> nestedPackage [
	^ (self packagedElements
		select: [ :each | each oclIsKindOf: #Package ]
		thenCollect: [ :each | each oclAsType: #Package ]) asSet
]

{ #category : 'implementation' }
OPUMLMetaGenPackageTemplate >> ownedStereotype [
	^ (self packagedElements
		select: [ :each | each oclIsKindOf: #Stereotype ]
		thenCollect: [ :each | each oclAsType: #Stereotype ]) asSet
]

{ #category : 'implementation' }
OPUMLMetaGenPackageTemplate >> ownedType [
	^ (self packagedElements
		select: [ :each | each oclIsKindOf: #Type ]
		thenCollect: [ :each | each oclAsType: #Type ]) asSet
]
