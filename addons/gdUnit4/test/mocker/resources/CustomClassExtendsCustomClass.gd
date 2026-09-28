class_name CustomClassExtendsCustomClass
extends CustomResourceTestClass


@warning_ignore("untyped_declaration")
func foo2():
	return "foo2 overriden"

func bar2() -> String:
	return bar(23, 42)
