// SPDX-FileCopyrightText: 2023 Eric Joldasov
//
// SPDX-License-Identifier: GPL-3.0-or-later

// TODO:
// Send doc suggestions to upstream
// Review all conditions and checks

const std = @import("std");
const options = @import("options");

/// A gcc_jit_context encapsulates the state of a compilation.
/// You can set up options on it, and add types, functions and code, using
/// the API below.
///
/// Invoking gcc_jit_context_compile on it gives you a gcc_jit_result *
/// (or NULL), representing in-memory machine code.
///
/// You can call gcc_jit_context_compile repeatedly on one context, giving
/// multiple independent results.
///
/// Similarly, you can call gcc_jit_context_compile_to_file on a context
/// to compile to disk.
///
/// Eventually you can call gcc_jit_context_release to clean up the
/// context; any in-memory results created from it are still usable, and
/// should be cleaned up via gcc_jit_result_release.
pub const gcc_jit_context = opaque {
    extern fn gcc_jit_context_acquire() ?*gcc_jit_context;
    extern fn gcc_jit_context_release(ctxt: *gcc_jit_context) void;

    extern fn gcc_jit_context_set_str_option(ctxt: *gcc_jit_context, opt: gcc_jit_str_option.Type, value: ?[*:0]const u8) void;
    extern fn gcc_jit_context_set_int_option(ctxt: *gcc_jit_context, opt: gcc_jit_int_option.Type, value: c_int) void;
    extern fn gcc_jit_context_set_bool_option(ctxt: *gcc_jit_context, opt: gcc_jit_bool_option.Type, value: c_int) void;

    extern fn gcc_jit_context_compile(ctxt: *gcc_jit_context) ?*gcc_jit_result;

    extern fn gcc_jit_context_compile_to_file(ctxt: *gcc_jit_context, output_kind: gcc_jit_output_kind.Type, output_path: [*:0]const u8) void;
    extern fn gcc_jit_context_dump_to_file(ctxt: *gcc_jit_context, path: [*:0]const u8, update_locations: c_int) void;

    extern fn gcc_jit_context_set_logfile(ctxt: *gcc_jit_context, logfile: ?*std.c.FILE, flags: c_int, verbosity: c_int) void;
    extern fn gcc_jit_context_get_first_error(ctxt: *gcc_jit_context) ?[*:0]const u8;
    extern fn gcc_jit_context_get_last_error(ctxt: *gcc_jit_context) ?[*:0]const u8;

    extern fn gcc_jit_context_new_location(ctxt: *gcc_jit_context, filename: [*:0]const u8, line: c_int, column: c_int) ?*gcc_jit_location;

    extern fn gcc_jit_context_get_type(ctxt: *gcc_jit_context, @"type": gcc_jit_types.Type) ?*gcc_jit_type;
    extern fn gcc_jit_context_get_int_type(ctxt: ?*gcc_jit_context, num_bytes: c_int, is_signed: c_int) ?*gcc_jit_type;

    extern fn gcc_jit_context_new_array_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, element_type: *gcc_jit_type, num_elements: c_int) ?*gcc_jit_type;
    extern fn gcc_jit_context_new_field(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_field;

    extern fn gcc_jit_context_new_struct_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8, num_fields: c_int, fields: [*]*gcc_jit_field) ?*gcc_jit_struct;
    extern fn gcc_jit_context_new_opaque_struct(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8) ?*gcc_jit_struct;

    extern fn gcc_jit_context_new_union_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8, num_fields: c_int, fields: [*]*gcc_jit_field) ?*gcc_jit_type;
    extern fn gcc_jit_context_new_function_ptr_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, return_type: *gcc_jit_type, num_params: c_int, param_types: [*]*gcc_jit_type, is_variadic: c_int) ?*gcc_jit_type;
    extern fn gcc_jit_context_new_param(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_param;

    extern fn gcc_jit_context_new_function(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, kind: gcc_jit_function_kind.Type, return_type: *gcc_jit_type, name: [*:0]const u8, num_params: c_int, params: [*]*gcc_jit_param, is_variadic: c_int) ?*gcc_jit_function; // param not void
    extern fn gcc_jit_context_get_builtin_function(ctxt: *gcc_jit_context, name: [*:0]const u8) ?*gcc_jit_function;

    extern fn gcc_jit_context_new_global(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, kind: gcc_jit_global_kind.Type, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_lvalue;

    extern fn gcc_jit_context_new_rvalue_from_int(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: c_int) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_rvalue_from_long(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: c_long) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_zero(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_one(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_rvalue_from_double(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: f64) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_rvalue_from_ptr(ctxt: *gcc_jit_context, pointer_type: *gcc_jit_type, value: ?*anyopaque) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_null(ctxt: *gcc_jit_context, pointer_type: *gcc_jit_type) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_string_literal(ctxt: *gcc_jit_context, value: [*:0]const u8) ?*gcc_jit_rvalue;

    extern fn gcc_jit_context_new_unary_op(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: gcc_jit_unary_op.Type, result_type: *gcc_jit_type, rvalue: *gcc_jit_rvalue) ?*gcc_jit_rvalue;

    extern fn gcc_jit_context_new_binary_op(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: gcc_jit_binary_op.Type, result_type: *gcc_jit_type, a: *gcc_jit_rvalue, b: *gcc_jit_rvalue) ?*gcc_jit_rvalue;

    extern fn gcc_jit_context_new_comparison(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: gcc_jit_comparison.Type, a: *gcc_jit_rvalue, b: *gcc_jit_rvalue) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_call(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, func: *gcc_jit_function, numargs: c_int, args: [*]*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_call_through_ptr(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, fn_ptr: *gcc_jit_rvalue, numargs: c_int, args: [*]*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    extern fn gcc_jit_context_new_cast(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue, @"type": *gcc_jit_type) ?*gcc_jit_rvalue;

    extern fn gcc_jit_context_new_array_access(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, ptr: *gcc_jit_rvalue, index: *gcc_jit_rvalue) ?*gcc_jit_lvalue;

    extern fn gcc_jit_context_new_child_context(parent_ctxt: *gcc_jit_context) ?*gcc_jit_context;
    extern fn gcc_jit_context_dump_reproducer_to_file(ctxt: *gcc_jit_context, path: [*:0]const u8) void;
    extern fn gcc_jit_context_enable_dump(ctxt: *gcc_jit_context, dumpname: [*:0]const u8, out_ptr: *[*:0]u8) void;

    /// Acquire a JIT-compilation context.
    pub const acquire = gcc_jit_context_acquire;
    /// Release the context.  After this call, it's no longer valid to use
    /// the ctxt.
    pub const release = gcc_jit_context_release;

    /// Set a string option on the given context.
    ///
    /// The context takes a copy of the string, so the
    /// (const char *) buffer is not needed anymore after the call
    /// returns.
    pub const set_str_option = gcc_jit_context_set_str_option;
    /// Set an int option on the given context.
    pub const set_int_option = gcc_jit_context_set_int_option;
    /// Set a boolean option on the given context.
    ///
    /// Zero is "false" (the default), non-zero is "true".
    pub const set_bool_option = gcc_jit_context_set_bool_option;

    /// Compile the context to in-memory machine code.
    ///
    /// This can be called more that once on a given context,
    /// although any errors that occur will block further compilation.
    pub const compile = gcc_jit_context_compile;

    /// Compile the context to a file of the given kind.
    ///
    /// This can be called more that once on a given context,
    /// although any errors that occur will block further compilation.
    pub const compile_to_file = gcc_jit_context_compile_to_file;
    /// To help with debugging: dump a C-like representation to the given path,
    /// describing what's been set up on the context.
    ///
    /// If "update_locations" is true, then also set up gcc_jit_location
    /// information throughout the context, pointing at the dump file as if it
    /// were a source file.  This may be of use in conjunction with
    /// GCC_JIT_BOOL_OPTION_DEBUGINFO to allow stepping through the code in a
    /// debugger.
    pub const dump_to_file = gcc_jit_context_dump_to_file;

    /// To help with debugging; enable ongoing logging of the context's
    /// activity to the given FILE *.
    ///
    /// The caller remains responsible for closing "logfile".
    ///
    /// Params "flags" and "verbosity" are reserved for future use, and
    /// must both be 0 for now.
    pub const set_logfile = gcc_jit_context_set_logfile;
    /// To be called after any API call, this gives the first error message
    /// that occurred on the context.
    ///
    /// The returned string is valid for the rest of the lifetime of the
    /// context.
    ///
    /// If no errors occurred, this will be NULL.
    pub const get_first_error = gcc_jit_context_get_first_error;
    /// To be called after any API call, this gives the last error message
    /// that occurred on the context.
    ///
    /// If no errors occurred, this will be NULL.
    ///
    /// If non-NULL, the returned string is only guaranteed to be valid until
    /// the next call to libgccjit relating to this context.
    pub const get_last_error = gcc_jit_context_get_last_error;

    /// Creating source code locations for use by the debugger.
    /// Line and column numbers are 1-based.
    pub const new_location = gcc_jit_context_new_location;

    /// TODO
    pub const get_type = gcc_jit_context_get_type;
    /// Get the integer type of the given size and signedness. TODO num_bytes should be positive
    pub const get_int_type = gcc_jit_context_get_int_type;

    /// Given type "T", get type "T[N]" (for a constant N). TODO elements not void, num_elements should be positive
    pub const new_array_type = gcc_jit_context_new_array_type;
    /// Create a field, for use within a struct or union. TODO type not void
    pub const new_field = gcc_jit_context_new_field;

    /// Create a struct type from an array of fields. TODO maybe fields constant
    pub const new_struct_type = gcc_jit_context_new_struct_type;
    /// Create an opaque struct type.
    pub const new_opaque_struct = gcc_jit_context_new_opaque_struct;

    /// Unions work similarly to structs.
    pub const new_union_type = gcc_jit_context_new_union_type;
    /// TODO type not void
    pub const new_function_ptr_type = gcc_jit_context_new_function_ptr_type;
    /// Create a function param. TODO type not void
    pub const new_param = gcc_jit_context_new_param;

    /// Create a function.
    pub const new_function = gcc_jit_context_new_function;
    /// Create a reference to a builtin function (sometimes called
    /// intrinsic functions).
    pub const get_builtin_function = gcc_jit_context_get_builtin_function;

    /// TODO "type" not void
    pub const new_global = gcc_jit_context_new_global;

    /// TODO
    pub const new_rvalue_from_int = gcc_jit_context_new_rvalue_from_int;
    /// TODO
    pub const new_rvalue_from_long = gcc_jit_context_new_rvalue_from_long;
    /// TODO should be numeric type
    pub const zero = gcc_jit_context_zero;
    /// TODO should be numeric type
    pub const one = gcc_jit_context_one;
    /// TODO
    pub const new_rvalue_from_double = gcc_jit_context_new_rvalue_from_double;
    /// TODO
    pub const new_rvalue_from_ptr = gcc_jit_context_new_rvalue_from_ptr;
    /// TODO
    pub const @"null" = gcc_jit_context_null;
    /// TODO
    pub const new_string_literal = gcc_jit_context_new_string_literal;

    /// TODO
    pub const new_unary_op = gcc_jit_context_new_unary_op;

    /// TODO
    pub const new_binary_op = gcc_jit_context_new_binary_op;

    /// TODO
    pub const new_comparison = gcc_jit_context_new_comparison;
    /// Call of a specific function.
    pub const new_call = gcc_jit_context_new_call;
    /// Call through a function pointer.
    pub const new_call_through_ptr = gcc_jit_context_new_call_through_ptr;
    /// Type-coercion.
    ///
    /// Currently only a limited set of conversions are possible:
    ///   int <-> float
    ///   int <-> bool
    pub const new_cast = gcc_jit_context_new_cast;

    /// TODO
    pub const new_array_access = gcc_jit_context_new_array_access;

    /// Given an existing JIT context, create a child context.
    ///
    /// The child inherits a copy of all option-settings from the parent.
    ///
    /// The child can reference objects created within the parent, but not
    /// vice-versa.
    ///
    /// The lifetime of the child context must be bounded by that of the
    /// parent: you should release a child context before releasing the parent
    /// context.
    ///
    /// If you use a function from a parent context within a child context,
    /// you have to compile the parent context before you can compile the
    /// child context, and the gcc_jit_result of the parent context must
    /// outlive the gcc_jit_result of the child context.
    ///
    /// This allows caching of shared initializations.  For example, you could
    /// create types and declarations of global functions in a parent context
    /// once within a process, and then create child contexts whenever a
    /// function or loop becomes hot. Each such child context can be used for
    /// JIT-compiling just one function or loop, but can reference types
    /// and helper functions created within the parent context.
    ///
    /// Contexts can be arbitrarily nested, provided the above rules are
    /// followed, but it's probably not worth going above 2 or 3 levels, and
    /// there will likely be a performance hit for such nesting.
    pub const new_child_context = gcc_jit_context_new_child_context;
    /// Write C source code into "path" that can be compiled into a
    /// self-contained executable (i.e. with libgccjit as the only dependency).
    /// The generated code will attempt to replay the API calls that have been
    /// made into the given context.
    ///
    /// This may be useful when debugging the library or client code, for
    /// reducing a complicated recipe for reproducing a bug into a simpler
    /// form.
    ///
    /// Typically you need to supply the option "-Wno-unused-variable" when
    /// compiling the generated file (since the result of each API call is
    /// assigned to a unique variable within the generated C source, and not
    /// all are necessarily then used).
    pub const dump_reproducer_to_file = gcc_jit_context_dump_reproducer_to_file;
    /// Enable the dumping of a specific set of internal state from the
    /// compilation, capturing the result in-memory as a buffer.
    ///
    /// Parameter "dumpname" corresponds to the equivalent gcc command-line
    /// option, without the "-fdump-" prefix.
    /// For example, to get the equivalent of "-fdump-tree-vrp1", supply
    /// "tree-vrp1".
    /// The context directly stores the dumpname as a (const char *), so the
    /// passed string must outlive the context.
    ///
    /// gcc_jit_context_compile and gcc_jit_context_to_file
    /// will capture the dump as a dynamically-allocated buffer, writing
    /// it to ``*out_ptr``.
    ///
    /// The caller becomes responsible for calling
    ///    free (*out_ptr)
    /// each time that gcc_jit_context_compile or gcc_jit_context_to_file
    /// are called.  *out_ptr will be written to, either with the address of a
    /// buffer, or with NULL if an error occurred.
    ///
    /// This API entrypoint is likely to be less stable than the others.
    /// In particular, both the precise dumpnames, and the format and content
    /// of the dumps are subject to change.
    ///
    /// It exists primarily for writing the library's own test suite.
    pub const enable_dump = gcc_jit_context_enable_dump;

    /// Add an arbitrary gcc command-line option to the context.
    /// The context takes a copy of the string, so the
    /// (const char *) optname is not needed anymore after the call
    /// returns.
    ///
    /// Note that only some options are likely to be meaningful; there is no
    /// "frontend" within libgccjit, so typically only those affecting
    /// optimization and code-generation are likely to be useful.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_1; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_add_command_line_option
    pub const add_command_line_option =
        if (options.abi_version >= 1)
            @extern(
                *const fn (ctxt: *gcc_jit_context, optname: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_context_add_command_line_option" },
            )
        else
            @compileError("add_command_line_option is unavailable for ABI version 1");

    /// By default, libgccjit will issue an error about unreachable blocks
    /// within a function.
    ///
    /// This option can be used to disable that error.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_2; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_set_bool_allow_unreachable_blocks
    pub const set_bool_allow_unreachable_blocks =
        if (options.abi_version >= 2)
            @extern(
                *const fn (ctxt: *gcc_jit_context, bool_value: c_int) callconv(.c) void,
                .{ .name = "gcc_jit_context_set_bool_allow_unreachable_blocks" },
            )
        else
            @compileError("set_bool_allow_unreachable_blocks is unavailable for ABI version 2");

    /// Create a new gcc_jit_case instance for use in a switch statement.
    /// min_value and max_value must be constants of integer type.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_3; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_SWITCH_STATEMENTS
    pub const new_case =
        if (options.abi_version >= 3)
            @extern(
                *const fn (ctxt: *gcc_jit_context, min_value: *gcc_jit_rvalue, max_value: *gcc_jit_rvalue, dest_block: *gcc_jit_block) callconv(.c) ?*gcc_jit_case,
                .{ .name = "gcc_jit_context_new_case" },
            )
        else
            @compileError("new_case is unavailable for ABI version 3");

    /// Get the timer associated with a context (if any).
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const get_timer =
        if (options.abi_version >= 4)
            @extern(
                *const fn (ctxt: *gcc_jit_context) callconv(.c) ?*gcc_jit_timer,
                .{ .name = "gcc_jit_context_get_timer" },
            )
        else
            @compileError("get_timer is unavailable for ABI version 4");

    /// Associate a gcc_jit_timer instance with a context.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const set_timer =
        if (options.abi_version >= 4)
            @extern(
                *const fn (ctxt: *gcc_jit_context, timer: *gcc_jit_timer) callconv(.c) void,
                .{ .name = "gcc_jit_context_set_timer" },
            )
        else
            @compileError("set_timer is unavailable for ABI version 4");

    /// Implementation detail:
    /// libgccjit internally generates assembler, and uses "driver" code
    /// for converting it to other formats (e.g. shared libraries).
    ///
    /// By default, libgccjit will use an embedded copy of the driver
    /// code.
    ///
    /// This option can be used to instead invoke an external driver executable
    /// as a subprocess.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_5; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_set_bool_use_external_driver
    pub const set_bool_use_external_driver =
        if (options.abi_version >= 5)
            @extern(
                *const fn (ctxt: *gcc_jit_context, bool_value: c_int) callconv(.c) void,
                .{ .name = "gcc_jit_context_set_bool_use_external_driver" },
            )
        else
            @compileError("set_bool_use_external_driver is unavailable for ABI version 5");

    /// Build a vector rvalue from an array of elements.
    ///
    /// "vec_type" should be a vector type, created using gcc_jit_type_get_vector.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_10; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_new_rvalue_from_vector
    pub const new_rvalue_from_vector =
        if (options.abi_version >= 10)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, vec_type: *gcc_jit_type, num_elements: usize, elements: [*]*gcc_jit_rvalue) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_rvalue_from_vector" },
            )
        else
            @compileError("new_rvalue_from_vector is unavailable for ABI version 10");

    /// Add an arbitrary gcc driver option to the context.
    /// The context takes a copy of the string, so the
    /// (const char *) optname is not needed anymore after the call
    /// returns.
    ///
    /// Note that only some options are likely to be meaningful; there is no
    /// "frontend" within libgccjit, so typically only those affecting
    /// assembler and linker are likely to be useful.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_11; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_add_driver_option
    pub const add_driver_option =
        if (options.abi_version >= 11)
            @extern(
                *const fn (ctxt: *gcc_jit_context, optname: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_context_add_driver_option" },
            )
        else
            @compileError("add_driver_option is unavailable for ABI version 11");

    /// Create a bit field, for use within a struct or union.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_12; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_new_bitfield
    /// TODO type is int or bool, width should be positive, known size of type
    pub const new_bitfield =
        if (options.abi_version >= 12)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, width: c_int, name: [*:0]const u8) callconv(.c) ?*gcc_jit_field,
                .{ .name = "gcc_jit_context_new_bitfield" },
            )
        else
            @compileError("new_bitfield is unavailable for ABI version 12");

    /// Add "asm_stmts", a set of top-level asm statements, analogous to
    /// those created by GCC's "basic" asm syntax in C at file scope.
    pub const add_top_level_asm =
        if (options.abi_version >= 15)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, asm_stmts: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_context_add_top_level_asm" },
            )
        else
            @compileError("add_top_level_asm is unavailable for ABI version 15");

    /// Create a constructor for an array as an rvalue.
    ///
    /// Returns NULL on error.  `values` are copied and
    /// do not have to outlive the context.
    ///
    /// `type` specifies what the constructor will build and has to be
    /// an array.
    ///
    /// `num_values` specifies the number of elements in `values` and
    /// it can't have more elements than the array type.
    ///
    /// Each value in `values` sets the corresponding value in the array.
    /// If the array type itself has more elements than `values`, the
    /// left-over elements will be zeroed.
    ///
    /// Each value in `values` need to be the same unqualified type as the
    /// array type's element type.
    ///
    /// If `num_values` is 0, the `values` parameter will be
    /// ignored and zero initialization will be used.
    ///
    /// Note that a string literal rvalue can't be used to construct a char
    /// array.  It needs one rvalue for each char.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_19; you can test for its
    /// presence using:
    /// #ifdef LIBGCCJIT_HAVE_CTORS
    pub const new_array_constructor =
        if (options.abi_version >= 19)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, num_values: usize, values: [*]?*gcc_jit_rvalue) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_array_constructor" },
            )
        else
            @compileError("new_array_constructor is unavailable for ABI version 19");

    /// Create a constructor for a struct as an rvalue.
    ///
    /// Returns NULL on error.  The two parameter arrays are copied and
    /// do not have to outlive the context.
    ///
    /// `type` specifies what the constructor will build and has to be
    /// a struct.
    ///
    /// `num_values` specifies the number of elements in `values`.
    ///
    /// `fields` need to have the same length as `values`, or be NULL.
    ///
    /// If `fields` is null, the values are applied in definition order.
    ///
    /// Otherwise, each field in `fields` specifies which field in the struct to
    /// set to the corresponding value in `values`.  `fields` and `values`
    /// are paired by index.
    ///
    /// Each value has to have the same unqualified type as the field
    /// it is applied to.
    ///
    /// A NULL value element  in `values` is a shorthand for zero initialization
    /// of the corresponding field.
    ///
    /// The fields in `fields` have to be in definition order, but there
    /// can be gaps.  Any field in the struct that is not specified in
    /// `fields` will be zeroed.
    ///
    /// The fields in `fields` need to be the same objects that were used
    /// to create the struct.
    ///
    /// If `num_values` is 0, the array parameters will be
    /// ignored and zero initialization will be used.
    ///
    /// The constructor rvalue can be used for assignment to locals.
    /// It can be used to initialize global variables with
    /// gcc_jit_global_set_initializer_rvalue.  It can also be used as a
    /// temporary value for function calls and return values.
    ///
    /// The constructor can contain nested constructors.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_19; you can test for its
    /// presence using:
    /// #ifdef LIBGCCJIT_HAVE_CTORS
    pub const new_struct_constructor =
        if (options.abi_version >= 19)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, num_values: usize, fields: [*]?*gcc_jit_field, values: [*]?*gcc_jit_rvalue) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_struct_constructor" },
            )
        else
            @compileError("new_struct_constructor is unavailable for ABI version 19");

    /// Create a constructor for a union as an rvalue.
    ///
    /// Returns NULL on error.
    ///
    /// `type` specifies what the constructor will build and has to be
    /// an union.
    ///
    /// `field` specifies which field to set.  If it is NULL, the first
    /// field in the union will be set.  `field` need to be the same
    /// object that were used to create the union.
    ///
    /// `value` specifies what value to set the corresponding field to.
    /// If `value` is NULL, zero initialization will be used.
    ///
    /// Each value has to have the same unqualified type as the field
    /// it is applied to.
    ///
    /// `field` need to be the same objects that were used
    /// to create the union.
    ///
    /// The constructor rvalue can be used for assignment to locals.
    /// It can be used to initialize global variables with
    /// gcc_jit_global_set_initializer_rvalue.  It can also be used as a
    /// temporary value for function calls and return values.
    ///
    /// The constructor can contain nested constructors.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_19; you can test for its
    /// presence using:
    /// #ifdef LIBGCCJIT_HAVE_CTORS
    pub const new_union_constructor =
        if (options.abi_version >= 19)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, field: ?*gcc_jit_field, value: ?*gcc_jit_rvalue) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_union_constructor" },
            )
        else
            @compileError("new_union_constructor is unavailable for ABI version 19");

    /// Reinterpret a value as another type.
    ///
    /// The types must be of the same size.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_21; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_new_bitcast
    pub const new_bitcast =
        if (options.abi_version >= 21)
            @extern(
                *const fn (ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue, @"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_bitcast" },
            )
        else
            @compileError("new_bitcast is unavailable for ABI version 21");

    /// By default, libgccjit will print errors to stderr.
    ///
    /// This option can be used to disable the printing.
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_23; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_set_bool_print_errors_to_stderr
    pub const set_bool_print_errors_to_stderr =
        if (options.abi_version >= 23)
            @extern(
                *const fn (ctxt: *gcc_jit_context, enabled: c_int) callconv(.c) void,
                .{ .name = "gcc_jit_context_set_bool_print_errors_to_stderr" },
            )
        else
            @compileError("set_bool_print_errors_to_stderr is unavailable for ABI version 23");

    /// Generate an rvalue that is equal to the size of `type`.
    /// The parameter `type` must be non-NULL.
    ///
    /// This is equivalent to this C code:
    /// ```c
    /// sizeof (type)
    /// ```
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_27; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_new_sizeof
    pub const new_sizeof =
        if (options.abi_version >= 27)
            @extern(
                *const fn (ctxt: *gcc_jit_context, @"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_sizeof" },
            )
        else
            @compileError("new_sizeof is unavailable for ABI version 27");

    /// Generate an rvalue that is equal to the alignment of `type`.
    /// The parameter `type` must be non-NULL.
    ///
    /// This is equivalent to this C code:
    /// ```c
    /// _Alignof (type)
    /// ```
    ///
    /// This entrypoint was added in LIBGCCJIT_ABI_28; you can test for
    /// its presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_context_new_alignof
    pub const new_alignof =
        if (options.abi_version >= 28)
            @extern(
                *const fn (ctxt: *gcc_jit_context, @"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_context_new_alignof" },
            )
        else
            @compileError("new_alignof is unavailable for ABI version 28");
};

