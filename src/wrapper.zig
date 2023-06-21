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
//! This file contains high-level wrapper around raw bindings from file "bindings.zig"
//! You can use `c` field to access latter in raw form.

// TODO:
// Add docs (like in "bindings.zig") and checks here, review returns here

const root = @import("root");
pub const LIBGCCJIT_ABI_VERSION: comptime_int = if (@hasDecl(root, "LIBGCCJIT_ABI_VERSION"))
    root.LIBGCCJIT_ABI_VERSION // should be comptime_int too
else
    0;

pub const c = @import("bindings.zig");
const std = @import("std");

pub const Context = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_context;

    pub inline fn toC(self: *Context) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Context {
        return @ptrCast(*Context, c_struct);
    }

    // Functions itself
    // 1
    pub fn acquire() error{NullContext}!*Context {
        const c_context = c.gcc_jit_context_acquire();
        return Context.fromC(c_context orelse return error.NullContext);
    }
    pub fn release(self: *Context) void {
        c.gcc_jit_context_release(self.toC());
    }

    // 2
    pub fn setStringOption(self: *Context, option: StringOption, value: ?[:0]const u8) void {
        c.gcc_jit_context_set_str_option(self.toC(), @intFromEnum(option), if (value) |val| val.ptr else null);
    }
    pub fn setIntOption(self: *Context, option: IntOption, value: c_int) void {
        c.gcc_jit_context_set_int_option(self.toC(), @intFromEnum(option), value);
    }
    pub fn setBoolOption(self: *Context, option: BoolOption, value: bool) void {
        c.gcc_jit_context_set_bool_option(self.toC(), @intFromEnum(option), @intFromBool(value));
    }

    // 3
    pub fn compile(self: *Context) error{NullResult}!*Result {
        const c_result = c.gcc_jit_context_compile(self.toC());
        return Result.fromC(c_result orelse return error.NullResult);
    }

    // 4
    pub fn compileToFile(self: *Context, output_kind: OutputKind, output_path: [:0]const u8) void {
        c.gcc_jit_context_compile_to_file(self.toC(), @intFromEnum(output_kind), output_path.ptr);
    }
    pub fn dumpToFile(self: *Context, path: [:0]const u8, update_locations: enum(u1) { no_update_location = 0, update_locations = 1 }) void {
        c.gcc_jit_context_dump_to_file(self.toC(), path.ptr, @intFromEnum(update_locations));
    }

    // 5
    /// for now flags and verbosity must be 0
    pub fn setLogfile(self: *Context, logfile: *std.c.FILE, flags: c_int, verbosity: c_int) void {
        std.debug.assert(flags == 0 and verbosity == 0);

        c.gcc_jit_context_set_logfile(self.toC(), logfile, flags, verbosity);
    }
    pub fn getFirstError(self: *Context) ?[:0]const u8 {
        const c_string = c.gcc_jit_context_get_first_error(self.toC());
        return std.mem.span(c_string);
    }
    pub fn getLastError(self: *Context) ?[:0]const u8 {
        const c_string = c.gcc_jit_context_get_last_error(self.toC());
        return std.mem.span(c_string);
    }

    // 6
    pub fn newLocation(self: *Context, filename: [:0]const u8, line: c_int, column: c_int) Location {
        std.debug.assert(line >= 0 and column >= 0);

        const c_location = c.gcc_jit_context_new_location(self.toC(), filename.ptr, line, column);
        return Location{ .location = c_location orelse return .no_location };
    }

    // 7
    pub fn getType(self: *Context, jit_type: Types) *Type {
        const c_type = c.gcc_jit_context_get_type(self.toC(), @intFromEnum(jit_type));
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getIntType(self: *Context, num_bytes: c_int, is_signed: enum(u1) { unsigned = 0, signed = 1 }) *Type {
        const c_type = c.gcc_jit_context_get_int_type(self.toC(), num_bytes, @intFromEnum(is_signed));
        return Type.fromC(c_type orelse unreachable);
    }

    // 8
    pub fn newArrayType(self: *Context, loc: Location, element_type: *Type, num_elements: c_int) *Type {
        const c_type = c.gcc_jit_context_new_array_type(self.toC(), loc.toC(), element_type.toC(), num_elements);
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newField(self: *Context, loc: Location, field_type: *Type, name: [:0]const u8) *Field {
        const c_field = c.gcc_jit_context_new_field(self.toC(), loc.toC(), field_type.toC(), name.ptr);
        return Field.fromC(c_field orelse unreachable);
    }

    // 9
    pub fn newStructType(self: *Context, loc: Location, name: [:0]const u8, fields: []*Field) *Struct {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice = @ptrCast([]*Field.corresponding_c_struct, fields);
        const c_struct = c.gcc_jit_context_new_struct_type(self.toC(), loc.toC(), name.ptr, @intCast(c_int, c_fields_slice.len), c_fields_slice.ptr);
        return Struct.fromC(c_struct orelse unreachable);
    }
    pub fn newOpaqueStruct(self: *Context, loc: Location, name: [:0]const u8) *Struct {
        const c_struct = c.gcc_jit_context_new_opaque_struct(self.toC(), loc.toC(), name.ptr);
        return Struct.fromC(c_struct orelse unreachable);
    }

    // 10
    pub fn newUnionType(self: *Context, loc: Location, name: [:0]const u8, fields: []*Field) *Type {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice = @ptrCast([]*Field.corresponding_c_struct, fields);
        const c_type = c.gcc_jit_context_new_union_type(self.toC(), loc.toC(), name.ptr, @intCast(c_int, c_fields_slice.len), c_fields_slice.ptr);
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newFunctionPtrType(self: *Context, loc: Location, return_type: *Type, param_types: []*Type, is_variadic: enum(u1) { not_variadic = 0, variadic = 1 }) *Type {
        std.debug.assert(param_types.len < std.math.maxInt(c_int));

        const c_param_types_slice = @ptrCast([]*Type.corresponding_c_struct, param_types);
        const c_type = c.gcc_jit_context_new_function_ptr_type(self.toC(), loc.toC(), return_type.toC(), @intCast(c_int, c_param_types_slice.len), c_param_types_slice.ptr, @intFromEnum(is_variadic));
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newParam(self: *Context, loc: Location, param_type: *Type, name: [:0]const u8) *Param {
        //param_type not void
        const c_param = c.gcc_jit_context_new_param(self.toC(), loc.toC(), param_type.toC(), name.ptr);
        return Param.fromC(c_param orelse unreachable);
    }

    // 11
    pub fn newFunction(self: *Context, loc: Location, kind: FunctionKind, return_type: *Type, name: [:0]const u8, params: []*Param, is_variadic: enum(u1) { not_variadic = 0, variadic = 1 }) *Function {
        std.debug.assert(params.len < std.math.maxInt(c_int));

        const c_params_slice = @ptrCast([]*Param.corresponding_c_struct, params);
        const c_function = c.gcc_jit_context_new_function(self.toC(), loc.toC(), @intFromEnum(kind), return_type.toC(), name.ptr, @intCast(c_int, c_params_slice.len), c_params_slice.ptr, @intFromEnum(is_variadic));
        return Function.fromC(c_function orelse unreachable);
    }
    pub fn getBuiltinFunction(self: *Context, name: [:0]const u8) *Function {
        const c_function = c.gcc_jit_context_get_builtin_function(self.toC(), name.ptr);
        return Function.fromC(c_function orelse unreachable);
    }

    // 12
    pub fn newGlobal(self: *Context, loc: Location, kind: GlobalKind, global_type: *Type, name: [:0]const u8) *GlobalLvalue {
        const c_global_lvalue = c.gcc_jit_context_new_global(self.toC(), loc.toC(), @intFromEnum(kind), global_type.toC(), name.ptr);
        return GlobalLvalue.fromC(c_global_lvalue orelse unreachable);
    }

    // 13
    pub fn newRvalueFromInt(self: *Context, numeric_type: *Type, value: c_int) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_rvalue_from_int(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromLong(self: *Context, numeric_type: *Type, value: c_long) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_rvalue_from_long(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn zero(self: *Context, numeric_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context_zero(self.toC(), numeric_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn one(self: *Context, numeric_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context_one(self.toC(), numeric_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromDouble(self: *Context, numeric_type: *Type, value: f64) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_rvalue_from_double(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromPtr(self: *Context, pointer_type: *Type, value: ?*anyopaque) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_rvalue_from_ptr(self.toC(), pointer_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn nullPointer(self: *Context, pointer_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context_null(self.toC(), pointer_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newStringLiteral(self: *Context, value: [:0]const u8) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_string_literal(self.toC(), value.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 14
    pub fn newUnaryOp(self: *Context, loc: Location, op: UnaryUp, result_type: *Type, rvalue: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_unary_op(self.toC(), loc.toC(), @intFromEnum(op), result_type.toC(), rvalue.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 15
    pub fn newBinaryOp(self: *Context, loc: Location, op: BinaryOp, result_type: *Type, a: *Rvalue, b: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_binary_op(self.toC(), loc.toC(), @intFromEnum(op), result_type.toC(), a.toC(), b.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 16
    pub fn newComparison(self: *Context, loc: Location, op: Comparison, a: *Rvalue, b: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_comparison(self.toC(), loc.toC(), @intFromEnum(op), a.toC(), b.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCall(self: *Context, loc: Location, func: *Function, args: []*Rvalue) *Rvalue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_slice = @ptrCast([]*Rvalue.corresponding_c_struct, args);
        const c_rvalue = c.gcc_jit_context_new_call(self.toC(), loc.toC(), func.toC(), @intCast(c_int, c_args_slice.len), c_args_slice.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCallThroughPtr(self: *Context, loc: Location, fn_ptr: *Rvalue, args: []*Rvalue) *Rvalue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_slice = @ptrCast([]*Rvalue.corresponding_c_struct, args);
        const c_rvalue = c.gcc_jit_context_new_call_through_ptr(self.toC(), loc.toC(), fn_ptr.toC(), @intCast(c_int, c_args_slice.len), c_args_slice.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCast(self: *Context, loc: Location, rvalue: *Rvalue, to_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context_new_cast(self.toC(), loc.toC(), rvalue.toC(), to_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 17
    pub fn newArrayAccess(self: *Context, loc: Location, ptr: *Rvalue, index: *Rvalue) *Lvalue {
        const c_lvalue = c.gcc_jit_context_new_array_access(self.toC(), loc.toC(), ptr.toC(), index.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // 18
    pub fn newChildContext(self: *Context) *Context {
        const c_context = c.gcc_jit_context_new_child_context(self.toC());
        return Context.fromC(c_context orelse unreachable);
    }
    pub fn dumpReproducerToFile(self: *Context, path: [:0]const u8) void {
        c.gcc_jit_context_dump_reproducer_to_file(self.toC(), path.ptr);
    }
    pub fn enableDump(self: *Context, dumpname: [:0]const u8, out_ptr: *[*:0]u8) void {
        c.gcc_jit_context_enable_dump(self.toC(), dumpname.ptr, out_ptr);
    }

    // ABI version 1
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 1) struct {
        pub fn addCommandLineOption(self: *Context, optname: [:0]const u8) void {
            c.gcc_jit_context_add_command_line_option(self.toC(), optname.ptr);
        }
    } else struct {};

    // ABI version 2
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 2) struct {
        pub fn setBoolAllowUnreachableBlocks(self: *Context, bool_value: bool) void {
            c.gcc_jit_context_set_bool_allow_unreachable_blocks(self.toC(), @intFromBool(bool_value));
        }
    } else struct {};

    // ABI version 3
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 3) struct {
        pub fn newCase(self: *Context, min_value: *Rvalue, max_value: *Rvalue, dest_block: *Block) error{NullCase}!*Case {
            const c_case = c.gcc_jit_context_new_case(self.toC(), min_value.toC(), max_value.toC(), dest_block.toC());
            return Case.fromC(c_case orelse return error.NullCase);
        }
    } else struct {};

    // ABI version 4
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 4) struct {
        pub fn getTimer(self: *Context) error{NullTimer}!*Timer {
            const c_timer = c.gcc_jit_context_get_timer(self.toC());
            return Timer.fromC(c_timer orelse return error.NullTimer);
        }
        pub fn setTimer(self: *Context, timer: *Timer) void {
            c.gcc_jit_context_set_timer(self.toC(), timer.toC());
        }
    } else struct {};

    // ABI version 5
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 5) struct {
        pub fn setBoolUseExternalDriver(self: *Context, bool_value: bool) void {
            c.gcc_jit_context_set_bool_use_external_driver(self.toC(), @intFromBool(bool_value));
        }
    } else struct {};

    // ABI version 10
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 10) struct {
        pub fn newRvalueFromVector(self: *Context, loc: Location, vec_type: *Type, elements: []*Rvalue) *Rvalue {
            const c_elements_slice = @ptrCast([]*Rvalue.corresponding_c_struct, elements);
            const c_rvalue = c.gcc_jit_context_new_rvalue_from_vector(self.toC(), loc.toC(), vec_type.toC(), c_elements_slice.len, c_elements_slice.ptr);
            return Rvalue.fromC(c_rvalue orelse unreachable);
        }
    } else struct {};

    // ABI version 11
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 11) struct {
        pub fn addDriverOption(self: *Context, optname: [:0]const u8) void {
            c.gcc_jit_context_add_driver_option(self.toC(), optname.ptr);
        }
    } else struct {};

    // ABI version 12
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 12) struct {
        pub fn newBitfield(self: *Context, loc: Location, bitfield_type: *Type, width: c_int, name: [:0]const u8) *Field {
            std.debug.assert(width > 0);

            const c_field = c.gcc_jit_context_new_bitfield(self.toC(), loc.toC(), bitfield_type.toC(), width, name.ptr);
            return Field.fromC(c_field orelse unreachable);
        }
    } else struct {};

    // ABI version 15
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 15) struct {
        pub fn addTopLevelAsm(self: *Context, loc: Location, asm_statements: [:0]const u8) void {
            c.gcc_jit_context_add_top_level_asm(self.toC(), loc.toC(), asm_statements.ptr);
        }
    } else struct {};

    // ABI version 19
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 19) struct {
        pub fn newArrayConstructor(self: *Context, loc: Location, array_type: *Type, values: []?*Rvalue) *Rvalue {
            const c_values_slice = @ptrCast([]?*Rvalue.corresponding_c_struct, values);
            const c_rvalue = c.gcc_jit_context_new_array_constructor(self.toC(), loc.toC(), array_type.toC(), c_values_slice.len, c_values_slice.ptr);
            return Rvalue.fromC(c_rvalue orelse unreachable);
        }
        pub fn newStructConstructor(self: *Context, loc: Location, struct_type: *Type, fields: []?*Field, values: []?*Rvalue) *Rvalue {
            const c_fields_slice = @ptrCast([]?*Field.corresponding_c_struct, fields);
            const c_values_slice = @ptrCast([]?*Rvalue.corresponding_c_struct, values);
            const c_rvalue = c.gcc_jit_context_new_struct_constructor(self.toC(), loc.toC(), struct_type.toC(), c_values_slice.len, c_fields_slice.ptr, c_values_slice.ptr);
            return Rvalue.fromC(c_rvalue orelse unreachable);
        }
        pub fn newUnionConstructor(self: *Context, loc: Location, union_type: *Type, field: ?*Field, value: ?*Rvalue) *Rvalue {
            const c_rvalue = c.gcc_jit_context_new_union_constructor(self.toC(), loc.toC(), union_type.toC(), if (field) |f| f.toC() else null, if (value) |v| v.toC() else null);
            return Rvalue.fromC(c_rvalue orelse unreachable);
        }
    } else struct {};

    // ABI version 21
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 21) struct {
        pub fn newBitcast(self: *Context, loc: Location, rvalue: *Rvalue, cast_type: *Type) *Rvalue {
            const c_rvalue = c.gcc_jit_context_new_bitcast(self.toC(), loc.toC(), rvalue.toC(), cast_type.toC());
            return Rvalue.fromC(c_rvalue orelse unreachable);
        }
    } else struct {};

    // ABI version 23
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 23) struct {
        pub fn setBoolPrintErrorsToStderr(self: *Context, enabled: bool) void {
            c.gcc_jit_context_set_bool_print_errors_to_stderr(self.toC(), @intFromBool(enabled));
        }
    } else struct {};
};

pub const Result = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_result;

    pub inline fn toC(self: *Result) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Result {
        return @ptrCast(*Result, c_struct);
    }

    // Functions itself
    // 1
    pub fn getCode(self: *Result, funcname: [:0]const u8) error{NullFunction}!*anyopaque {
        const c_code = c.gcc_jit_result_get_code(self.toC(), funcname.ptr);
        return c_code orelse return error.NullFunction;
    }
    pub fn getGlobal(self: *Result, name: [:0]const u8) error{NullGlobal}!*anyopaque {
        const c_global = c.gcc_jit_result_get_global(self.toC(), name.ptr);
        return c_global orelse return error.NullGlobal;
    }
    pub fn release(self: *Result) void {
        c.gcc_jit_result_release(self.toC());
    }
};

pub const Object = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_object;

    pub inline fn toC(self: *Object) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Object {
        return @ptrCast(*Object, c_struct);
    }

    // Functions itself
    // 1
    pub fn getContext(self: *Object) *Context {
        const c_context = c.gcc_jit_object_get_context(self.toC());
        return Context.fromC(c_context orelse unreachable);
    }
    pub fn getDebugString(self: *Object) ?[:0]const u8 {
        const c_string = c.gcc_jit_object_get_debug_string(self.toC());
        return std.mem.span(c_string);
    }
};

pub const Location = union(enum) {
    location: *corresponding_c_struct,
    no_location: void,

    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_location;

    pub inline fn toC(self: Location) ?*corresponding_c_struct {
        return switch (self) {
            .location => |loc| loc,
            .no_location => null,
        };
    }

    // Functions itself
    // 1
    pub fn asObject(self: Location) *Object {
        std.debug.assert(self == .location);

        const c_object = c.gcc_jit_location_as_object(self.toC() orelse unreachable);

        return Object.fromC(c_object orelse unreachable);
    }
};

pub const Type = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_type;

    pub inline fn toC(self: *Type) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Type {
        return @ptrCast(*Type, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Type) *Object {
        const c_object = c.gcc_jit_type_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }

    // 2
    pub fn getPointer(self: *Type) *Type {
        const c_type = c.gcc_jit_type_get_pointer(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getConst(self: *Type) *Type {
        const c_type = c.gcc_jit_type_get_const(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getVolatile(self: *Type) *Type {
        const c_type = c.gcc_jit_type_get_volatile(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }

    // ABI version 7
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 7) struct {
        pub fn getAligned(self: *Type, alignment_in_bytes: usize) *Type {
            std.debug.assert(std.math.isPowerOfTwo(alignment_in_bytes));

            const c_type = c.gcc_jit_type_get_aligned(self.toC(), alignment_in_bytes);
            return Type.fromC(c_type orelse unreachable);
        }
    } else struct {};

    // ABI version 8
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 8) struct {
        pub fn getVector(self: *Type, num_units: usize) *Type {
            std.debug.assert(std.math.isPowerOfTwo(num_units));

            const c_type = c.gcc_jit_type_get_vector(self.toC(), num_units);
            return Type.fromC(c_type orelse unreachable);
        }
    } else struct {};

    // ABI version 16
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 16) struct {
        pub fn dyncastArray(self: *Type) error{TypeIsNotArray}!*Type {
            const c_type = c.gcc_jit_type_dyncast_array(self.toC());
            return Type.fromC(c_type orelse return error.TypeIsNotArray);
        }
        pub fn isBool(self: *Type) bool {
            const c_bool = c.gcc_jit_type_is_bool(self.toC());
            return c_bool != 0;
        }
        pub fn isIntegral(self: *Type) bool {
            const c_bool = c.gcc_jit_type_is_integral(self.toC());
            return c_bool != 0;
        }
        pub fn isPointer(self: *Type) error{TypeIsNotPointer}!*Type {
            const c_type = c.gcc_jit_type_is_pointer(self.toC());
            return Type.fromC(c_type orelse return error.TypeIsNotPointer);
        }
        pub fn isStruct(self: *Type) error{TypeIsNotStruct}!*Struct {
            const c_struct = c.gcc_jit_type_is_struct(self.toC());
            return Struct.fromC(c_struct orelse return error.TypeIsNotStruct);
        }
        pub fn dyncastVector(self: *Type) error{TypeIsNotVector}!*VectorType {
            const c_vector_type = c.gcc_jit_type_dyncast_vector(self.toC());
            return VectorType.fromC(c_vector_type orelse return error.TypeIsNotVector);
        }
        pub fn unqualified(self: *Type) *Type {
            const c_type = c.gcc_jit_type_unqualified(self.toC());
            return Type.fromC(c_type orelse unreachable);
        }

        pub fn dyncastFunctionPtrType(self: *Type) error{TypeIsNotFunction}!*FunctionType {
            const c_function_type = c.gcc_jit_type_dyncast_function_ptr_type(self.toC());
            return FunctionType.fromC(c_function_type orelse return error.TypeIsNotFunction);
        }
    } else struct {};

    // ABI version 20
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 20) struct {
        pub fn compatibleWith(self: *Type, other_type: *Type) bool {
            const c_bool = c.gcc_jit_compatible_types(self.toC(), other_type.toC());
            return c_bool != 0;
        }

        pub fn getSize(self: *Type) error{TypeIsNotIntegerOrFloat}!usize {
            const c_ssize_t = c.gcc_jit_type_get_size(self.toC());
            if (c_ssize_t == -1) {
                return error.TypeIsNotIntegerOrFloat;
            } else {
                return @intCast(usize, c_ssize_t);
            }
        }
    } else struct {};
};

pub const Struct = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_struct;

    pub inline fn toC(self: *Struct) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Struct {
        return @ptrCast(*Struct, c_struct);
    }

    // Functions itself
    // 1
    pub fn asType(self: *Struct) *Type {
        return Type.fromC(c.gcc_jit_struct_as_type(self.toC()) orelse unreachable);
    }
    pub fn setFields(self: *Struct, loc: Location, fields: []*Field) void {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice = @ptrCast([]*Field.corresponding_c_struct, fields);

        c.gcc_jit_struct_set_fields(self.toC(), loc.toC(), @intCast(c_int, c_fields_slice.len), c_fields_slice.ptr);
    }

    // ABI version 16
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 16) struct {
        pub fn getField(self: *Struct, index: usize) *Field {
            const c_field = c.gcc_jit_struct_get_field(self.toC(), index);
            return Field.fromC(c_field orelse unreachable);
        }
        pub fn getFieldCount(self: *Struct) usize {
            return c.gcc_jit_struct_get_field_count(self.toC());
        }
    } else struct {};
};

pub const Field = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_field;

    pub inline fn toC(self: *Field) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Field {
        return @ptrCast(*Field, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Field) *Object {
        const c_object = c.gcc_jit_field_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
};

pub const Function = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_function;

    pub inline fn toC(self: *Function) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Function {
        return @ptrCast(*Function, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Function) *Object {
        const c_object = c.gcc_jit_function_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getParam(self: *Function, index: c_int) *Param {
        std.debug.assert(index >= 0);

        const c_param = c.gcc_jit_function_get_param(self.toC(), index);
        return Param.fromC(c_param orelse unreachable);
    }
    pub fn dumpToDot(self: *Function, path: [:0]const u8) void {
        c.gcc_jit_function_dump_to_dot(self.toC(), path.ptr);
    }

    // 2
    pub fn newBlock(self: *Function, Name: union(enum) { name: [:0]const u8, no_name }) *Block {
        const c_block = c.gcc_jit_function_new_block(self.toC(), if (Name == .name) Name.name.ptr else null);
        return Block.fromC(c_block orelse unreachable);
    }

    // 3
    pub fn newLocal(self: *Function, loc: Location, local_type: *Type, name: [:0]const u8) *Lvalue {
        const c_lvalue = c.gcc_jit_function_new_local(self.toC(), loc.toC(), local_type.toC(), name.ptr);
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // ABI version 9
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 9) struct {
        pub fn getVector(self: *Function, loc: Location) error{NullRvalue}!*Rvalue {
            const c_rvalue = c.gcc_jit_function_get_address(self.toC(), loc.toC());
            return Rvalue.fromC(c_rvalue orelse return error.NullRvalue);
        }
    } else struct {};

    // ABI version 16
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 16) struct {
        pub fn getReturnType(self: *Function) *Type {
            const c_type = c.gcc_jit_function_get_return_type(self.toC());
            return Type.fromC(c_type orelse unreachable);
        }
        pub fn getParamCount(self: *Function) usize {
            return c.gcc_jit_function_get_param_count(self.toC());
        }
    } else struct {};
};

pub const Block = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_block;

    pub inline fn toC(self: *Block) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Block {
        return @ptrCast(*Block, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Block) *Object {
        const c_object = c.gcc_jit_block_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getFunction(self: *Block) *Function {
        const c_function = c.gcc_jit_block_get_function(self.toC());
        return Function.fromC(c_function orelse unreachable);
    }

    // 2
    pub fn addEval(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_eval(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn addAssignment(self: *Block, loc: Location, lvalue: *Lvalue, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_assignment(self.toC(), loc.toC(), lvalue.toC(), rvalue.toC());
    }
    pub fn addAssignmentOp(self: *Block, loc: Location, lvalue: *Lvalue, op: BinaryOp, rvalue: *Rvalue) void {
        c.gcc_jit_block_add_assignment_op(self.toC(), loc.toC(), lvalue.toC(), @intFromEnum(op), rvalue.toC());
    }
    pub fn addComment(self: *Block, loc: Location, text: [:0]const u8) void {
        c.gcc_jit_block_add_comment(self.toC(), loc.toC(), text.ptr);
    }
    pub fn endWithConditional(self: *Block, loc: Location, boolval: *Rvalue, on_true: *Block, on_false: *Block) void {
        c.gcc_jit_block_end_with_conditional(self.toC(), loc.toC(), boolval.toC(), on_true.toC(), on_false.toC());
    }
    pub fn endWithJump(self: *Block, loc: Location, target: *Block) void {
        c.gcc_jit_block_end_with_jump(self.toC(), loc.toC(), target.toC());
    }
    pub fn endWithReturn(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block_end_with_return(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn endWithVoidReturn(self: *Block, loc: Location) void {
        c.gcc_jit_block_end_with_void_return(self.toC(), loc.toC());
    }

    // ABI version 3
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 3) struct {
        pub fn endWithSwitch(self: *Block, loc: Location, expr: *Rvalue, default_block: *Block, cases: []*Case) void {
            std.debug.assert(cases.len < std.math.maxInt(c_int));

            const c_cases_slice = @ptrCast([]*Case.corresponding_c_struct, cases);

            c.gcc_jit_block_end_with_switch(self.toC(), loc.toC(), expr.toC(), default_block.toC(), @intCast(c_int, c_cases_slice.len), c_cases_slice.ptr);
        }
    } else struct {};

    // ABI version 15
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 15) struct {
        pub fn addExtendedAsm(self: *Block, loc: Location, asm_template: [:0]const u8) error{NullExtendedAsm}!*ExtendedAsm {
            const c_extended_asm = c.gcc_jit_block_add_extended_asm(self.toC(), loc.toC(), asm_template.ptr);
            return ExtendedAsm.fromC(c_extended_asm orelse return error.NullExtendedAsm);
        }
        pub fn endWithExtendedAsmGoto(self: *Block, loc: Location, asm_template: [:0]const u8, goto_blocks: []*Block, FallthroughBlock: union(enum) { fallthrough_block: *Block, no_fallthrough_block: void }) *ExtendedAsm {
            std.debug.assert(goto_blocks.len < std.math.maxInt(c_int));

            const c_goto_blocks_slice = @ptrCast([]*Block.corresponding_c_struct, goto_blocks);
            const c_extended_asm = c.gcc_jit_block_end_with_extended_asm_goto(self.toC(), loc.toC(), asm_template.ptr, @intCast(c_int, c_goto_blocks_slice.len), c_goto_blocks_slice.ptr, if (FallthroughBlock == .fallthrough_block) FallthroughBlock.fallthrough_block.toC() else null);
            return ExtendedAsm.fromC(c_extended_asm orelse unreachable);
        }
    } else struct {};
};

pub const Rvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_rvalue;

    pub inline fn toC(self: *Rvalue) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Rvalue {
        return @ptrCast(*Rvalue, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Rvalue) *Object {
        const c_object = c.gcc_jit_rvalue_as_object(self.toC());

        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getType(self: *Rvalue) *Type {
        const c_type = c.gcc_jit_rvalue_get_type(self.toC());

        return Type.fromC(c_type orelse unreachable);
    }

    // 2
    /// self should be struct or union
    pub fn accessField(self: *Rvalue, loc: Location, field: *Field) *Rvalue {
        const c_rvalue = c.gcc_jit_rvalue_access_field(self.toC(), loc.toC(), field.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn dereferenceField(self: *Rvalue, loc: Location, field: *Field) *Lvalue {
        const c_lvalue = c.gcc_jit_rvalue_dereference_field(self.toC(), loc.toC(), field.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }
    pub fn dereference(self: *Rvalue, loc: Location) *Lvalue {
        const c_lvalue = c.gcc_jit_rvalue_dereference(self.toC(), loc.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // ABI version 6
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 6) struct {
        pub fn setBoolRequireTailCall(self: *Rvalue, require_tail_call: bool) void {
            c.gcc_jit_rvalue_set_bool_require_tail_call(self.toC(), @intFromBool(require_tail_call));
        }
    } else struct {};
};

pub const Lvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_lvalue;

    pub inline fn toC(self: *Lvalue) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Lvalue {
        return @ptrCast(*Lvalue, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Lvalue) *Object {
        const c_object = c.gcc_jit_lvalue_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn asRvalue(self: *Lvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_lvalue_as_rvalue(self.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 2
    /// when self is struct or union
    pub fn accessField(self: *Lvalue, loc: Location, field: *Field) *Lvalue {
        const c_lvalue = c.gcc_jit_lvalue_access_field(self.toC(), loc.toC(), field.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // 3
    pub fn getAddress(self: *Lvalue, loc: Location) *Rvalue {
        const c_rvalue = c.gcc_jit_lvalue_get_address(self.toC(), loc.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // ABI version 22
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 22) struct {
        pub fn setRegisterName(self: *Lvalue, reg_name: [:0]const u8) void {
            c.gcc_jit_lvalue_set_register_name(self.toC(), reg_name.ptr);
        }
    } else struct {};

    // ABI version 24
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 24) struct {
        pub fn setAlignment(self: *Lvalue, bytes: c_uint) void {
            std.debug.assert(std.math.isPowerOfTwo(bytes));
            c.gcc_jit_lvalue_set_alignment(self.toC(), bytes);
        }
        pub fn getAlignment(self: *Lvalue) c_uint {
            return c.gcc_jit_lvalue_get_alignment(self.toC());
        }
    } else struct {};
};

// doesn't exist in bindings, but I decided to add it
// as distinct from Lvalue type
pub const GlobalLvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = Lvalue.corresponding_c_struct;

    pub inline fn toC(self: *GlobalLvalue) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *GlobalLvalue {
        return @ptrCast(*GlobalLvalue, c_struct);
    }

    pub inline fn toLvalue(self: *GlobalLvalue) *Lvalue {
        return Lvalue.fromC(self.toC());
    }

    // Functions itself
    // 1

    // ABI version 14
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 14) struct {
        pub fn setInitializer(self: *GlobalLvalue, blob: *const anyopaque, num_bytes: usize) *GlobalLvalue {
            const c_global_lvalue = c.gcc_jit_global_set_initializer(self.toC(), blob, num_bytes);
            return GlobalLvalue.fromC(c_global_lvalue orelse unreachable);
        }
    } else struct {};

    // ABI version 17
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 17) struct {
        pub fn setThreadLocalStorageModel(self: *GlobalLvalue, model: ThreadLocalStorageModel) void {
            c.gcc_jit_lvalue_set_tls_model(self.toC(), @intFromEnum(model));
        }
    } else struct {};

    // ABI version 18
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 18) struct {
        pub fn setLinkSection(self: *GlobalLvalue, section_name: [:0]const u8) void {
            c.gcc_jit_lvalue_set_link_section(self.toC(), section_name.ptr);
        }
    } else struct {};

    // ABI version 19
    pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 19) struct {
        pub fn setInitializerRvalue(self: *GlobalLvalue, init_value: *Rvalue) error{NullGlobalLvalue}!*GlobalLvalue {
            const c_global_lvalue = c.gcc_jit_global_set_initializer_rvalue(self.toC(), init_value.toC());
            return GlobalLvalue.fromC(c_global_lvalue orelse return error.NullGlobalLvalue);
        }
    } else struct {};
};

pub const Param = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_param;

    pub inline fn toC(self: *Param) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Param {
        return @ptrCast(*Param, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Param) *Object {
        const c_object = c.gcc_jit_param_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn asLvalue(self: *Param) *Lvalue {
        const c_lvalue = c.gcc_jit_param_as_lvalue(self.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }
    pub fn asRvalue(self: *Param) *Rvalue {
        const c_rvalue = c.gcc_jit_param_as_rvalue(self.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
};

// ABI version 3
pub const Case = if (LIBGCCJIT_ABI_VERSION >= 3) opaque {
    // Helpers to translate rfom and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_case;

    pub inline fn toC(self: *Case) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Case {
        return @ptrCast(*Case, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Case) *Object {
        const c_object = c.gcc_jit_case_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
} else opaque {};

// ABI version 4
pub const Timer = if (LIBGCCJIT_ABI_VERSION >= 4) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_timer;

    pub inline fn toC(self: *Timer) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Timer {
        return @ptrCast(*Timer, c_struct);
    }

    // Functions itself
    // 1
    pub fn new() error{NullTimer}!*Timer {
        const c_timer = c.gcc_jit_timer_new();
        return Timer.fromC(c_timer orelse return error.NullTimer);
    }
    pub fn release(self: *Timer) void {
        c.gcc_jit_timer_release(self.toC());
    }
    pub fn push(self: *Timer, item_name: [:0]const u8) void {
        c.gcc_jit_timer_push(self.toC(), item_name.ptr);
    }
    pub fn pop(self: *Timer, item_name: ?[:0]const u8) void {
        c.gcc_jit_timer_pop(self.toC(), if (item_name) |_item_name| _item_name.ptr else null);
    }
    pub fn print(self: *Timer, f_out: *std.c.FILE) void {
        c.gcc_jit_timer_print(self.toC(), f_out);
    }
} else opaque {};

// ABI version 13
pub usingnamespace if (LIBGCCJIT_ABI_VERSION >= 13) struct {
    pub fn getVersion() std.SemanticVersion {
        const major_version = @intCast(c_uint, c.gcc_jit_version_major());
        const minor_version = @intCast(c_uint, c.gcc_jit_version_minor());
        const patchlevel_version = @intCast(c_uint, c.gcc_jit_version_patchlevel());

        const semver = std.SemanticVersion{ .major = major_version, .minor = minor_version, .patch = patchlevel_version };
        return semver;
    }
} else struct {};

// ABI version 15
pub const ExtendedAsm = if (LIBGCCJIT_ABI_VERSION >= 15) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_extended_asm;

    pub inline fn toC(self: *ExtendedAsm) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *ExtendedAsm {
        return @ptrCast(*ExtendedAsm, c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *ExtendedAsm) *Object {
        const c_object = c.gcc_jit_extended_asm_as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn setVolatileFlag(self: *ExtendedAsm, flag: bool) void {
        c.gcc_jit_extended_asm_set_volatile_flag(self.toC(), @intFromBool(flag));
    }
    pub fn setInlineFlag(self: *ExtendedAsm, flag: bool) void {
        c.gcc_jit_extended_asm_set_inline_flag(self.toC(), @intFromBool(flag));
    }
    pub fn addOutputOperand(self: *ExtendedAsm, asm_symbolic_name: ?[:0]const u8, constraint: [:0]const u8, dest: *Lvalue) void {
        c.gcc_jit_extended_asm_add_output_operand(self.toC(), if (asm_symbolic_name) |n| n.ptr else null, constraint.ptr, dest.toC());
    }
    pub fn addInputOperand(self: *ExtendedAsm, asm_symbolic_name: ?[:0]const u8, constraint: [:0]const u8, src: *Rvalue) void {
        c.gcc_jit_extended_asm_add_input_operand(self.toC(), if (asm_symbolic_name) |n| n.ptr else null, constraint.ptr, src.toC());
    }
    pub fn addClobber(self: *ExtendedAsm, victim: [:0]const u8) void {
        c.gcc_jit_extended_asm_add_clobber(self.toC(), victim.ptr);
    }
} else opaque {};

// ABI version 16
pub const FunctionType = if (LIBGCCJIT_ABI_VERSION >= 16) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_function_type;

    pub inline fn toC(self: *FunctionType) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *FunctionType {
        return @ptrCast(*FunctionType, c_struct);
    }

    // Functions itself
    // 1
    pub fn getReturnType(self: *FunctionType) *Type {
        const c_type = c.gcc_jit_function_type_get_return_type(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getParamCount(self: *FunctionType) usize {
        return c.gcc_jit_function_type_get_param_count(self.toC());
    }
    pub fn getParamType(self: *FunctionType, index: usize) *Type {
        const c_type = c.gcc_jit_function_type_get_param_type(self.toC(), index);
        return Type.fromC(c_type orelse unreachable);
    }
} else opaque {};

// ABI version 16
pub const VectorType = if (LIBGCCJIT_ABI_VERSION >= 16) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_vector_type;

    pub inline fn toC(self: *VectorType) *corresponding_c_struct {
        return @ptrCast(*corresponding_c_struct, self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *VectorType {
        return @ptrCast(*VectorType, c_struct);
    }

    // Functions itself
    // 1
    pub fn getNumUnits(self: *VectorType) usize {
        return c.gcc_jit_vector_type_get_num_units(self.toC());
    }
    pub fn getElementType(self: *VectorType) *Type {
        const c_type = c.gcc_jit_vector_type_get_element_type(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
} else opaque {};

// Now enums!
pub const StringOption = enum(c.enum_gcc_jit_str_option) {
    program_name = c.GCC_JIT_STR_OPTION_PROGNAME,
};
pub const IntOption = enum(c.enum_gcc_jit_int_option) {
    optimization_level = c.GCC_JIT_INT_OPTION_OPTIMIZATION_LEVEL,
};
pub const BoolOption = enum(c.enum_gcc_jit_bool_option) {
    debuginfo = c.GCC_JIT_BOOL_OPTION_DEBUGINFO,
    dump_initial_tree = c.GCC_JIT_BOOL_OPTION_DUMP_INITIAL_TREE,
    dump_initial_gimple = c.GCC_JIT_BOOL_OPTION_DUMP_INITIAL_GIMPLE,
    dump_generated_code = c.GCC_JIT_BOOL_OPTION_DUMP_GENERATED_CODE,
    dump_summary = c.GCC_JIT_BOOL_OPTION_DUMP_SUMMARY,
    dump_everything = c.GCC_JIT_BOOL_OPTION_DUMP_EVERYTHING,
    selfcheck_gc = c.GCC_JIT_BOOL_OPTION_SELFCHECK_GC,
    keep_intermediates = c.GCC_JIT_BOOL_OPTION_KEEP_INTERMEDIATES,
};

pub const OutputKind = enum(c.enum_gcc_jit_output_kind) {
    assembler = c.GCC_JIT_OUTPUT_KIND_ASSEMBLER,
    object_file = c.GCC_JIT_OUTPUT_KIND_OBJECT_FILE,
    dynamic_library = c.GCC_JIT_OUTPUT_KIND_DYNAMIC_LIBRARY,
    executable = c.GCC_JIT_OUTPUT_KIND_EXECUTABLE,
};

pub const Types = blk: {
    const types_base_enum = enum(c.enum_gcc_jit_types) {
        void = c.GCC_JIT_TYPE_VOID,
        void_ptr = c.GCC_JIT_TYPE_VOID_PTR,

        bool = c.GCC_JIT_TYPE_BOOL,

        char = c.GCC_JIT_TYPE_CHAR,
        signed_char = c.GCC_JIT_TYPE_SIGNED_CHAR,
        unsigned_char = c.GCC_JIT_TYPE_UNSIGNED_CHAR,

        short = c.GCC_JIT_TYPE_SHORT,
        unsigned_short = c.GCC_JIT_TYPE_UNSIGNED_SHORT,

        int = c.GCC_JIT_TYPE_INT,
        unsigned_int = c.GCC_JIT_TYPE_UNSIGNED_INT,

        long = c.GCC_JIT_TYPE_LONG,
        unsigned_long = c.GCC_JIT_TYPE_UNSIGNED_LONG,
        long_long = c.GCC_JIT_TYPE_LONG_LONG,
        unsigned_long_long = c.GCC_JIT_TYPE_UNSIGNED_LONG_LONG,

        float = c.GCC_JIT_TYPE_FLOAT,
        double = c.GCC_JIT_TYPE_DOUBLE,
        long_double = c.GCC_JIT_TYPE_LONG_DOUBLE,

        const_char_ptr = c.GCC_JIT_TYPE_CONST_CHAR_PTR,

        // c lib types
        size_t = c.GCC_JIT_TYPE_SIZE_T,
        file_ptr = c.GCC_JIT_TYPE_FILE_PTR,

        complex_float = c.GCC_JIT_TYPE_COMPLEX_FLOAT,
        complex_double = c.GCC_JIT_TYPE_COMPLEX_DOUBLE,
        complex_long_double = c.GCC_JIT_TYPE_COMPLEX_LONG_DOUBLE,
    };
    // ABI version 20
    const abi_20_append_enum = if (LIBGCCJIT_ABI_VERSION >= 20) enum(c.enum_gcc_jit_types) {
        uint8_t = c.GCC_JIT_TYPE_UINT8_T,
        uint16_t = c.GCC_JIT_TYPE_UINT16_T,
        uint32_t = c.GCC_JIT_TYPE_UINT32_T,
        uint64_t = c.GCC_JIT_TYPE_UINT64_T,
        uint128_t = c.GCC_JIT_TYPE_UINT128_T,

        int8_t = c.GCC_JIT_TYPE_INT8_T,
        int16_t = c.GCC_JIT_TYPE_INT16_T,
        int32_t = c.GCC_JIT_TYPE_INT32_T,
        int64_t = c.GCC_JIT_TYPE_INT64_T,
        int128_t = c.GCC_JIT_TYPE_INT128_T,
    } else enum(c.enum_gcc_jit_types) {};

    const Types_typeInfo = ti: {
        var T = @typeInfo(types_base_enum);
        T.Enum.fields = (T.Enum.fields ++ @typeInfo(abi_20_append_enum).Enum.fields);
        break :ti T;
    };

    break :blk @Type(Types_typeInfo);
};

pub const FunctionKind = enum(c.enum_gcc_jit_function_kind) {
    exported = c.GCC_JIT_FUNCTION_EXPORTED,
    internal = c.GCC_JIT_FUNCTION_INTERNAL,
    imported = c.GCC_JIT_FUNCTION_IMPORTED,
    always_inline = c.GCC_JIT_FUNCTION_ALWAYS_INLINE,
};

pub const ThreadLocalStorageModel = enum(c.enum_gcc_jit_tls_model) {
    none = c.GCC_JIT_TLS_MODEL_NONE,
    global_dynamic = c.GCC_JIT_TLS_MODEL_GLOBAL_DYNAMIC,
    local_dynamic = c.GCC_JIT_TLS_MODEL_LOCAL_DYNAMIC,
    initial_exec = c.GCC_JIT_TLS_MODEL_INITIAL_EXEC,
    local_exec = c.GCC_JIT_TLS_MODEL_LOCAL_EXEC,
};

pub const GlobalKind = enum(c.enum_gcc_jit_global_kind) {
    exported = c.GCC_JIT_GLOBAL_EXPORTED,
    internal = c.GCC_JIT_GLOBAL_INTERNAL,
    imported = c.GCC_JIT_GLOBAL_IMPORTED,
};

pub const UnaryUp = enum(c.enum_gcc_jit_unary_op) {
    minus = c.GCC_JIT_UNARY_OP_MINUS,
    bitwise_negate = c.GCC_JIT_UNARY_OP_BITWISE_NEGATE,
    logical_negate = c.GCC_JIT_UNARY_OP_LOGICAL_NEGATE,
    abs = c.GCC_JIT_UNARY_OP_ABS,
};

pub const BinaryOp = enum(c.enum_gcc_jit_binary_op) {
    plus = c.GCC_JIT_BINARY_OP_PLUS,
    minus = c.GCC_JIT_BINARY_OP_MINUS,
    mult = c.GCC_JIT_BINARY_OP_MULT,
    divide = c.GCC_JIT_BINARY_OP_DIVIDE,
    modulo = c.GCC_JIT_BINARY_OP_MODULO,

    bitwise_and = c.GCC_JIT_BINARY_OP_BITWISE_AND,
    bitwise_xor = c.GCC_JIT_BINARY_OP_BITWISE_XOR,
    bitwise_or = c.GCC_JIT_BINARY_OP_BITWISE_OR,

    logical_and = c.GCC_JIT_BINARY_OP_LOGICAL_AND,
    logical_or = c.GCC_JIT_BINARY_OP_LOGICAL_OR,

    left_shift = c.GCC_JIT_BINARY_OP_LSHIFT,
    right_shift = c.GCC_JIT_BINARY_OP_RSHIFT,
};

pub const Comparison = enum(c.enum_gcc_jit_comparison) {
    equals = c.GCC_JIT_COMPARISON_EQ,
    not_equals = c.GCC_JIT_COMPARISON_NE,
    less_than = c.GCC_JIT_COMPARISON_LT,
    less_than_or_equals = c.GCC_JIT_COMPARISON_LE,
    greater_than = c.GCC_JIT_COMPARISON_GT,
    greater_than_or_equals = c.GCC_JIT_COMPARISON_GE,
};

test {
    std.testing.refAllDeclsRecursive(@This());
}
