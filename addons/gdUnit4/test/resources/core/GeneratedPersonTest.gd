class_name GeneratedPersonTest
extends GdUnitTestSuite


const __source = "res://addons/gdUnit4/test/resources/core/Person.gd"

func test_name() -> void:
	assert_that(Person.new().name()).is_equal("Hoschi")
