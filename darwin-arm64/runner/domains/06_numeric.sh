check_pool_blocks
check_interface_lists
check_interface_local_lifetimes
check_sets
check_set_iteration
check_set_errors
check_interface_value_matches
check_static_runtime
check_interface_dispatch
check_runtime_lists
check_interface_nil
check_function_values
check_default_borrow_callback
check_take_function_values
check_function_reference_channels
check_function_pairs
check_imported_function_values
check_float64
check_float_literal_rhs
check_float_literal_half
check_signed_constant_division
benchmark scalar-maps "$DIR/maps.meh"
benchmark cross-module "$DIR/cross_module/main.meh"
benchmark scalar-globals "$DIR/scalar_globals/main.meh"
benchmark local-lists "$DIR/local_lists.meh"
benchmark rolling-checksum "$DIR/rolling_checksum.meh"
check_literal_output
benchmark literal-output "$DIR/literal_output.meh"
printf 'scope: small kernels do not establish whole-project or self-host performance\n'
