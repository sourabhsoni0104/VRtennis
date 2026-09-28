
class_name CustomClass
extends RefCounted



class InnerClassA extends Node:
	var x: Variant


class InnerClassB extends InnerClassA:
	var y: Variant


class InnerClassC:

	func foo() -> String:
		return "foo"

class InnerClassD:
	class InnerInnerClassA:
		var x: Variant
