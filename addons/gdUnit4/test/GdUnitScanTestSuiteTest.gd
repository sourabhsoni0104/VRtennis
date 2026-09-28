

extends GdUnitTestSuite


func test_example() -> void:
	assert_that("This is a example message").has_length(25)
	assert_that("This is a example message").starts_with("This is a ex")


func test_b() -> void:
	pass



func test_b2() -> void:
	pass



func  	 test_b21 		 ( 	 ) 	 	  -> void:
	pass



func after() -> void:
	assert_array(get_children())\
		.extract("get_name")\
		.contains_exactly(["test_example", "test_b", "test_b2", "test_b21"])