/// A gcc_jit_result encapsulates the result of an in-memory compilation.
pub const gcc_jit_result = opaque {
    extern fn gcc_jit_result_get_code(result: *gcc_jit_result, funcname: [*:0]const u8) ?*anyopaque;
    extern fn gcc_jit_result_get_global(result: *gcc_jit_result, name: [*:0]const u8) ?*anyopaque;
    extern fn gcc_jit_result_release(result: *gcc_jit_result) void;

    /// Locate a given function within the built machine code.
    /// This will need to be cast to a function pointer of the
    /// correct type before it can be called.
    pub const get_code = gcc_jit_result_get_code;
    /// Locate a given global within the built machine code.
    /// It must have been created using GCC_JIT_GLOBAL_EXPORTED.
    /// This is a ptr to the global, so e.g. for an int this is an int *.
    pub const get_global = gcc_jit_result_get_global;
    /// Once we're done with the code, this unloads the built .so file.
    /// This cleans up the result; after calling this, it's no longer
    /// valid to use the result.
    pub const release = gcc_jit_result_release;
};

/// An object created within a context.  Such objects are automatically
/// cleaned up when the context is released.
///
/// The class hierarchy looks like this:
///
///   +- gcc_jit_object
///   +- gcc_jit_location
///   +- gcc_jit_type
///      +- gcc_jit_struct
///      +- gcc_jit_function_type
///      +- gcc_jit_vector_type
///   +- gcc_jit_field
///   +- gcc_jit_function
///   +- gcc_jit_block
///   +- gcc_jit_rvalue
///      +- gcc_jit_lvalue
///   +- gcc_jit_param
///   +- gcc_jit_case
///   +- gcc_jit_extended_asm
pub const gcc_jit_object = opaque {
    extern fn gcc_jit_object_get_context(obj: *gcc_jit_object) ?*gcc_jit_context;
    extern fn gcc_jit_object_get_debug_string(obj: *gcc_jit_object) ?[*:0]const u8;

    /// Which context is "obj" within?
    pub const get_context = gcc_jit_object_get_context;
    /// Get a human-readable description of this object.
    /// The string buffer is created the first time this is called on a given
    /// object, and persists until the object's context is released.
    pub const get_debug_string = gcc_jit_object_get_debug_string;
};

