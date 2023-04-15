//! zig-libgccjit — wrapper and bindings for libgccjit.h
//! Copyright (C) 2023 Eric Joldasov
//!
//! This program is free software: you can redistribute it and/or modify
//! it under the terms of the GNU General Public License as published by
//! the Free Software Foundation, either version 3 of the License, or
//! (at your option) any later version.
//!
//! This program is distributed in the hope that it will be useful,
//! but WITHOUT ANY WARRANTY; without even the implied warranty of
//! MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//! GNU General Public License for more details.
//!
//! You should have received a copy of the GNU General Public License
//! along with this program; see the file LICENSE.  If not, see <https://www.gnu.org/licenses/>.
//!
//!
//! This file contains raw bindings for "libgccjit.h"
//! For high-level wrapper see "wrapper.zig"

// TODO:
// Review all return types
// Add description from upstream (and maybe send doc suggestions to upstream)

const LIBGCCJIT_ABI_VERSION = @import("wrapper.zig").LIBGCCJIT_ABI_VERSION;

const std = @import("std");

pub usingnamespace gcc_jit_context;
pub const gcc_jit_context = opaque {
    pub extern fn gcc_jit_context_acquire() ?*gcc_jit_context;
    pub extern fn gcc_jit_context_release(ctxt: *gcc_jit_context) void;

    pub extern fn gcc_jit_context_set_str_option(ctxt: *gcc_jit_context, opt: enum_gcc_jit_str_option, value: ?[*:0]const u8) void;
    pub extern fn gcc_jit_context_set_int_option(ctxt: *gcc_jit_context, opt: enum_gcc_jit_int_option, value: c_int) void;
    pub extern fn gcc_jit_context_set_bool_option(ctxt: *gcc_jit_context, opt: enum_gcc_jit_bool_option, value: c_int) void;

    pub extern fn gcc_jit_context_compile(ctxt: *gcc_jit_context) ?*gcc_jit_result;

    pub extern fn gcc_jit_context_compile_to_file(ctxt: *gcc_jit_context, output_kind: enum_gcc_jit_output_kind, output_path: [*:0]const u8) void;
    pub extern fn gcc_jit_context_dump_to_file(ctxt: *gcc_jit_context, path: [*:0]const u8, update_locations: c_int) void;

    pub extern fn gcc_jit_context_set_logfile(ctxt: *gcc_jit_context, logfile: ?*std.c.FILE, flags: c_int, verbosity: c_int) void; // for now "flags" and "verbosity" should be 0
    pub extern fn gcc_jit_context_get_first_error(ctxt: *gcc_jit_context) ?[*:0]const u8;
    pub extern fn gcc_jit_context_get_last_error(ctxt: *gcc_jit_context) ?[*:0]const u8;

    pub extern fn gcc_jit_context_new_location(ctxt: *gcc_jit_context, filename: [*:0]const u8, line: c_int, column: c_int) ?*gcc_jit_location;

    pub extern fn gcc_jit_context_get_type(ctxt: *gcc_jit_context, type_: enum_gcc_jit_types) ?*gcc_jit_type;
    pub extern fn gcc_jit_context_get_int_type(ctxt: ?*gcc_jit_context, num_bytes: c_int, is_signed: c_int) ?*gcc_jit_type; // num_bytes should be positive

    pub extern fn gcc_jit_context_new_array_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, element_type: *gcc_jit_type, num_elements: c_int) ?*gcc_jit_type; // elements not void, num_elements should be positive
    pub extern fn gcc_jit_context_new_field(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_field; // type not void

    pub extern fn gcc_jit_context_new_struct_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8, num_fields: c_int, fields: [*]*gcc_jit_field) ?*gcc_jit_struct; //maybe fiels constant
    pub extern fn gcc_jit_context_new_opaque_struct(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8) ?*gcc_jit_struct;

    pub extern fn gcc_jit_context_new_union_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, name: [*:0]const u8, num_fields: c_int, fields: [*]*gcc_jit_field) ?*gcc_jit_type;
    pub extern fn gcc_jit_context_new_function_ptr_type(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, return_type: *gcc_jit_type, num_params: c_int, param_types: [*]*gcc_jit_type, is_variadic: c_int) ?*gcc_jit_type; // type not void
    pub extern fn gcc_jit_context_new_param(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_param; // type not void

    pub extern fn gcc_jit_context_new_function(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, kind: enum_gcc_jit_function_kind, return_type: *gcc_jit_type, name: [*:0]const u8, num_params: c_int, params: [*]*gcc_jit_param, is_variadic: c_int) ?*gcc_jit_function; // param not void
    pub extern fn gcc_jit_context_get_builtin_function(ctxt: *gcc_jit_context, name: [*:0]const u8) ?*gcc_jit_function;

    pub extern fn gcc_jit_context_new_global(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, kind: enum_gcc_jit_global_kind, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_lvalue; // "type" not void

    pub extern fn gcc_jit_context_new_rvalue_from_int(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: c_int) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_rvalue_from_long(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: c_long) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_zero(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type) ?*gcc_jit_rvalue; // should be numeric type
    pub extern fn gcc_jit_context_one(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type) ?*gcc_jit_rvalue; // should be numeric type
    pub extern fn gcc_jit_context_new_rvalue_from_double(ctxt: *gcc_jit_context, numeric_type: *gcc_jit_type, value: f64) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_rvalue_from_ptr(ctxt: *gcc_jit_context, pointer_type: *gcc_jit_type, value: ?*anyopaque) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_null(ctxt: *gcc_jit_context, pointer_type: *gcc_jit_type) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_string_literal(ctxt: *gcc_jit_context, value: [*:0]const u8) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_context_new_unary_op(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: enum_gcc_jit_unary_op, result_type: *gcc_jit_type, rvalue: *gcc_jit_rvalue) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_context_new_binary_op(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: enum_gcc_jit_binary_op, result_type: *gcc_jit_type, a: *gcc_jit_rvalue, b: *gcc_jit_rvalue) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_context_new_comparison(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, op: enum_gcc_jit_comparison, a: *gcc_jit_rvalue, b: *gcc_jit_rvalue) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_call(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, func: *gcc_jit_function, numargs: c_int, args: [*]*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_call_through_ptr(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, fn_ptr: *gcc_jit_rvalue, numargs: c_int, args: [*]*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_cast(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue, @"type": *gcc_jit_type) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_context_new_array_access(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, ptr: *gcc_jit_rvalue, index: *gcc_jit_rvalue) ?*gcc_jit_lvalue;

    pub extern fn gcc_jit_context_new_child_context(parent_ctxt: *gcc_jit_context) ?*gcc_jit_context;
    pub extern fn gcc_jit_context_dump_reproducer_to_file(ctxt: *gcc_jit_context, path: [*:0]const u8) void;
    pub extern fn gcc_jit_context_enable_dump(ctxt: *gcc_jit_context, dumpname: [*:0]const u8, out_ptr: *[*:0]u8) void;
};

pub usingnamespace gcc_jit_result;
pub const gcc_jit_result = opaque {
    pub extern fn gcc_jit_result_get_code(result: *gcc_jit_result, funcname: [*:0]const u8) ?*anyopaque;
    pub extern fn gcc_jit_result_get_global(result: *gcc_jit_result, name: [*:0]const u8) ?*anyopaque;
    pub extern fn gcc_jit_result_release(result: *gcc_jit_result) void;
};

pub usingnamespace gcc_jit_object;
pub const gcc_jit_object = opaque {
    pub extern fn gcc_jit_object_get_context(obj: *gcc_jit_object) ?*gcc_jit_context;
    pub extern fn gcc_jit_object_get_debug_string(obj: *gcc_jit_object) ?[*:0]const u8;
};

pub usingnamespace gcc_jit_location;
/// child of gcc_jit_object
pub const gcc_jit_location = opaque {
    pub extern fn gcc_jit_location_as_object(loc: *gcc_jit_location) ?*gcc_jit_object;
};

pub usingnamespace gcc_jit_type;
/// child of gcc_jit_object
pub const gcc_jit_type = opaque {
    pub extern fn gcc_jit_type_as_object(@"type": *gcc_jit_type) ?*gcc_jit_object;

    pub extern fn gcc_jit_type_get_pointer(@"type": *gcc_jit_type) ?*gcc_jit_type;
    pub extern fn gcc_jit_type_get_const(@"type": *gcc_jit_type) ?*gcc_jit_type;
    pub extern fn gcc_jit_type_get_volatile(@"type": *gcc_jit_type) ?*gcc_jit_type;
};

pub usingnamespace gcc_jit_struct;
/// child of gcc_jit_type
pub const gcc_jit_struct = opaque {
    pub extern fn gcc_jit_struct_as_type(struct_type: *gcc_jit_struct) ?*gcc_jit_type;
    pub extern fn gcc_jit_struct_set_fields(struct_type: *gcc_jit_struct, loc: ?*gcc_jit_location, num_fields: c_int, fields: [*]*gcc_jit_field) void;
};

pub usingnamespace gcc_jit_field;
/// child of gcc_jit_object
pub const gcc_jit_field = opaque {
    pub extern fn gcc_jit_field_as_object(field: *gcc_jit_field) ?*gcc_jit_object;
};

pub usingnamespace gcc_jit_function;
/// child of gcc_jit_object
pub const gcc_jit_function = opaque {
    pub extern fn gcc_jit_function_as_object(func: *gcc_jit_function) ?*gcc_jit_object;
    pub extern fn gcc_jit_function_get_param(func: *gcc_jit_function, index: c_int) ?*gcc_jit_param; // index >= 0
    pub extern fn gcc_jit_function_dump_to_dot(func: *gcc_jit_function, path: [*:0]const u8) void;

    pub extern fn gcc_jit_function_new_block(func: *gcc_jit_function, name: ?[*:0]const u8) ?*gcc_jit_block;

    pub extern fn gcc_jit_function_new_local(func: *gcc_jit_function, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, name: [*:0]const u8) ?*gcc_jit_lvalue; // func kind should not be IMPORTED
};

pub usingnamespace gcc_jit_block;
/// child of gcc_jit_object
pub const gcc_jit_block = opaque {
    pub extern fn gcc_jit_block_as_object(block: *gcc_jit_block) ?*gcc_jit_object;
    pub extern fn gcc_jit_block_get_function(block: *gcc_jit_block) ?*gcc_jit_function;

    pub extern fn gcc_jit_block_add_eval(block: *gcc_jit_block, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue) void;
    pub extern fn gcc_jit_block_add_assignment(block: *gcc_jit_block, loc: ?*gcc_jit_location, lvalue: *gcc_jit_lvalue, rvalue: *gcc_jit_rvalue) void;
    pub extern fn gcc_jit_block_add_assignment_op(block: *gcc_jit_block, loc: ?*gcc_jit_location, lvalue: *gcc_jit_lvalue, op: enum_gcc_jit_binary_op, rvalue: *gcc_jit_rvalue) void;
    pub extern fn gcc_jit_block_add_comment(block: *gcc_jit_block, loc: ?*gcc_jit_location, text: [*:0]const u8) void;
    pub extern fn gcc_jit_block_end_with_conditional(block: *gcc_jit_block, loc: ?*gcc_jit_location, boolval: *gcc_jit_rvalue, on_true: *gcc_jit_block, on_false: *gcc_jit_block) void;
    pub extern fn gcc_jit_block_end_with_jump(block: *gcc_jit_block, loc: ?*gcc_jit_location, target: *gcc_jit_block) void; // should be in same function
    pub extern fn gcc_jit_block_end_with_return(block: *gcc_jit_block, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue) void;
    pub extern fn gcc_jit_block_end_with_void_return(block: *gcc_jit_block, loc: ?*gcc_jit_location) void;
};

pub usingnamespace gcc_jit_rvalue;
/// child of gcc_jit_object
pub const gcc_jit_rvalue = opaque {
    pub extern fn gcc_jit_rvalue_as_object(rvalue: *gcc_jit_rvalue) ?*gcc_jit_object;
    pub extern fn gcc_jit_rvalue_get_type(rvalue: *gcc_jit_rvalue) ?*gcc_jit_type;

    pub extern fn gcc_jit_rvalue_access_field(struct_or_union: *gcc_jit_rvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_rvalue_dereference_field(ptr: *gcc_jit_rvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_lvalue;
    pub extern fn gcc_jit_rvalue_dereference(rvalue: *gcc_jit_rvalue, loc: ?*gcc_jit_location) ?*gcc_jit_lvalue;
};

pub usingnamespace gcc_jit_lvalue;
/// child of gcc_jit_rvalue
pub const gcc_jit_lvalue = opaque {
    pub extern fn gcc_jit_lvalue_as_object(lvalue: *gcc_jit_lvalue) ?*gcc_jit_object;
    pub extern fn gcc_jit_lvalue_as_rvalue(lvalue: *gcc_jit_lvalue) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_lvalue_access_field(struct_or_union: *gcc_jit_lvalue, loc: ?*gcc_jit_location, field: *gcc_jit_field) ?*gcc_jit_lvalue;

    pub extern fn gcc_jit_lvalue_get_address(lvalue: *gcc_jit_lvalue, loc: ?*gcc_jit_location) ?*gcc_jit_rvalue;
};

pub usingnamespace gcc_jit_param;
/// child of gcc_jit_lvalue
pub const gcc_jit_param = opaque {
    pub extern fn gcc_jit_param_as_object(param: *gcc_jit_param) ?*gcc_jit_object;
    pub extern fn gcc_jit_param_as_lvalue(param: *gcc_jit_param) ?*gcc_jit_lvalue;

    pub extern fn gcc_jit_param_as_rvalue(param: *gcc_jit_param) ?*gcc_jit_rvalue;
};

pub const GCC_JIT_NUM_STR_OPTIONS: c_int = 1;
pub const enum_gcc_jit_str_option = c_uint;
pub const GCC_JIT_STR_OPTION_PROGNAME: enum_gcc_jit_str_option = 0;

pub const GCC_JIT_NUM_INT_OPTIONS: c_int = 1;
pub const enum_gcc_jit_int_option = c_uint;
pub const GCC_JIT_INT_OPTION_OPTIMIZATION_LEVEL: enum_gcc_jit_int_option = 0;

pub const GCC_JIT_NUM_BOOL_OPTIONS: c_int = 8;
pub const enum_gcc_jit_bool_option = c_uint;
pub const GCC_JIT_BOOL_OPTION_DEBUGINFO: enum_gcc_jit_bool_option = 0;
pub const GCC_JIT_BOOL_OPTION_DUMP_INITIAL_TREE: enum_gcc_jit_bool_option = 1;
pub const GCC_JIT_BOOL_OPTION_DUMP_INITIAL_GIMPLE: enum_gcc_jit_bool_option = 2;
pub const GCC_JIT_BOOL_OPTION_DUMP_GENERATED_CODE: enum_gcc_jit_bool_option = 3;
pub const GCC_JIT_BOOL_OPTION_DUMP_SUMMARY: enum_gcc_jit_bool_option = 4;
pub const GCC_JIT_BOOL_OPTION_DUMP_EVERYTHING: enum_gcc_jit_bool_option = 5;
pub const GCC_JIT_BOOL_OPTION_SELFCHECK_GC: enum_gcc_jit_bool_option = 6;
pub const GCC_JIT_BOOL_OPTION_KEEP_INTERMEDIATES: enum_gcc_jit_bool_option = 7;

pub const enum_gcc_jit_output_kind = c_uint;
pub const GCC_JIT_OUTPUT_KIND_ASSEMBLER: enum_gcc_jit_output_kind = 0;
pub const GCC_JIT_OUTPUT_KIND_OBJECT_FILE: enum_gcc_jit_output_kind = 1;
pub const GCC_JIT_OUTPUT_KIND_DYNAMIC_LIBRARY: enum_gcc_jit_output_kind = 2;
pub const GCC_JIT_OUTPUT_KIND_EXECUTABLE: enum_gcc_jit_output_kind = 3;

pub const enum_gcc_jit_types = c_uint;
pub const GCC_JIT_TYPE_VOID: enum_gcc_jit_types = 0;
pub const GCC_JIT_TYPE_VOID_PTR: enum_gcc_jit_types = 1;

pub const GCC_JIT_TYPE_BOOL: enum_gcc_jit_types = 2;

pub const GCC_JIT_TYPE_CHAR: enum_gcc_jit_types = 3;
pub const GCC_JIT_TYPE_SIGNED_CHAR: enum_gcc_jit_types = 4;
pub const GCC_JIT_TYPE_UNSIGNED_CHAR: enum_gcc_jit_types = 5;

pub const GCC_JIT_TYPE_SHORT: enum_gcc_jit_types = 6;
pub const GCC_JIT_TYPE_UNSIGNED_SHORT: enum_gcc_jit_types = 7;

pub const GCC_JIT_TYPE_INT: enum_gcc_jit_types = 8;
pub const GCC_JIT_TYPE_UNSIGNED_INT: enum_gcc_jit_types = 9;

pub const GCC_JIT_TYPE_LONG: enum_gcc_jit_types = 10;
pub const GCC_JIT_TYPE_UNSIGNED_LONG: enum_gcc_jit_types = 11;
pub const GCC_JIT_TYPE_LONG_LONG: enum_gcc_jit_types = 12;
pub const GCC_JIT_TYPE_UNSIGNED_LONG_LONG: enum_gcc_jit_types = 13;

pub const GCC_JIT_TYPE_FLOAT: enum_gcc_jit_types = 14;
pub const GCC_JIT_TYPE_DOUBLE: enum_gcc_jit_types = 15;
pub const GCC_JIT_TYPE_LONG_DOUBLE: enum_gcc_jit_types = 16;

pub const GCC_JIT_TYPE_CONST_CHAR_PTR: enum_gcc_jit_types = 17;

// c lib types

pub const GCC_JIT_TYPE_SIZE_T: enum_gcc_jit_types = 18;
pub const GCC_JIT_TYPE_FILE_PTR: enum_gcc_jit_types = 19;

pub const GCC_JIT_TYPE_COMPLEX_FLOAT: enum_gcc_jit_types = 20;
pub const GCC_JIT_TYPE_COMPLEX_DOUBLE: enum_gcc_jit_types = 21;
pub const GCC_JIT_TYPE_COMPLEX_LONG_DOUBLE: enum_gcc_jit_types = 22;

pub const enum_gcc_jit_function_kind = c_uint;
pub const GCC_JIT_FUNCTION_EXPORTED: enum_gcc_jit_function_kind = 0;
pub const GCC_JIT_FUNCTION_INTERNAL: enum_gcc_jit_function_kind = 1;
pub const GCC_JIT_FUNCTION_IMPORTED: enum_gcc_jit_function_kind = 2;
pub const GCC_JIT_FUNCTION_ALWAYS_INLINE: enum_gcc_jit_function_kind = 3;

pub const enum_gcc_jit_tls_model = c_uint;
pub const GCC_JIT_TLS_MODEL_NONE: enum_gcc_jit_tls_model = 0;
pub const GCC_JIT_TLS_MODEL_GLOBAL_DYNAMIC: enum_gcc_jit_tls_model = 1;
pub const GCC_JIT_TLS_MODEL_LOCAL_DYNAMIC: enum_gcc_jit_tls_model = 2;
pub const GCC_JIT_TLS_MODEL_INITIAL_EXEC: enum_gcc_jit_tls_model = 3;
pub const GCC_JIT_TLS_MODEL_LOCAL_EXEC: enum_gcc_jit_tls_model = 4;

pub const enum_gcc_jit_global_kind = c_uint;

pub const GCC_JIT_GLOBAL_EXPORTED: enum_gcc_jit_global_kind = 0;
pub const GCC_JIT_GLOBAL_INTERNAL: enum_gcc_jit_global_kind = 1;
pub const GCC_JIT_GLOBAL_IMPORTED: enum_gcc_jit_global_kind = 2;

pub const enum_gcc_jit_unary_op = c_uint;
pub const GCC_JIT_UNARY_OP_MINUS: enum_gcc_jit_unary_op = 0;
pub const GCC_JIT_UNARY_OP_BITWISE_NEGATE: enum_gcc_jit_unary_op = 1;
pub const GCC_JIT_UNARY_OP_LOGICAL_NEGATE: enum_gcc_jit_unary_op = 2;
pub const GCC_JIT_UNARY_OP_ABS: enum_gcc_jit_unary_op = 3;

pub const enum_gcc_jit_binary_op = c_uint;
pub const GCC_JIT_BINARY_OP_PLUS: enum_gcc_jit_binary_op = 0;
pub const GCC_JIT_BINARY_OP_MINUS: enum_gcc_jit_binary_op = 1;
pub const GCC_JIT_BINARY_OP_MULT: enum_gcc_jit_binary_op = 2;
pub const GCC_JIT_BINARY_OP_DIVIDE: enum_gcc_jit_binary_op = 3;
pub const GCC_JIT_BINARY_OP_MODULO: enum_gcc_jit_binary_op = 4;

pub const GCC_JIT_BINARY_OP_BITWISE_AND: enum_gcc_jit_binary_op = 5;
pub const GCC_JIT_BINARY_OP_BITWISE_XOR: enum_gcc_jit_binary_op = 6;
pub const GCC_JIT_BINARY_OP_BITWISE_OR: enum_gcc_jit_binary_op = 7;
pub const GCC_JIT_BINARY_OP_LOGICAL_AND: enum_gcc_jit_binary_op = 8;
pub const GCC_JIT_BINARY_OP_LOGICAL_OR: enum_gcc_jit_binary_op = 9;

pub const GCC_JIT_BINARY_OP_LSHIFT: enum_gcc_jit_binary_op = 10;
pub const GCC_JIT_BINARY_OP_RSHIFT: enum_gcc_jit_binary_op = 11;

pub const enum_gcc_jit_comparison = c_uint;
pub const GCC_JIT_COMPARISON_EQ: enum_gcc_jit_comparison = 0;
pub const GCC_JIT_COMPARISON_NE: enum_gcc_jit_comparison = 1;
pub const GCC_JIT_COMPARISON_LT: enum_gcc_jit_comparison = 2;
pub const GCC_JIT_COMPARISON_LE: enum_gcc_jit_comparison = 3;
pub const GCC_JIT_COMPARISON_GT: enum_gcc_jit_comparison = 4;
pub const GCC_JIT_COMPARISON_GE: enum_gcc_jit_comparison = 5;

// ABIs

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 1) struct {
    pub extern fn gcc_jit_context_add_command_line_option(ctxt: *gcc_jit_context, optname: [*:0]const u8) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 2) struct {
    pub extern fn gcc_jit_context_set_bool_allow_unreachable_blocks(ctxt: *gcc_jit_context, bool_value: c_int) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 3) struct {
    pub usingnamespace gcc_jit_case;
    /// child of gcc_jit_object
    pub const gcc_jit_case = opaque {
        pub extern fn gcc_jit_case_as_object(case_: *gcc_jit_case) ?*gcc_jit_object;
    };

    pub extern fn gcc_jit_block_end_with_switch(block: *gcc_jit_block, loc: ?*gcc_jit_location, expr: *gcc_jit_rvalue, default_block: ?*gcc_jit_block, num_cases: c_int, cases: [*]*gcc_jit_case) void; // expr should be integer type, num_cases >= 0

    pub extern fn gcc_jit_context_new_case(ctxt: *gcc_jit_context, min_value: *gcc_jit_rvalue, max_value: *gcc_jit_rvalue, dest_block: *gcc_jit_block) ?*gcc_jit_case;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 4) struct {
    pub usingnamespace gcc_jit_timer;
    pub const gcc_jit_timer = opaque {
        pub extern fn gcc_jit_timer_new() ?*gcc_jit_timer;
        pub extern fn gcc_jit_timer_release(timer: *gcc_jit_timer) void;

        pub extern fn gcc_jit_timer_push(timer: *gcc_jit_timer, item_name: [*:0]const u8) void;
        pub extern fn gcc_jit_timer_pop(timer: *gcc_jit_timer, item_name: ?[*:0]const u8) void;
        pub extern fn gcc_jit_timer_print(timer: *gcc_jit_timer, f_out: *std.c.FILE) void;
    };

    pub extern fn gcc_jit_context_get_timer(ctxt: *gcc_jit_context) ?*gcc_jit_timer;
    pub extern fn gcc_jit_context_set_timer(ctxt: *gcc_jit_context, timer: *gcc_jit_timer) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 5) struct {
    pub extern fn gcc_jit_context_set_bool_use_external_driver(ctxt: *gcc_jit_context, bool_value: c_int) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 6) struct {
    pub extern fn gcc_jit_rvalue_set_bool_require_tail_call(call: *gcc_jit_rvalue, require_tail_call: c_int) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 7) struct {
    pub extern fn gcc_jit_type_get_aligned(@"type": *gcc_jit_type, alignment_in_bytes: usize) ?*gcc_jit_type; // alignment_in_bytes should be power of 2
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 8) struct {
    pub extern fn gcc_jit_type_get_vector(@"type": *gcc_jit_type, num_units: usize) ?*gcc_jit_type; // num_units should be power of 2
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 9) struct {
    pub extern fn gcc_jit_function_get_address(@"fn": *gcc_jit_function, loc: ?*gcc_jit_location) ?*gcc_jit_rvalue;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 10) struct {
    pub extern fn gcc_jit_context_new_rvalue_from_vector(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, vec_type: *gcc_jit_type, num_elements: usize, elements: [*]*gcc_jit_rvalue) ?*gcc_jit_rvalue;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 11) struct {
    pub extern fn gcc_jit_context_add_driver_option(ctxt: *gcc_jit_context, optname: [*:0]const u8) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 12) struct {
    pub extern fn gcc_jit_context_new_bitfield(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, width: c_int, name: [*:0]const u8) ?*gcc_jit_field; // type is int or bool, width should be positive, known size of type
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 13) struct {
    pub extern fn gcc_jit_version_major() c_int;
    pub extern fn gcc_jit_version_minor() c_int;
    pub extern fn gcc_jit_version_patchlevel() c_int;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 14) struct {
    pub extern fn gcc_jit_global_set_initializer(global: *gcc_jit_lvalue, blob: *const anyopaque, num_bytes: usize) ?*gcc_jit_lvalue; // global should be global
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 15) struct {
    pub usingnamespace gcc_jit_extended_asm;
    /// child of gcc_jit_object
    pub const gcc_jit_extended_asm = opaque {
        pub extern fn gcc_jit_extended_asm_as_object(ext_asm: *gcc_jit_extended_asm) ?*gcc_jit_object;
        pub extern fn gcc_jit_extended_asm_set_volatile_flag(ext_asm: *gcc_jit_extended_asm, flag: c_int) void;
        pub extern fn gcc_jit_extended_asm_set_inline_flag(ext_asm: *gcc_jit_extended_asm, flag: c_int) void;
        pub extern fn gcc_jit_extended_asm_add_output_operand(ext_asm: *gcc_jit_extended_asm, asm_symbolic_name: ?[*:0]const u8, constraint: [*:0]const u8, dest: *gcc_jit_lvalue) void;
        pub extern fn gcc_jit_extended_asm_add_input_operand(ext_asm: *gcc_jit_extended_asm, asm_symbolic_name: ?[*:0]const u8, constraint: [*:0]const u8, src: *gcc_jit_rvalue) void;
        pub extern fn gcc_jit_extended_asm_add_clobber(ext_asm: *gcc_jit_extended_asm, victim: [*:0]const u8) void;
    };

    pub extern fn gcc_jit_block_add_extended_asm(block: *gcc_jit_block, loc: ?*gcc_jit_location, asm_template: [*:0]const u8) ?*gcc_jit_extended_asm;
    pub extern fn gcc_jit_block_end_with_extended_asm_goto(block: *gcc_jit_block, loc: ?*gcc_jit_location, asm_template: [*:0]const u8, num_goto_blocks: c_int, goto_blocks: [*]*gcc_jit_block, fallthrough_block: ?*gcc_jit_block) ?*gcc_jit_extended_asm; // num_goto_blocks >= 0

    pub extern fn gcc_jit_context_add_top_level_asm(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, asm_stmts: [*:0]const u8) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 16) struct {
    pub usingnamespace gcc_jit_function_type;
    /// child of gcc_jit_type
    pub const gcc_jit_function_type = opaque {
        pub extern fn gcc_jit_function_type_get_return_type(function_type: *gcc_jit_function_type) ?*gcc_jit_type;
        pub extern fn gcc_jit_function_type_get_param_count(function_type: *gcc_jit_function_type) usize;
        pub extern fn gcc_jit_function_type_get_param_type(function_type: *gcc_jit_function_type, index: usize) ?*gcc_jit_type;
    };

    pub usingnamespace gcc_jit_vector_type;
    /// child of gcc_jit_type
    pub const gcc_jit_vector_type = opaque {
        pub extern fn gcc_jit_vector_type_get_num_units(vector_type: *gcc_jit_vector_type) usize;
        pub extern fn gcc_jit_vector_type_get_element_type(vector_type: *gcc_jit_vector_type) ?*gcc_jit_type;
    };

    pub extern fn gcc_jit_function_get_return_type(func: *gcc_jit_function) ?*gcc_jit_type;
    pub extern fn gcc_jit_function_get_param_count(func: *gcc_jit_function) usize;

    pub extern fn gcc_jit_type_dyncast_array(@"type": *gcc_jit_type) ?*gcc_jit_type;
    pub extern fn gcc_jit_type_is_bool(@"type": *gcc_jit_type) c_int;
    pub extern fn gcc_jit_type_is_integral(@"type": *gcc_jit_type) c_int;
    pub extern fn gcc_jit_type_is_pointer(@"type": *gcc_jit_type) ?*gcc_jit_type;
    pub extern fn gcc_jit_type_is_struct(@"type": *gcc_jit_type) ?*gcc_jit_struct;
    pub extern fn gcc_jit_type_dyncast_vector(@"type": *gcc_jit_type) ?*gcc_jit_vector_type;
    pub extern fn gcc_jit_type_unqualified(@"type": *gcc_jit_type) ?*gcc_jit_type;

    pub extern fn gcc_jit_type_dyncast_function_ptr_type(@"type": *gcc_jit_type) ?*gcc_jit_function_type;

    pub extern fn gcc_jit_struct_get_field(struct_type: *gcc_jit_struct, index: usize) ?*gcc_jit_field; // usize = size_t
    pub extern fn gcc_jit_struct_get_field_count(struct_type: *gcc_jit_struct) usize;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 17) struct {
    pub extern fn gcc_jit_lvalue_set_tls_model(lvalue: *gcc_jit_lvalue, model: enum_gcc_jit_tls_model) void; // lvalue should be global
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 18) struct {
    pub extern fn gcc_jit_lvalue_set_link_section(lvalue: ?*gcc_jit_lvalue, section_name: [*:0]const u8) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 19) struct {
    pub extern fn gcc_jit_context_new_array_constructor(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, num_values: usize, values: [*]?*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_struct_constructor(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, num_values: usize, fields: [*]?*gcc_jit_field, values: [*]?*gcc_jit_rvalue) ?*gcc_jit_rvalue;
    pub extern fn gcc_jit_context_new_union_constructor(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, @"type": *gcc_jit_type, field: ?*gcc_jit_field, value: ?*gcc_jit_rvalue) ?*gcc_jit_rvalue;

    pub extern fn gcc_jit_global_set_initializer_rvalue(global: *gcc_jit_lvalue, init_value: *gcc_jit_rvalue) ?*gcc_jit_lvalue; // global->getContext() != null, not imported
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 20) struct {
    pub extern fn gcc_jit_compatible_types(ltype: *gcc_jit_type, rtype: *gcc_jit_type) c_int;

    pub extern fn gcc_jit_type_get_size(@"type": *gcc_jit_type) isize; // ssize_t

    pub const GCC_JIT_TYPE_UINT8_T: enum_gcc_jit_types = 23;
    pub const GCC_JIT_TYPE_UINT16_T: enum_gcc_jit_types = 24;
    pub const GCC_JIT_TYPE_UINT32_T: enum_gcc_jit_types = 25;
    pub const GCC_JIT_TYPE_UINT64_T: enum_gcc_jit_types = 26;
    pub const GCC_JIT_TYPE_UINT128_T: enum_gcc_jit_types = 27;

    pub const GCC_JIT_TYPE_INT8_T: enum_gcc_jit_types = 28;
    pub const GCC_JIT_TYPE_INT16_T: enum_gcc_jit_types = 29;
    pub const GCC_JIT_TYPE_INT32_T: enum_gcc_jit_types = 30;
    pub const GCC_JIT_TYPE_INT64_T: enum_gcc_jit_types = 31;
    pub const GCC_JIT_TYPE_INT128_T: enum_gcc_jit_types = 32;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 21) struct {
    pub extern fn gcc_jit_context_new_bitcast(ctxt: *gcc_jit_context, loc: ?*gcc_jit_location, rvalue: *gcc_jit_rvalue, @"type": *gcc_jit_type) ?*gcc_jit_rvalue;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 22) struct {
    pub extern fn gcc_jit_lvalue_set_register_name(lvalue: *gcc_jit_lvalue, reg_name: [*:0]const u8) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 23) struct {
    pub extern fn gcc_jit_context_set_bool_print_errors_to_stderr(ctxt: *gcc_jit_context, enabled: c_int) void;
} else struct {};

pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 24) struct {
    pub extern fn gcc_jit_lvalue_set_alignment(lvalue: *gcc_jit_lvalue, bytes: c_uint) void; // bytes should be power of 2
    pub extern fn gcc_jit_lvalue_get_alignment(lvalue: *gcc_jit_lvalue) c_uint;
} else struct {};
