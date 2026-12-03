"
Provides custom Pharo package-containment accessors injected into the generated UML Type class, delegating ownership through packagedElements.
"
Class {
	#name : 'OPUMLMetaGenTypeTemplate',
	#superclass : 'OPUMLMetaGenTemplate',
	#category : 'OpenPonk-UML-BootstrapGenerator-Templates',
	#package : 'OpenPonk-UML-BootstrapGenerator',
	#tag : 'Templates'
}

{ #category : 'accessing' }
OPUMLMetaGenTypeTemplate >> generatepackage [
	"Specifies the owning Package of this Type, if any."

	| currentOwner |
	currentOwner := self owner.
	(currentOwner isNotNil and: [ currentOwner oclIsKindOf: #Package ]) ifTrue: [ ^ currentOwner ].
	^ nil
]

{ #category : 'accessing' }
OPUMLMetaGenTypeTemplate >> generatepackage: aPackage [
	"Specifies the owning Package of this Type, if any."

	| oldPackage |
	oldPackage := self package.
	oldPackage = aPackage ifTrue: [ ^ self ].
	oldPackage ifNotNil: [ oldPackage packagedElements remove: self identity ifAbsent: [ ] ].
	aPackage ifNotNil: [ aPackage packagedElements add: self identity ]
]