/// Creating source code locations for use by the debugger.
/// Line and column numbers are 1-based.
pub const gcc_jit_location = opaque {
    extern fn gcc_jit_location_as_object(loc: *gcc_jit_location) ?*gcc_jit_object;

    /// Upcasting from location to object.
    pub const as_object = gcc_jit_location_as_object;
};

/// A gcc_jit_type encapsulates a type e.g. "int" or a "struct foo*".
pub const gcc_jit_type = opaque {
    extern fn gcc_jit_type_as_object(@"type": *gcc_jit_type) ?*gcc_jit_object;

    extern fn gcc_jit_type_get_pointer(@"type": *gcc_jit_type) ?*gcc_jit_type;
    extern fn gcc_jit_type_get_const(@"type": *gcc_jit_type) ?*gcc_jit_type;
    extern fn gcc_jit_type_get_volatile(@"type": *gcc_jit_type) ?*gcc_jit_type;

    /// Upcasting from type to object.
    pub const as_object = gcc_jit_type_as_object;

    /// Given type "T", get type "T*".
    pub const get_pointer = gcc_jit_type_get_pointer;
    /// Given type "T", get type "const T".
    pub const get_const = gcc_jit_type_get_const;
    /// Given type "T", get type "volatile T".
    pub const get_volatile = gcc_jit_type_get_volatile;

    /// Given type "T", get type:
    ///
    ///   T __attribute__ ((aligned (ALIGNMENT_IN_BYTES)))
    ///
    /// The alignment must be a power of two.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_7; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_type_get_aligned
    pub const get_aligned =
        if (options.abi_version >= 7)
            @extern(
                *const fn (@"type": *gcc_jit_type, alignment_in_bytes: usize) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_get_aligned" },
            )
        else
            @compileError("get_aligned is unavailable for ABI version 7");

    /// Given type "T", get type:
    ///
    ///   T  __attribute__ ((vector_size (sizeof(T) * num_units))
    ///
    /// T must be integral/floating point; num_units must be a power of two.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_7; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_type_get_aligned
    pub const get_vector =
        if (options.abi_version >= 8)
            @extern(
                *const fn (@"type": *gcc_jit_type, num_units: usize) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_get_vector" },
            )
        else
            @compileError("get_vector is unavailable for ABI version 8");

    /// Get the element type of an array type or NULL if it's not an array.
    pub const dyncast_array =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_dyncast_array" },
            )
        else
            @compileError("dyncast_array is unavailable for ABI version 16");

    /// Return non-zero if the type is a bool.
    pub const is_bool =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) c_int,
                .{ .name = "gcc_jit_type_is_bool" },
            )
        else
            @compileError("is_bool is unavailable for ABI version 16");

    /// Return non-zero if the type is an integral.
    pub const is_integral =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) c_int,
                .{ .name = "gcc_jit_type_is_integral" },
            )
        else
            @compileError("is_integral is unavailable for ABI version 16");

    /// Return the type pointed by the pointer type or NULL if it's not a pointer.
    pub const is_pointer =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_is_pointer" },
            )
        else
            @compileError("is_pointer is unavailable for ABI version 16");

    /// Given a type, return a dynamic cast to a struct type or NULL.
    pub const is_struct =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_struct,
                .{ .name = "gcc_jit_type_is_struct" },
            )
        else
            @compileError("is_struct is unavailable for ABI version 16");

    /// Given a type, return a dynamic cast to a vector type or NULL.
    pub const dyncast_vector =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_vector_type,
                .{ .name = "gcc_jit_type_dyncast_vector" },
            )
        else
            @compileError("dyncast_vector is unavailable for ABI version 16");

    /// Given a type, return the unqualified type, removing "const", "volatile"
    /// and alignment qualifiers.
    pub const unqualified =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_unqualified" },
            )
        else
            @compileError("unqualified is unavailable for ABI version 16");

    /// Return the function type if it is one or NULL.
    pub const dyncast_function_ptr_type =
        if (options.abi_version >= 16)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_function_type,
                .{ .name = "gcc_jit_type_dyncast_function_ptr_type" },
            )
        else
            @compileError("dyncast_function_ptr_type is unavailable for ABI version 16");

    /// Given type "T", get its size.
    /// This API entrypoint was added in LIBGCCJIT_ABI_20; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_SIZED_INTEGERS
    pub const get_size =
        if (options.abi_version >= 20)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) isize,
                .{ .name = "gcc_jit_type_get_size" },
            )
        else
            @compileError("get_size is unavailable for ABI version 20");

    /// Given type "T", get type "restrict T".
    /// This API entrypoint was added in LIBGCCJIT_ABI_25; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_type_get_restrict
    pub const get_restrict =
        if (options.abi_version >= 25)
            @extern(
                *const fn (@"type": *gcc_jit_type) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_type_get_restrict" },
            )
        else
            @compileError("get_restrict is unavailable for ABI version 25");
};

