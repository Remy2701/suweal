import common
import gleeunit/should
import suweal/node
import suweal/surreal_ql
import suweal/surreal_type

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                           To String                                           //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn casting_int_to_string_test() {
  node.Casting(
    type_: surreal_type.Int,
    expression: node.identifier.create("field"),
  )
  |> node.to_string()
  |> should.equal("<int>field")
}

pub fn casting_string_parameter_to_string_test() {
  node.Casting(
    type_: surreal_type.String,
    expression: node.parameter.create("value"),
  )
  |> node.to_string()
  |> should.equal("<string>$value")
}

pub fn casting_record_to_string_test() {
  node.Casting(
    type_: surreal_type.Array(surreal_type.Bool),
    expression: node.parameter.create("value"),
  )
  |> node.to_string()
  |> should.equal("<array<bool>>$value")
}

pub fn casting_nested_to_string_test() {
  node.Casting(
    type_: surreal_type.Float,
    expression: node.Casting(
      type_: surreal_type.Int,
      expression: node.identifier.create("field"),
    ),
  )
  |> node.to_string()
  |> should.equal("<float><int>field")
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                       Replace Variables                                       //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn casting_replace_variables_test() {
  node.Casting(
    type_: surreal_type.Int,
    expression: node.parameter.create("value"),
  )
  |> node.replace_variables([#("value", surreal_ql.String("42"))])
  |> should.equal(node.Casting(
    type_: surreal_type.Int,
    expression: node.Value(surreal_ql.String("42")),
  ))
}

pub fn casting_replace_variables_keeps_unknown_test() {
  node.Casting(
    type_: surreal_type.Int,
    expression: node.parameter.create("other"),
  )
  |> node.replace_variables([#("value", surreal_ql.String("42"))])
  |> should.equal(node.Casting(
    type_: surreal_type.Int,
    expression: node.parameter.create("other"),
  ))
}

// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                           To Module                                           //
// ––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub fn casting_to_module_test() {
  node.Casting(
    type_: surreal_type.Int,
    expression: node.identifier.create("field"),
  )
  |> node.to_module()
  |> common.assert_imports([
    "import suweal/node",
    "import suweal/surreal_type",
  ])
  |> common.assert_node(
    "node.Casting(type_: surreal_type.Int, expression: node.Identifier(\"field\"))",
  )
}