/// A gcc_jit_struct encapsulates a struct type, either one that we have
/// the layout for, or an opaque type.
pub const gcc_jit_struct = opaque {
    extern fn gcc_jit_struct_as_type(struct_type: *gcc_jit_struct) ?*gcc_jit_type;
    extern fn gcc_jit_struct_set_fields(struct_type: *gcc_jit_struct, loc: ?*gcc_jit_location, num_fields: c_int, fields: [*]*gcc_jit_field) void;

    /// Upcast a struct to a type.
    pub const as_type = gcc_jit_struct_as_type;
    /// Populating the fields of a formerly-opaque struct type.
    /// This can only be called once on a given struct type.
    pub const set_fields = gcc_jit_struct_set_fields;

    /// Get a field by index. TODO struct fiels not null
    pub const get_field =
        if (options.abi_version >= 16)
            @extern(
                *const fn (struct_type: *gcc_jit_struct, index: usize) callconv(.c) ?*gcc_jit_field,
                .{ .name = "gcc_jit_struct_get_field" },
            )
        else
            @compileError("get_field is unavailable for ABI version 16");

    /// Get the number of fields.
    pub const get_field_count =
        if (options.abi_version >= 16)
            @extern(
                *const fn (struct_type: *gcc_jit_struct) callconv(.c) usize,
                .{ .name = "gcc_jit_struct_get_field_count" },
            )
        else
            @compileError("get_field_count is unavailable for ABI version 16");
};

/// A gcc_jit_field encapsulates a field within a struct; it is used
/// when creating a struct type (using gcc_jit_context_new_struct_type).
/// Fields cannot be shared between structs.
pub const gcc_jit_field = opaque {
    extern fn gcc_jit_field_as_object(field: *gcc_jit_field) ?*gcc_jit_object;

    /// Upcasting from field to object.
    pub const as_object = gcc_jit_field_as_object;
};

/// A gcc_jit_function encapsulates a function: either one that you're
/// creating yourself, or a reference to one that you're dynamically
/// linking to within the rest of the process.
pub const gcc_jit_function = opaque {
    extern fn gcc_jit_function_as_object(func: *gcc_jit_function) ?*gcc_jit_object;
    extern fn gcc_jit_function_get_param(func: *gcc_jit_function, index: c_int) ?*gcc_jit_param;
    extern fn gcc_jit_function_dump_to_dot(func: *gcc_jit_function, path: [*:0]const u8) void;

    extern fn gcc_jit_function_new_block(func: *gcc_jit_function, name: ?[*:0]const u8) ?*gcc_jit_block;

    extern fn gcc_jit_function_new_local(func: *gcc_jit_function, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_lvalue;

    /// Upcasting from function to object.
    pub const as_object = gcc_jit_function_as_object;
    /// Get a specific param of a function by index. TODO index >= 0
    pub const get_param = gcc_jit_function_get_param;
    /// Emit the function in graphviz format.
    pub const dump_to_dot = gcc_jit_function_dump_to_dot;

    /// Create a block.
    /// The name can be NULL, or you can give it a meaningful name, which
    /// may show up in dumps of the internal representation, and in error
    /// messages.
    pub const new_block = gcc_jit_function_new_block;

    /// TODO func kind should not be IMPORTED
    pub const new_local = gcc_jit_function_new_local;

    /// Get the address of a function as an rvalue, of function pointer
    /// type.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_9; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_function_get_address
    pub const get_address =
        if (options.abi_version >= 9)
            @extern(
                *const fn (@"fn": *gcc_jit_function, loc: ?*gcc_jit_location) callconv(.c) ?*gcc_jit_rvalue,
                .{ .name = "gcc_jit_function_get_address" },
            )
        else
            @compileError("get_address is unavailable for ABI version 9");

    /// Get the return type of a function.
    pub const get_return_type =
        if (options.abi_version >= 16)
            @extern(
                *const fn (func: *gcc_jit_function) callconv(.c) ?*gcc_jit_type,
                .{ .name = "gcc_jit_function_get_return_type" },
            )
        else
            @compileError("get_return_type is unavailable for ABI version 16");

    /// Get the number of params of a function.
    pub const get_param_count =
        if (options.abi_version >= 16)
            @extern(
                *const fn (func: *gcc_jit_function) callconv(.c) usize,
                .{ .name = "gcc_jit_function_get_param_count" },
            )
        else
            @compileError("get_param_count is unavailable for ABI version 16");

    /// Add an attribute `attribute` to a function `func`.
    ///
    /// This is equivalent to the following code:
    ///
    /// ```c
    /// __attribute__((always_inline))
    /// ```
    ///
    /// This API entrypoint was added in `LIBGCCJIT_ABI_26`; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ATTRIBUTES
    pub const add_attribute =
        if (options.abi_version >= 26)
            @extern(
                *const fn (func: *gcc_jit_function, attribute: gcc_jit_fn_attribute.Type) callconv(.c) void,
                .{ .name = "gcc_jit_function_add_attribute" },
            )
        else
            @compileError("add_attribute is unavailable for ABI version 26");

    /// Add a string attribute `attribute` with value `value` to a function `func`.
    ///
    /// This is equivalent to the following code:
    ///
    /// ```c
    /// __attribute__ ((alias ("xxx")))
    /// ```
    ///
    /// This API entrypoint was added in `LIBGCCJIT_ABI_26`; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ATTRIBUTES
    pub const add_string_attribute =
        if (options.abi_version >= 26)
            @extern(
                *const fn (func: *gcc_jit_function, attribute: gcc_jit_fn_attribute.Type, value: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_function_add_string_attribute" },
            )
        else
            @compileError("add_string_attribute is unavailable for ABI version 26");

    /// Add an attribute `attribute` with `length` integer values `value` to a
    /// function `func`. The integer values must be the same as you would write
    /// them in a C code.
    ///
    /// This is equivalent to the following code:
    ///
    /// ```c
    /// __attribute__ ((nonnull (1, 2)))
    /// ```
    ///
    /// This API entrypoint was added in `LIBGCCJIT_ABI_26`; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ATTRIBUTES
    pub const add_integer_array_attribute =
        if (options.abi_version >= 26)
            @extern(
                *const fn (func: *gcc_jit_function, attribute: gcc_jit_fn_attribute.Type, value: [*]const c_int, length: usize) callconv(.c) void,
                .{ .name = "gcc_jit_function_add_integer_array_attribute" },
            )
        else
            @compileError("add_integer_array_attribute is unavailable for ABI version 26");
};

/// A gcc_jit_block encapsulates a "basic block" of statements within a
/// function (i.e. with one entry point and one exit point).
///
/// Every block within a function must be terminated with a conditional,
/// a branch, or a return.
///
/// The blocks within a function form a directed graph.
///
/// The entrypoint to the function is the first block created within
/// it.
///
/// All of the blocks in a function must be reachable via some path from
/// the first block.
///
/// It's OK to have more than one "return" from a function (i.e. multiple
/// blocks that terminate by returning).
pub const gcc_jit_block = opaque {
    extern fn gcc_jit_block_as_object(block: *gcc_jit_block) ?*gcc_jit_object;
    extern fn gcc_jit_block_get_function(block: *gcc_jit_block) ?*gcc_jit_function;

    extern fn gcc_jit_block_add_eval(block: *gcc_jit_block, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue) void;
    extern fn gcc_jit_block_add_assignment(block: *gcc_jit_block, loc: ?*gcc_jit_location, lvalue: *gcc_jit_lvalue, rvalue: *gcc_jit_rvalue) void;
    extern fn gcc_jit_block_add_assignment_op(block: *gcc_jit_block, loc: ?*gcc_jit_location, lvalue: *gcc_jit_lvalue, op: gcc_jit_binary_op.Type, rvalue: *gcc_jit_rvalue) void;
    extern fn gcc_jit_block_add_comment(block: *gcc_jit_block, loc: ?*gcc_jit_location, text: [*:0]const u8) void;
    extern fn gcc_jit_block_end_with_conditional(block: *gcc_jit_block, loc: ?*gcc_jit_location, boolval: *gcc_jit_rvalue, on_true: *gcc_jit_block, on_false: *gcc_jit_block) void;
    extern fn gcc_jit_block_end_with_jump(block: *gcc_jit_block, loc: ?*gcc_jit_location, target: *gcc_jit_block) void;
    extern fn gcc_jit_block_end_with_return(block: *gcc_jit_block, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue) void;
    extern fn gcc_jit_block_end_with_void_return(block: *gcc_jit_block, loc: ?*gcc_jit_location) void;

    /// Upcasting from block to object.
    pub const as_object = gcc_jit_block_as_object;
    /// Which function is this block within?
    pub const get_function = gcc_jit_block_get_function;

    /// Add evaluation of an rvalue, discarding the result
    /// (e.g. a function call that "returns" void).
    ///
    /// This is equivalent to this C code:
    ///
    ///   (void)expression;
    pub const add_eval = gcc_jit_block_add_eval;
    /// Add evaluation of an rvalue, assigning the result to the given
    /// lvalue.
    ///
    /// This is roughly equivalent to this C code:
    ///
    ///   lvalue = rvalue;
    pub const add_assignment = gcc_jit_block_add_assignment;
    /// Add evaluation of an rvalue, using the result to modify an
    /// lvalue.
    ///
    /// This is analogous to "+=" and friends:
    ///
    ///   lvalue += rvalue;
    ///   lvalue *= rvalue;
    ///   lvalue /= rvalue;
    /// etc
    pub const add_assignment_op = gcc_jit_block_add_assignment_op;
    /// Add a no-op textual comment to the internal representation of the
    /// code.  It will be optimized away, but will be visible in the dumps
    /// seen via
    ///   GCC_JIT_BOOL_OPTION_DUMP_INITIAL_TREE
    /// and
    ///   GCC_JIT_BOOL_OPTION_DUMP_INITIAL_GIMPLE,
    /// and thus may be of use when debugging how your project's internal
    /// representation gets converted to the libgccjit IR.
    pub const add_comment = gcc_jit_block_add_comment;
    /// Terminate a block by adding evaluation of an rvalue, branching on the
    /// result to the appropriate successor block.
    ///
    /// This is roughly equivalent to this C code:
    ///
    ///   if (boolval)
    ///     goto on_true;
    ///   else
    ///     goto on_false;
    ///
    /// block, boolval, on_true, and on_false must be non-NULL.
    pub const end_with_conditional = gcc_jit_block_end_with_conditional;
    /// Terminate a block by adding a jump to the given target block.
    ///
    /// This is roughly equivalent to this C code:
    ///
    ///    goto target;
    /// TODO should be in same function
    pub const end_with_jump = gcc_jit_block_end_with_jump;
    /// Terminate a block by adding evaluation of an rvalue, returning the value.
    ///
    /// This is roughly equivalent to this C code:
    ///
    ///    return expression;
    pub const end_with_return = gcc_jit_block_end_with_return;
    /// Terminate a block by adding a valueless return, for use within a function
    /// with "void" return type.
    ///
    /// This is equivalent to this C code:
    ///
    ///    return;
    pub const end_with_void_return = gcc_jit_block_end_with_void_return;

    /// Terminate a block by adding evalation of an rvalue, then performing
    /// a multiway branch.
    ///
    ///  This is roughly equivalent to this C code:
    ///
    ///   switch (expr)
    ///     {
    ///     default:
    ///   goto default_block;
    ///
    ///     case C0.min_value ... C0.max_value:
    ///   goto C0.dest_block;
    ///
    ///     case C1.min_value ... C1.max_value:
    ///   goto C1.dest_block;
    ///
    ///     ...etc...
    ///
    ///     case C[N - 1].min_value ... C[N - 1].max_value:
    ///   goto C[N - 1].dest_block;
    ///   }
    ///
    /// block, expr, default_block and cases must all be non-NULL.
    ///
    /// expr must be of the same integer type as all of the min_value
    /// and max_value within the cases.
    ///
    /// num_cases must be >= 0.
    ///
    /// The ranges of the cases must not overlap (or have duplicate
    /// values).
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_3; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_SWITCH_STATEMENTS
    pub const end_with_switch =
        if (options.abi_version >= 3)
            @extern(
                *const fn (block: *gcc_jit_block, loc: ?*gcc_jit_location, expr: *gcc_jit_rvalue, default_block: *gcc_jit_block, num_cases: c_int, cases: [*]*gcc_jit_case) callconv(.c) void,
                .{ .name = "gcc_jit_block_end_with_switch" },
            )
        else
            @compileError("end_with_switch is unavailable for ABI version 3");

    /// Create a gcc_jit_extended_asm for an extended asm statement
    /// with no control flow (i.e. without the goto qualifier).
    ///
    /// The asm_template parameter  corresponds to the AssemblerTemplate
    /// within C's extended asm syntax.  It must be non-NULL.
    pub const add_extended_asm =
        if (options.abi_version >= 15)
            @extern(
                *const fn (block: *gcc_jit_block, loc: ?*gcc_jit_location, asm_template: [*:0]const u8) callconv(.c) ?*gcc_jit_extended_asm,
                .{ .name = "gcc_jit_block_add_extended_asm" },
            )
        else
            @compileError("add_extended_asm is unavailable for ABI version 15");

    /// Create a gcc_jit_extended_asm for an extended asm statement
    /// that may perform jumps, and use it to terminate the given block.
    /// This is equivalent to the "goto" qualifier in C's extended asm
    /// syntax.
    /// TODO num_goto_blocks >= 0
    pub const end_with_extended_asm_goto =
        if (options.abi_version >= 15)
            @extern(
                *const fn (block: *gcc_jit_block, loc: ?*gcc_jit_location, asm_template: [*:0]const u8, num_goto_blocks: c_int, goto_blocks: [*]*gcc_jit_block, fallthrough_block: ?*gcc_jit_block) callconv(.c) ?*gcc_jit_extended_asm,
                .{ .name = "gcc_jit_block_end_with_extended_asm_goto" },
            )
        else
            @compileError("end_with_extended_asm_goto is unavailable for ABI version 15");
};

/// A gcc_jit_rvalue is an expression within your code, with some type.
pub const gcc_jit_rvalue = opaque {
    extern fn gcc_jit_rvalue_as_object(rvalue: *gcc_jit_rvalue) ?*gcc_jit_object;
    extern fn gcc_jit_rvalue_get_type(rvalue: *gcc_jit_rvalue) ?*gcc_jit_type;

    extern fn gcc_jit_rvalue_access_field(struct_or_union: *gcc_jit_rvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_rvalue;
    extern fn gcc_jit_rvalue_dereference_field(ptr: *gcc_jit_rvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_lvalue;
    extern fn gcc_jit_rvalue_dereference(rvalue: *gcc_jit_rvalue, loc: ?*gcc_jit_location) ?*gcc_jit_lvalue;

    /// TODO
    pub const as_object = gcc_jit_rvalue_as_object;
    /// TODO
    pub const get_type = gcc_jit_rvalue_get_type;

    /// Accessing a field of an rvalue of struct type, analogous to:
    ///    (EXPR).field
    /// in C.
    pub const access_field = gcc_jit_rvalue_access_field;
    /// Accessing a field of an rvalue of pointer type, analogous to:
    ///    (EXPR)->field
    /// in C, itself equivalent to (*EXPR).FIELD
    pub const dereference_field = gcc_jit_rvalue_dereference_field;
    /// Dereferencing a pointer; analogous to:
    ///   *(EXPR)
    pub const dereference = gcc_jit_rvalue_dereference;

    /// Mark/clear a call as needing tail-call optimization.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_6; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_rvalue_set_bool_require_tail_call
    pub const set_bool_require_tail_call =
        if (options.abi_version >= 6)
            @extern(
                *const fn (call: *gcc_jit_rvalue, require_tail_call: c_int) callconv(.c) void,
                .{ .name = "gcc_jit_rvalue_set_bool_require_tail_call" },
            )
        else
            @compileError("set_bool_require_tail_call is unavailable for ABI version 6");
};

/// A gcc_jit_lvalue is a storage location within your code (e.g. a
/// variable, a parameter, etc).  It is also a gcc_jit_rvalue; use
/// gcc_jit_lvalue_as_rvalue to cast.
pub const gcc_jit_lvalue = opaque {
    extern fn gcc_jit_lvalue_as_object(lvalue: *gcc_jit_lvalue) ?*gcc_jit_object;
    extern fn gcc_jit_lvalue_as_rvalue(lvalue: *gcc_jit_lvalue) ?*gcc_jit_rvalue;

    extern fn gcc_jit_lvalue_access_field(struct_or_union: *gcc_jit_lvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_lvalue;

    extern fn gcc_jit_lvalue_get_address(lvalue: *gcc_jit_lvalue, loc: ?*gcc_jit_location) ?*gcc_jit_rvalue;

    /// TODO
    pub const as_object = gcc_jit_lvalue_as_object;
    /// TODO
    pub const as_rvalue = gcc_jit_lvalue_as_rvalue;

    /// Accessing a field of an lvalue of struct type, analogous to:
    ///     (EXPR).field = ...
    /// in C.
    pub const access_field = gcc_jit_lvalue_access_field;

    /// Taking the address of an lvalue; analogous to:
    ///   &(EXPR)
    /// in C.
    pub const get_address = gcc_jit_lvalue_get_address;

    /// Set the thread-local storage model of a global variable
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_17; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_lvalue_set_tls_model
    /// TODO lvalue should be global
    pub const set_tls_model =
        if (options.abi_version >= 17)
            @extern(
                *const fn (lvalue: *gcc_jit_lvalue, model: gcc_jit_tls_model.Type) callconv(.c) void,
                .{ .name = "gcc_jit_lvalue_set_tls_model" },
            )
        else
            @compileError("set_tls_model is unavailable for ABI version 17");

    /// Set the link section of a global variable; analogous to:
    ///   __attribute__((section(".section_name")))
    /// in C.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_18; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_lvalue_set_link_section
    /// TODO lvalue should be global? no checks in libgccjit.cc
    pub const set_link_section =
        if (options.abi_version >= 18)
            @extern(
                *const fn (lvalue: ?*gcc_jit_lvalue, section_name: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_lvalue_set_link_section" },
            )
        else
            @compileError("set_link_section is unavailable for ABI version 18");

    /// Make this variable a register variable and set its register name.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_22; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_gcc_jit_lvalue_set_register_name
    pub const set_register_name =
        if (options.abi_version >= 22)
            @extern(
                *const fn (lvalue: *gcc_jit_lvalue, reg_name: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_lvalue_set_register_name" },
            )
        else
            @compileError("set_register_name is unavailable for ABI version 22");

    /// Set the alignment of a variable.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_24; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ALIGNMENT
    /// TODO bytes should be power of 2
    pub const set_alignment =
        if (options.abi_version >= 24)
            @extern(
                *const fn (lvalue: *gcc_jit_lvalue, bytes: c_uint) callconv(.c) void,
                .{ .name = "gcc_jit_lvalue_set_alignment" },
            )
        else
            @compileError("set_alignment is unavailable for ABI version 24");

    /// Get the alignment of a variable.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_24; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ALIGNMENT
    pub const get_alignment =
        if (options.abi_version >= 24)
            @extern(
                *const fn (lvalue: *gcc_jit_lvalue) callconv(.c) c_uint,
                .{ .name = "gcc_jit_lvalue_get_alignment" },
            )
        else
            @compileError("get_alignment is unavailable for ABI version 24");

    /// Add an attribute `attribute` with value `value` to a variable `variable`.
    ///
    /// This API entrypoint was added in `LIBGCCJIT_ABI_26`; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_ATTRIBUTES
    pub const add_string_attribute =
        if (options.abi_version >= 26)
            @extern(
                *const fn (variable: *gcc_jit_lvalue, attribute: gcc_jit_variable_attribute.Type, value: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_lvalue_add_string_attribute" },
            )
        else
            @compileError("add_string_attribute is unavailable for ABI version 26");
};

/// A gcc_jit_param is a function parameter, used when creating a
/// gcc_jit_function.  It is also a gcc_jit_lvalue (and thus also an
/// rvalue); use gcc_jit_param_as_lvalue to convert.
pub const gcc_jit_param = opaque {
    extern fn gcc_jit_param_as_object(param: *gcc_jit_param) ?*gcc_jit_object;
    extern fn gcc_jit_param_as_lvalue(param: *gcc_jit_param) ?*gcc_jit_lvalue;
    extern fn gcc_jit_param_as_rvalue(param: *gcc_jit_param) ?*gcc_jit_rvalue;

    /// Upcasting from param to object.
    pub const as_object = gcc_jit_param_as_object;
    /// Upcasting from param to lvalue.
    pub const as_lvalue = gcc_jit_param_as_lvalue;
    /// Upcasting from param to rvalue.
    pub const as_rvalue = gcc_jit_param_as_rvalue;
};

/// Options taking string values.
pub const gcc_jit_str_option = struct {
    pub const Type = c_uint;

    /// The name of the program, for use as a prefix when printing error
    /// messages to stderr.  If NULL, or default, "libgccjit.so" is used.
    pub const PROGNAME: Type = 0;

    /// TODO
    pub const NUM_OPTIONS: Type = 1;
};

/// Options taking int values.
pub const gcc_jit_int_option = struct {
    pub const Type = c_uint;

    /// How much to optimize the code.
    /// Valid values are 0-3, corresponding to GCC's command-line options
    /// -O0 through -O3.
    ///
    /// The default value is 0 (unoptimized).
    pub const OPTIMIZATION_LEVEL: Type = 0;

    /// TODO
    pub const NUM_OPTIONS: Type = 1;
};

/// Options taking boolean values.
/// These all default to "false".
pub const gcc_jit_bool_option = struct {
    pub const Type = c_uint;

    /// If true, gcc_jit_context_compile will attempt to do the right
    /// thing so that if you attach a debugger to the process, it will
    /// be able to inspect variables and step through your code.
    ///
    /// Note that you can't step through code unless you set up source
    /// location information for the code (by creating and passing in
    /// gcc_jit_location instances).
    pub const DEBUGINFO: Type = 0;
    /// If true, gcc_jit_context_compile will dump its initial "tree"
    /// representation of your code to stderr (before any
    /// optimizations).
    pub const DUMP_INITIAL_TREE: Type = 1;
    /// If true, gcc_jit_context_compile will dump the "gimple"
    /// representation of your code to stderr, before any optimizations
    /// are performed.  The dump resembles C code.
    pub const DUMP_INITIAL_GIMPLE: Type = 2;
    /// If true, gcc_jit_context_compile will dump the final
    /// generated code to stderr, in the form of assembly language.
    pub const DUMP_GENERATED_CODE: Type = 3;
    /// If true, gcc_jit_context_compile will print information to stderr
    /// on the actions it is performing, followed by a profile showing
    /// the time taken and memory usage of each phase.
    pub const DUMP_SUMMARY: Type = 4;
    /// If true, gcc_jit_context_compile will dump copious
    /// amount of information on what it's doing to various
    /// files within a temporary directory.  Use
    /// GCC_JIT_BOOL_OPTION_KEEP_INTERMEDIATES (see below) to
    /// see the results.  The files are intended to be human-readable,
    /// but the exact files and their formats are subject to change.
    pub const DUMP_EVERYTHING: Type = 5;
    /// If true, libgccjit will aggressively run its garbage collector, to
    /// shake out bugs (greatly slowing down the compile).  This is likely
    /// to only be of interest to developers *of* the library.  It is
    /// used when running the selftest suite.
    pub const SELFCHECK_GC: Type = 6;
    /// If true, gcc_jit_context_release will not clean up
    /// intermediate files written to the filesystem, and will display
    /// their location on stderr.
    pub const KEEP_INTERMEDIATES: Type = 7;

    /// TODO
    pub const NUM_OPTIONS: Type = 8;
};

/// Kinds of ahead-of-time compilation, for use with
/// gcc_jit_context_compile_to_file.
pub const gcc_jit_output_kind = struct {
    pub const Type = c_uint;

    /// Compile the context to an assembler file.
    pub const ASSEMBLER: Type = 0;
    /// Compile the context to an object file.
    pub const OBJECT_FILE: Type = 1;
    /// Compile the context to a dynamic library.
    pub const DYNAMIC_LIBRARY: Type = 2;
    /// Compile the context to an executable.
    pub const EXECUTABLE: Type = 3;
};

/// Access to specific types.
pub const gcc_jit_types = struct {
    pub const Type = c_uint;

    /// C's "void" type.
    pub const VOID: Type = 0;
    /// "void *".
    pub const VOID_PTR: Type = 1;

    /// C++'s bool type; also C99's "_Bool" type, aka "bool" if using
    /// stdbool.h.
    pub const BOOL: Type = 2;

    /// C's "char" (of some signedness).
    pub const CHAR: Type = 3;
    /// C's "signed char".
    pub const SIGNED_CHAR: Type = 4;
    /// C's "unsigned char".
    pub const UNSIGNED_CHAR: Type = 5;

    /// C's "signed short".
    pub const SHORT: Type = 6;
    /// C's "unsigned short".
    pub const UNSIGNED_SHORT: Type = 7;

    /// C's "signed int".
    pub const INT: Type = 8;
    /// C's "unsigned int".
    pub const UNSIGNED_INT: Type = 9;

    /// C's "signed long".
    pub const LONG: Type = 10;
    /// C's "unsigned long".
    pub const UNSIGNED_LONG: Type = 11;
    /// C99's "signed long long".
    pub const LONG_LONG: Type = 12;
    /// C99's "unsigned long long".
    pub const UNSIGNED_LONG_LONG: Type = 13;

    /// TODO
    pub const FLOAT: Type = 14;
    /// TODO
    pub const DOUBLE: Type = 15;
    /// TODO
    pub const LONG_DOUBLE: Type = 16;

    /// C type: (const char *).
    pub const CONST_CHAR_PTR: Type = 17;

    /// The C "size_t" type.
    pub const SIZE_T: Type = 18;
    /// C type: (FILE *)
    pub const FILE_PTR: Type = 19;

    /// TODO
    pub const COMPLEX_FLOAT: Type = 20;
    /// TODO
    pub const COMPLEX_DOUBLE: Type = 21;
    /// TODO
    pub const COMPLEX_LONG_DOUBLE: Type = 22;

    /// TODO
    pub const UINT8_T: Type = if (options.abi_version >= 20) 23 else @compileError("UINT8_T is unavailable for ABI version 20");
    /// TODO
    pub const UINT16_T: Type = if (options.abi_version >= 20) 24 else @compileError("UINT16_T is unavailable for ABI version 20");
    /// TODO
    pub const UINT32_T: Type = if (options.abi_version >= 20) 25 else @compileError("UINT32_T is unavailable for ABI version 20");
    /// TODO
    pub const UINT64_T: Type = if (options.abi_version >= 20) 26 else @compileError("UINT64_T is unavailable for ABI version 20");
    /// TODO
    pub const UINT128_T: Type = if (options.abi_version >= 20) 27 else @compileError("UINT128_T is unavailable for ABI version 20");

    /// TODO
    pub const INT8_T: Type = if (options.abi_version >= 20) 28 else @compileError("INT8_T is unavailable for ABI version 20");
    /// TODO
    pub const INT16_T: Type = if (options.abi_version >= 20) 29 else @compileError("INT16_T is unavailable for ABI version 20");
    /// TODO
    pub const INT32_T: Type = if (options.abi_version >= 20) 30 else @compileError("INT32_T is unavailable for ABI version 20");
    /// TODO
    pub const INT64_T: Type = if (options.abi_version >= 20) 31 else @compileError("INT64_T is unavailable for ABI version 20");
    /// TODO
    pub const INT128_T: Type = if (options.abi_version >= 20) 32 else @compileError("INT128_T is unavailable for ABI version 20");
};

/// Kinds of function.
pub const gcc_jit_function_kind = struct {
    pub const Type = c_uint;

    /// Function is defined by the client code and visible
    /// by name outside of the JIT.
    pub const EXPORTED: Type = 0;
    /// Function is defined by the client code, but is invisible
    /// outside of the JIT.  Analogous to a "static" function.
    pub const INTERNAL: Type = 1;
    /// Function is not defined by the client code; we're merely
    /// referring to it.  Analogous to using an "extern" function from a
    /// header file.
    pub const IMPORTED: Type = 2;
    /// Function is only ever inlined into other functions, and is
    /// invisible outside of the JIT.
    ///
    /// Analogous to prefixing with "inline" and adding
    /// __attribute__((always_inline)).
    ///
    /// Inlining will only occur when the optimization level is
    /// above 0; when optimization is off, this is essentially the
    /// same as GCC_JIT_FUNCTION_INTERNAL.
    pub const ALWAYS_INLINE: Type = 3;
};

/// Thread local storage model.
pub const gcc_jit_tls_model = struct {
    pub const Type = c_uint;

    /// TODO
    pub const NONE: Type = 0;
    /// TODO
    pub const GLOBAL_DYNAMIC: Type = 1;
    /// TODO
    pub const LOCAL_DYNAMIC: Type = 2;
    /// TODO
    pub const INITIAL_EXEC: Type = 3;
    /// TODO
    pub const LOCAL_EXEC: Type = 4;
};

/// TODO
pub const gcc_jit_global_kind = struct {
    pub const Type = c_uint;

    /// Global is defined by the client code and visible
    /// by name outside of this JIT context via gcc_jit_result_get_global.
    pub const EXPORTED: Type = 0;
    /// Global is defined by the client code, but is invisible
    /// outside of this JIT context.  Analogous to a "static" global.
    pub const INTERNAL: Type = 1;
    /// Global is not defined by the client code; we're merely
    /// referring to it.  Analogous to using an "extern" global from a
    /// header file.
    pub const IMPORTED: Type = 2;
};

/// TODO
pub const gcc_jit_unary_op = struct {
    pub const Type = c_uint;

    /// Negate an arithmetic value; analogous to:
    ///   -(EXPR)
    /// in C.
    pub const MINUS: Type = 0;
    /// Bitwise negation of an integer value (one's complement); analogous
    /// to:
    ///   ~(EXPR)
    /// in C.
    pub const BITWISE_NEGATE: Type = 1;
    /// Logical negation of an arithmetic or pointer value; analogous to:
    ///   !(EXPR)
    /// in C.
    pub const LOGICAL_NEGATE: Type = 2;
    /// Absolute value of an arithmetic expression; analogous to:
    ///   abs (EXPR)
    /// in C.
    pub const ABS: Type = 3;
};

/// TODO
pub const gcc_jit_binary_op = struct {
    pub const Type = c_uint;

    /// Addition of arithmetic values; analogous to:
    ///   (EXPR_A) + (EXPR_B)
    /// in C.
    /// For pointer addition, use gcc_jit_context_new_array_access.
    pub const PLUS: Type = 0;
    /// Subtraction of arithmetic values; analogous to:
    ///   (EXPR_A) - (EXPR_B)
    /// in C.
    pub const MINUS: Type = 1;
    /// Multiplication of a pair of arithmetic values; analogous to:
    ///   (EXPR_A) * (EXPR_B)
    /// in C.
    pub const MULT: Type = 2;
    /// Quotient of division of arithmetic values; analogous to:
    ///   (EXPR_A) / (EXPR_B)
    /// in C.
    /// The result type affects the kind of division: if the result type is
    /// integer-based, then the result is truncated towards zero, whereas
    /// a floating-point result type indicates floating-point division.
    pub const DIVIDE: Type = 3;
    /// Remainder of division of arithmetic values; analogous to:
    ///   (EXPR_A) % (EXPR_B)
    /// in C.
    pub const MODULO: Type = 4;
    /// Bitwise AND; analogous to:
    ///   (EXPR_A) & (EXPR_B)
    /// in C.
    pub const BITWISE_AND: Type = 5;
    /// Bitwise exclusive OR; analogous to:
    ///   (EXPR_A) ^ (EXPR_B)
    /// in C.
    pub const BITWISE_XOR: Type = 6;
    /// Bitwise inclusive OR; analogous to:
    ///   (EXPR_A) | (EXPR_B)
    /// in C.
    pub const BITWISE_OR: Type = 7;
    /// Logical AND; analogous to:
    ///   (EXPR_A) && (EXPR_B)
    /// in C.
    pub const LOGICAL_AND: Type = 8;
    /// Logical AND; analogous to:
    ///   (EXPR_A) && (EXPR_B)
    /// in C.
    pub const LOGICAL_OR: Type = 9;
    /// Left shift; analogous to:
    ///   (EXPR_A) << (EXPR_B)
    /// in C.
    pub const LSHIFT: Type = 10;
    /// Right shift; analogous to:
    ///   (EXPR_A) >> (EXPR_B)
    /// in C.
    pub const RSHIFT: Type = 11;
};

/// (Comparisons are treated as separate from "binary_op" to save
/// you having to specify the result_type).
pub const gcc_jit_comparison = struct {
    pub const Type = c_uint;

    /// (EXPR_A) == (EXPR_B).
    pub const EQ: Type = 0;
    /// (EXPR_A) != (EXPR_B).
    pub const NE: Type = 1;
    /// (EXPR_A) < (EXPR_B).
    pub const LT: Type = 2;
    /// (EXPR_A) <=(EXPR_B).
    pub const LE: Type = 3;
    /// (EXPR_A) > (EXPR_B).
    pub const GT: Type = 4;
    /// (EXPR_A) >= (EXPR_B).
    pub const GE: Type = 5;
};

/// A gcc_jit_case is for use when building multiway branches via
/// gcc_jit_block_end_with_switch and represents a range of integer
/// values (or an individual integer value) together with an associated
/// destination block.
pub const gcc_jit_case = if (options.abi_version >= 3) opaque {
    extern fn gcc_jit_case_as_object(case_: *gcc_jit_case) ?*gcc_jit_object;

    /// Upcasting from case to object.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_3; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_SWITCH_STATEMENTS
    pub const as_object = gcc_jit_case_as_object;
} else opaque {};

pub const gcc_jit_timer = if (options.abi_version >= 4) opaque {
    extern fn gcc_jit_timer_new() ?*gcc_jit_timer;
    extern fn gcc_jit_timer_release(timer: *gcc_jit_timer) void;
    extern fn gcc_jit_timer_push(timer: *gcc_jit_timer, item_name: [*:0]const u8) void;
    extern fn gcc_jit_timer_pop(timer: *gcc_jit_timer, item_name: ?[*:0]const u8) void;
    extern fn gcc_jit_timer_print(timer: *gcc_jit_timer, f_out: *std.c.FILE) void;

    /// Create a gcc_jit_timer instance, and start timing.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const new =
        if (options.abi_version >= 4)
            @extern(
                *const fn () callconv(.c) ?*gcc_jit_timer,
                .{ .name = "gcc_jit_timer_new" },
            )
        else
            @compileError("new is unavailable for ABI version 4");

    /// Release a gcc_jit_timer instance.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const release =
        if (options.abi_version >= 4)
            @extern(
                *const fn (timer: *gcc_jit_timer) callconv(.c) void,
                .{ .name = "gcc_jit_timer_release" },
            )
        else
            @compileError("release is unavailable for ABI version 4");

    /// Push the given item onto the timing stack.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const push =
        if (options.abi_version >= 4)
            @extern(
                *const fn (timer: *gcc_jit_timer, item_name: [*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_timer_push" },
            )
        else
            @compileError("push is unavailable for ABI version 4");

    /// Pop the top item from the timing stack.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const pop =
        if (options.abi_version >= 4)
            @extern(
                *const fn (timer: *gcc_jit_timer, item_name: ?[*:0]const u8) callconv(.c) void,
                .{ .name = "gcc_jit_timer_pop" },
            )
        else
            @compileError("pop is unavailable for ABI version 4");

    /// Print timing information to the given stream about activity since
    /// the timer was started.
    ///
    /// This API entrypoint was added in LIBGCCJIT_ABI_4; you can test for its
    /// presence using
    ///   #ifdef LIBGCCJIT_HAVE_TIMING_API
    pub const print =
        if (options.abi_version >= 4)
            @extern(
                *const fn (timer: *gcc_jit_timer, f_out: *std.c.FILE) callconv(.c) void,
                .{ .name = "gcc_jit_timer_print" },
            )
        else
            @compileError("print is unavailable for ABI version 4");
} else opaque {};

// ABI version 13
pub const version_major =
    if (options.abi_version >= 13)
        @extern(
            *const fn () callconv(.c) c_int,
            .{ .name = "gcc_jit_version_major" },
        )
    else
        @compileError("version_major is unavailable for ABI version 13");

pub const version_minor =
    if (options.abi_version >= 13)
        @extern(
            *const fn () callconv(.c) c_int,
            .{ .name = "gcc_jit_version_minor" },
        )
    else
        @compileError("version_minor is unavailable for ABI version 13");

pub const version_patchlevel =
    if (options.abi_version >= 13)
        @extern(
            *const fn () callconv(.c) c_int,
            .{ .name = "gcc_jit_version_patchlevel" },
        )
    else
        @compileError("version_patchlevel is unavailable for ABI version 13");

/// Set an initial value for a global, which must be an array of
/// integral type.  Return the global itself.
///
/// This API entrypoint was added in LIBGCCJIT_ABI_14; you can test for its
/// presence using
///   #ifdef LIBGCCJIT_HAVE_gcc_jit_global_set_initializer
/// TODO global should be global
pub const global_set_initializer =
    if (options.abi_version >= 14)
        @extern(
            *const fn (global: *gcc_jit_lvalue, blob: *const anyopaque, num_bytes: usize) callconv(.c) ?*gcc_jit_lvalue,
            .{ .name = "gcc_jit_global_set_initializer" },
        )
    else
        @compileError("global_set_initializer is unavailable for ABI version 14");

/// A gcc_jit_extended_asm represents an assembly language statement,
/// analogous to an extended "asm" statement in GCC's C front-end: a series
/// of low-level instructions inside a function that convert inputs to
/// outputs.
pub const gcc_jit_extended_asm = if (options.abi_version >= 15) opaque {
    extern fn gcc_jit_extended_asm_as_object(ext_asm: *gcc_jit_extended_asm) ?*gcc_jit_object;
    extern fn gcc_jit_extended_asm_set_volatile_flag(ext_asm: *gcc_jit_extended_asm, flag: c_int) void;
    extern fn gcc_jit_extended_asm_set_inline_flag(ext_asm: *gcc_jit_extended_asm, flag: c_int) void;
    extern fn gcc_jit_extended_asm_add_output_operand(ext_asm: *gcc_jit_extended_asm, asm_symbolic_name: ?[*:0]const u8, constraint: [*:0]const u8, dest: *gcc_jit_lvalue) void;
    extern fn gcc_jit_extended_asm_add_input_operand(ext_asm: *gcc_jit_extended_asm, asm_symbolic_name: ?[*:0]const u8, constraint: [*:0]const u8, src: *gcc_jit_rvalue) void;
    extern fn gcc_jit_extended_asm_add_clobber(ext_asm: *gcc_jit_extended_asm, victim: [*:0]const u8) void;

    /// Upcasting from extended asm to object.
    pub const as_object = gcc_jit_extended_asm_as_object;
    /// Set whether the gcc_jit_extended_asm has side-effects, equivalent to
    /// the "volatile" qualifier in C's extended asm syntax.
    pub const set_volatile_flag = gcc_jit_extended_asm_set_volatile_flag;
    /// Set the equivalent of the "inline" qualifier in C's extended asm
    /// syntax.
    pub const set_inline_flag = gcc_jit_extended_asm_set_inline_flag;
    /// Add an output operand to the extended asm statement.
    /// "asm_symbolic_name" can be NULL.
    /// "constraint" and "dest" must be non-NULL.
    /// This function can't be called on an "asm goto" as such instructions
    /// can't have outputs
    pub const add_output_operand = gcc_jit_extended_asm_add_output_operand;
    /// Add an input operand to the extended asm statement.
    /// "asm_symbolic_name" can be NULL.
    /// "constraint" and "src" must be non-NULL.
    pub const add_input_operand = gcc_jit_extended_asm_add_input_operand;
    /// Add "victim" to the list of registers clobbered by the extended
    /// asm statement.  It must be non-NULL.
    pub const add_clobber = gcc_jit_extended_asm_add_clobber;
} else opaque {};

/// A gcc_jit_function_type encapsulates a function type.
pub const gcc_jit_function_type = if (options.abi_version >= 16) opaque {
    extern fn gcc_jit_function_type_get_return_type(function_type: *gcc_jit_function_type) ?*gcc_jit_type;
    extern fn gcc_jit_function_type_get_param_count(function_type: *gcc_jit_function_type) usize;
    extern fn gcc_jit_function_type_get_param_type(function_type: *gcc_jit_function_type, index: usize) ?*gcc_jit_type;

    /// Given a function type, return its return type.
    pub const get_return_type = gcc_jit_function_type_get_return_type;
    /// Given a function type, return its number of parameters.
    pub const get_param_count = gcc_jit_function_type_get_param_count;
    /// Given a function type, return the type of the specified parameter.
    pub const get_param_type = gcc_jit_function_type_get_param_type;
} else opaque {};

/// A gcc_jit_vector_type encapsulates a vector type.
pub const gcc_jit_vector_type = if (options.abi_version >= 16) opaque {
    extern fn gcc_jit_vector_type_get_num_units(vector_type: *gcc_jit_vector_type) usize;
    extern fn gcc_jit_vector_type_get_element_type(vector_type: *gcc_jit_vector_type) ?*gcc_jit_type;

    /// Given a vector type, return the number of units it contains.
    pub const get_num_units = gcc_jit_vector_type_get_num_units;
    /// Given a vector type, return the type of its elements.
    pub const get_element_type = gcc_jit_vector_type_get_element_type;
} else opaque {};

/// Set the initial value of a global of any type with an rvalue.
///
/// The rvalue needs to be a constant expression, e.g. no function calls.
///
/// The global can't have the 'kind' GCC_JIT_GLOBAL_IMPORTED.
///
/// Use together with gcc_jit_context_new_constructor () to
/// initialize structs, unions and arrays.
///
/// On success, returns the 'global' parameter unchanged.  Otherwise, NULL.
///
/// 'values' is copied and does not have to outlive the context.
///
/// This entrypoint was added in LIBGCCJIT_ABI_19; you can test for its
/// presence using:
///   #ifdef LIBGCCJIT_HAVE_CTORS
/// TODO global->getContext() != null
pub const global_set_initializer_rvalue =
    if (options.abi_version >= 19)
        @extern(
            *const fn (global: *gcc_jit_lvalue, init_value: *gcc_jit_rvalue) callconv(.c) ?*gcc_jit_lvalue,
            .{ .name = "gcc_jit_global_set_initializer_rvalue" },
        )
    else
        @compileError("global_set_initializer_rvalue is unavailable for ABI version 19");

/// Given types LTYPE and RTYPE, return non-zero if they are compatible.
/// This API entrypoint was added in LIBGCCJIT_ABI_20; you can test for its
/// presence using
///   #ifdef LIBGCCJIT_HAVE_SIZED_INTEGERS
pub const compatible_types =
    if (options.abi_version >= 20)
        @extern(
            *const fn (ltype: *gcc_jit_type, rtype: *gcc_jit_type) callconv(.c) c_int,
            .{ .name = "gcc_jit_compatible_types" },
        )
    else
        @compileError("compatible_types is unavailable for ABI version 20");

/// Function attributes.
pub const gcc_jit_fn_attribute = if (options.abi_version >= 26) struct {
    pub const Type = c_uint;

    // TODO no description even in upstream code...
    pub const ALIAS: Type = 0;
    pub const ALWAYS_INLINE: Type = 1;
    pub const INLINE: Type = 2;
    pub const NOINLINE: Type = 3;
    pub const TARGET: Type = 4;
    pub const USED: Type = 5;
    pub const VISIBILITY: Type = 6;
    pub const COLD: Type = 7;
    pub const RETURNS_TWICE: Type = 8;
    pub const PURE: Type = 9;
    pub const CONST: Type = 10;
    pub const WEAK: Type = 11;
    pub const NONNULL: Type = 12;

    /// Maximum value of this enum, should always be last.
    pub const MAX: Type = 13;
} else struct {};

/// Variable attributes.
pub const gcc_jit_variable_attribute = if (options.abi_version >= 26) struct {
    pub const Type = c_uint;

    // TODO no description even in upstream code...
    pub const VISIBILITY: Type = 0;

    /// Maximum value of this enum, should always be last.
    pub const MAX: Type = 1;
} else struct {};
