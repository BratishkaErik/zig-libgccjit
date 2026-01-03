// SPDX-FileCopyrightText: 2023 Eric Joldasov
//
// SPDX-License-Identifier: GPL-3.0-or-later

// TODO:
// Add docs (like in "bindings.zig") and checks here, review returns here

const std = @import("std");
const options = @import("options");
const c = @import("raw_bindings");

pub const Context = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_context;

    pub inline fn toC(self: *Context) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Context {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn acquire() error{NullContext}!*Context {
        const c_context = c.gcc_jit_context.acquire();
        return Context.fromC(c_context orelse return error.NullContext);
    }
    pub fn release(self: *Context) void {
        c.gcc_jit_context.release(self.toC());
    }

    // 2
    pub fn setStringOption(self: *Context, option: StringOption, value: ?[:0]const u8) void {
        c.gcc_jit_context.set_str_option(self.toC(), @intFromEnum(option), if (value) |val| val.ptr else null);
    }
    pub fn setIntOption(self: *Context, option: IntOption, value: c_int) void {
        c.gcc_jit_context.set_int_option(self.toC(), @intFromEnum(option), value);
    }
    pub fn setBoolOption(self: *Context, option: BoolOption, value: bool) void {
        c.gcc_jit_context.set_bool_option(self.toC(), @intFromEnum(option), @intFromBool(value));
    }

    // 3
    pub fn compile(self: *Context) error{NullResult}!*Result {
        const c_result = c.gcc_jit_context.compile(self.toC());
        return Result.fromC(c_result orelse return error.NullResult);
    }

    // 4
    pub fn compileToFile(self: *Context, output_kind: OutputKind, output_path: [:0]const u8) void {
        c.gcc_jit_context.compile_to_file(self.toC(), @intFromEnum(output_kind), output_path.ptr);
    }
    pub fn dumpToFile(self: *Context, path: [:0]const u8, update_locations: enum(u1) { no_update_location = 0, update_locations = 1 }) void {
        c.gcc_jit_context.dump_to_file(self.toC(), path.ptr, @intFromEnum(update_locations));
    }

    // 5
    /// for now flags and verbosity must be 0
    pub fn setLogfile(self: *Context, logfile: *std.c.FILE, flags: c_int, verbosity: c_int) void {
        std.debug.assert(flags == 0 and verbosity == 0);

        c.gcc_jit_context.set_logfile(self.toC(), logfile, flags, verbosity);
    }
    pub fn getFirstError(self: *Context) ?[:0]const u8 {
        const c_string = c.gcc_jit_context.get_first_error(self.toC());
        return std.mem.span(c_string);
    }
    pub fn getLastError(self: *Context) ?[:0]const u8 {
        const c_string = c.gcc_jit_context.get_last_error(self.toC());
        return std.mem.span(c_string);
    }

    // 6
    pub fn newLocation(self: *Context, filename: [:0]const u8, line: c_int, column: c_int) Location {
        std.debug.assert(line >= 0 and column >= 0);

        const c_location = c.gcc_jit_context.new_location(self.toC(), filename.ptr, line, column);
        return Location{ .location = c_location orelse return .no_location };
    }

    // 7
    pub fn getType(self: *Context, jit_type: Types) *Type {
        const c_type = c.gcc_jit_context.get_type(self.toC(), @intFromEnum(jit_type));
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getIntType(self: *Context, num_bytes: c_int, is_signed: enum(u1) { unsigned = 0, signed = 1 }) *Type {
        const c_type = c.gcc_jit_context.get_int_type(self.toC(), num_bytes, @intFromEnum(is_signed));
        return Type.fromC(c_type orelse unreachable);
    }

    // 8
    pub fn newArrayType(self: *Context, loc: Location, element_type: *Type, num_elements: c_int) *Type {
        const c_type = c.gcc_jit_context.new_array_type(self.toC(), loc.toC(), element_type.toC(), num_elements);
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newField(self: *Context, loc: Location, field_type: *Type, name: [:0]const u8) *Field {
        const c_field = c.gcc_jit_context.new_field(self.toC(), loc.toC(), field_type.toC(), name.ptr);
        return Field.fromC(c_field orelse unreachable);
    }

    // 9
    pub fn newStructType(self: *Context, loc: Location, name: [:0]const u8, fields: []*Field) *Struct {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice: []*Field.corresponding_c_struct = @ptrCast(fields);
        const c_struct = c.gcc_jit_context.new_struct_type(self.toC(), loc.toC(), name.ptr, @intCast(c_fields_slice.len), c_fields_slice.ptr);
        return Struct.fromC(c_struct orelse unreachable);
    }
    pub fn newOpaqueStruct(self: *Context, loc: Location, name: [:0]const u8) *Struct {
        const c_struct = c.gcc_jit_context.new_opaque_struct(self.toC(), loc.toC(), name.ptr);
        return Struct.fromC(c_struct orelse unreachable);
    }

    // 10
    pub fn newUnionType(self: *Context, loc: Location, name: [:0]const u8, fields: []*Field) *Type {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice: []*Field.corresponding_c_struct = @ptrCast(fields);
        const c_type = c.gcc_jit_context.new_union_type(self.toC(), loc.toC(), name.ptr, @intCast(c_fields_slice.len), c_fields_slice.ptr);
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newFunctionPtrType(self: *Context, loc: Location, return_type: *Type, param_types: []*Type, is_variadic: enum(u1) { not_variadic = 0, variadic = 1 }) *Type {
        std.debug.assert(param_types.len < std.math.maxInt(c_int));

        const c_param_types_slice: []*Type.corresponding_c_struct = @ptrCast(param_types);
        const c_type = c.gcc_jit_context.new_function_ptr_type(self.toC(), loc.toC(), return_type.toC(), @intCast(c_param_types_slice.len), c_param_types_slice.ptr, @intFromEnum(is_variadic));
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn newParam(self: *Context, loc: Location, param_type: *Type, name: [:0]const u8) *Param {
        //param_type not void
        const c_param = c.gcc_jit_context.new_param(self.toC(), loc.toC(), param_type.toC(), name.ptr);
        return Param.fromC(c_param orelse unreachable);
    }

    // 11
    pub fn newFunction(self: *Context, loc: Location, kind: FunctionKind, return_type: *Type, name: [:0]const u8, params: []*Param, is_variadic: enum(u1) { not_variadic = 0, variadic = 1 }) *Function {
        std.debug.assert(params.len < std.math.maxInt(c_int));

        const c_params_slice: []*Param.corresponding_c_struct = @ptrCast(params);
        const c_function = c.gcc_jit_context.new_function(self.toC(), loc.toC(), @intFromEnum(kind), return_type.toC(), name.ptr, @intCast(c_params_slice.len), c_params_slice.ptr, @intFromEnum(is_variadic));
        return Function.fromC(c_function orelse unreachable);
    }
    pub fn getBuiltinFunction(self: *Context, name: [:0]const u8) *Function {
        const c_function = c.gcc_jit_context.get_builtin_function(self.toC(), name.ptr);
        return Function.fromC(c_function orelse unreachable);
    }

    // 12
    pub fn newGlobal(self: *Context, loc: Location, kind: GlobalKind, global_type: *Type, name: [:0]const u8) *GlobalLvalue {
        const c_global_lvalue = c.gcc_jit_context.new_global(self.toC(), loc.toC(), @intFromEnum(kind), global_type.toC(), name.ptr);
        return GlobalLvalue.fromC(c_global_lvalue orelse unreachable);
    }

    // 13
    pub fn newRvalueFromInt(self: *Context, numeric_type: *Type, value: c_int) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_rvalue_from_int(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromLong(self: *Context, numeric_type: *Type, value: c_long) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_rvalue_from_long(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn zero(self: *Context, numeric_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context.zero(self.toC(), numeric_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn one(self: *Context, numeric_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context.one(self.toC(), numeric_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromDouble(self: *Context, numeric_type: *Type, value: f64) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_rvalue_from_double(self.toC(), numeric_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newRvalueFromPtr(self: *Context, pointer_type: *Type, value: ?*anyopaque) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_rvalue_from_ptr(self.toC(), pointer_type.toC(), value);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn nullPointer(self: *Context, pointer_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context.null(self.toC(), pointer_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newStringLiteral(self: *Context, value: [:0]const u8) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_string_literal(self.toC(), value.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 14
    pub fn newUnaryOp(self: *Context, loc: Location, op: UnaryUp, result_type: *Type, rvalue: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_unary_op(self.toC(), loc.toC(), @intFromEnum(op), result_type.toC(), rvalue.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 15
    pub fn newBinaryOp(self: *Context, loc: Location, op: BinaryOp, result_type: *Type, a: *Rvalue, b: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_binary_op(self.toC(), loc.toC(), @intFromEnum(op), result_type.toC(), a.toC(), b.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 16
    pub fn newComparison(self: *Context, loc: Location, op: Comparison, a: *Rvalue, b: *Rvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_comparison(self.toC(), loc.toC(), @intFromEnum(op), a.toC(), b.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCall(self: *Context, loc: Location, func: *Function, args: []*Rvalue) *Rvalue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_slice: []*Rvalue.corresponding_c_struct = @ptrCast(args);
        const c_rvalue = c.gcc_jit_context.new_call(self.toC(), loc.toC(), func.toC(), @intCast(c_args_slice.len), c_args_slice.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCallThroughPtr(self: *Context, loc: Location, fn_ptr: *Rvalue, args: []*Rvalue) *Rvalue {
        std.debug.assert(args.len < std.math.maxInt(c_int));

        const c_args_slice: []*Rvalue.corresponding_c_struct = @ptrCast(args);
        const c_rvalue = c.gcc_jit_context.new_call_through_ptr(self.toC(), loc.toC(), fn_ptr.toC(), @intCast(c_args_slice.len), c_args_slice.ptr);
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn newCast(self: *Context, loc: Location, rvalue: *Rvalue, to_type: *Type) *Rvalue {
        const c_rvalue = c.gcc_jit_context.new_cast(self.toC(), loc.toC(), rvalue.toC(), to_type.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 17
    pub fn newArrayAccess(self: *Context, loc: Location, ptr: *Rvalue, index: *Rvalue) *Lvalue {
        const c_lvalue = c.gcc_jit_context.new_array_access(self.toC(), loc.toC(), ptr.toC(), index.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // 18
    pub fn newChildContext(self: *Context) *Context {
        const c_context = c.gcc_jit_context.new_child_context(self.toC());
        return Context.fromC(c_context orelse unreachable);
    }
    pub fn dumpReproducerToFile(self: *Context, path: [:0]const u8) void {
        c.gcc_jit_context.dump_reproducer_to_file(self.toC(), path.ptr);
    }
    pub fn enableDump(self: *Context, dumpname: [:0]const u8, out_ptr: *[*:0]u8) void {
        c.gcc_jit_context.enable_dump(self.toC(), dumpname.ptr, out_ptr);
    }

    // ABI version 1
    pub const addCommandLineOption =
        if (options.abi_version >= 1)
            struct {
                pub fn f(self: *Context, optname: [:0]const u8) void {
                    c.gcc_jit_context.add_command_line_option(self.toC(), optname.ptr);
                }
            }.f
        else
            @compileError("addCommandLineOption is unavailable");

    // ABI version 2
    pub const setBoolAllowUnreachableBlocks =
        if (options.abi_version >= 2)
            struct {
                pub fn f(self: *Context, bool_value: bool) void {
                    c.gcc_jit_context.set_bool_allow_unreachable_blocks(self.toC(), @intFromBool(bool_value));
                }
            }.f
        else
            @compileError("setBoolAllowUnreachableBlocks is unavailable");

    // ABI version 3
    pub const newCase =
        if (options.abi_version >= 3)
            struct {
                pub fn f(self: *Context, min_value: *Rvalue, max_value: *Rvalue, dest_block: *Block) error{NullCase}!*Case {
                    const c_case = c.gcc_jit_context.new_case(self.toC(), min_value.toC(), max_value.toC(), dest_block.toC());
                    return Case.fromC(c_case orelse return error.NullCase);
                }
            }.f
        else
            @compileError("newCase is unavailable");

    // ABI version 4
    pub const getTimer =
        if (options.abi_version >= 4)
            struct {
                pub fn f(self: *Context) error{NullTimer}!*Timer {
                    const c_timer = c.gcc_jit_context.get_timer(self.toC());
                    return Timer.fromC(c_timer orelse return error.NullTimer);
                }
            }.f
        else
            @compileError("getTimer is unavailable");
    pub const setTimer =
        if (options.abi_version >= 4)
            struct {
                pub fn f(self: *Context, timer: *Timer) void {
                    c.gcc_jit_context.set_timer(self.toC(), timer.toC());
                }
            }.f
        else
            @compileError("setTimer is unavailable");

    // ABI version 5
    pub const setBoolUseExternalDriver =
        if (options.abi_version >= 5)
            struct {
                pub fn f(self: *Context, bool_value: bool) void {
                    c.gcc_jit_context.set_bool_use_external_driver(self.toC(), @intFromBool(bool_value));
                }
            }.f
        else
            @compileError("setBoolUseExternalDriver is unavailable");

    // ABI version 10
    pub const newRvalueFromVector =
        if (options.abi_version >= 10)
            struct {
                pub fn f(self: *Context, loc: Location, vec_type: *Type, elements: []*Rvalue) *Rvalue {
                    const c_elements_slice: []*Rvalue.corresponding_c_struct = @ptrCast(elements);
                    const c_rvalue = c.gcc_jit_context.new_rvalue_from_vector(self.toC(), loc.toC(), vec_type.toC(), c_elements_slice.len, c_elements_slice.ptr);
                    return Rvalue.fromC(c_rvalue orelse unreachable);
                }
            }.f
        else
            @compileError("newRvalueFromVector is unavailable");

    // ABI version 11
    pub const addDriverOption =
        if (options.abi_version >= 11)
            struct {
                pub fn f(self: *Context, optname: [:0]const u8) void {
                    c.gcc_jit_context.add_driver_option(self.toC(), optname.ptr);
                }
            }.f
        else
            @compileError("addDriverOption is unavailable");

    // ABI version 12
    pub const newBitfield =
        if (options.abi_version >= 12)
            struct {
                pub fn f(self: *Context, loc: Location, bitfield_type: *Type, width: c_int, name: [:0]const u8) *Field {
                    std.debug.assert(width > 0);

                    const c_field = c.gcc_jit_context.new_bitfield(self.toC(), loc.toC(), bitfield_type.toC(), width, name.ptr);
                    return Field.fromC(c_field orelse unreachable);
                }
            }.f
        else
            @compileError("newBitfield is unavailable");

    // ABI version 15
    pub const addTopLevelAsm =
        if (options.abi_version >= 15)
            struct {
                pub fn f(self: *Context, loc: Location, asm_statements: [:0]const u8) void {
                    c.gcc_jit_context.add_top_level_asm(self.toC(), loc.toC(), asm_statements.ptr);
                }
            }.f
        else
            @compileError("addTopLevelAsm is unavailable");

    // ABI version 19
    pub const newArrayConstructor =
        if (options.abi_version >= 19)
            struct {
                pub fn f(self: *Context, loc: Location, array_type: *Type, values: []?*Rvalue) *Rvalue {
                    const c_values_slice: []?*Rvalue.corresponding_c_struct = @ptrCast(values);
                    const c_rvalue = c.gcc_jit_context.new_array_constructor(self.toC(), loc.toC(), array_type.toC(), c_values_slice.len, c_values_slice.ptr);
                    return Rvalue.fromC(c_rvalue orelse unreachable);
                }
            }.f
        else
            @compileError("newArrayConstructor is unavailable");
    pub const newStructConstructor =
        if (options.abi_version >= 19)
            struct {
                pub fn f(self: *Context, loc: Location, struct_type: *Type, fields: []?*Field, values: []?*Rvalue) *Rvalue {
                    const c_fields_slice: []?*Field.corresponding_c_struct = @ptrCast(fields);
                    const c_values_slice: []?*Rvalue.corresponding_c_struct = @ptrCast(values);
                    const c_rvalue = c.gcc_jit_context.new_struct_constructor(self.toC(), loc.toC(), struct_type.toC(), c_values_slice.len, c_fields_slice.ptr, c_values_slice.ptr);
                    return Rvalue.fromC(c_rvalue orelse unreachable);
                }
            }.f
        else
            @compileError("newStructConstructor is unavailable");
    pub const newUnionConstructor =
        if (options.abi_version >= 19)
            struct {
                pub fn f(self: *Context, loc: Location, union_type: *Type, field: ?*Field, value: ?*Rvalue) *Rvalue {
                    const c_rvalue = c.gcc_jit_context.new_union_constructor(self.toC(), loc.toC(), union_type.toC(), if (field) |fld| fld.toC() else null, if (value) |v| v.toC() else null);
                    return Rvalue.fromC(c_rvalue orelse unreachable);
                }
            }.f
        else
            @compileError("newUnionConstructor is unavailable");

    // ABI version 21
    pub const newBitcast =
        if (options.abi_version >= 21)
            struct {
                pub fn f(self: *Context, loc: Location, rvalue: *Rvalue, cast_type: *Type) *Rvalue {
                    const c_rvalue = c.gcc_jit_context.new_bitcast(self.toC(), loc.toC(), rvalue.toC(), cast_type.toC());
                    return Rvalue.fromC(c_rvalue orelse unreachable);
                }
            }.f
        else
            @compileError("newBitcast is unavailable");

    // ABI version 23
    pub const setBoolPrintErrorsToStderr =
        if (options.abi_version >= 23)
            struct {
                pub fn f(self: *Context, enabled: bool) void {
                    c.gcc_jit_context.set_bool_print_errors_to_stderr(self.toC(), @intFromBool(enabled));
                }
            }.f
        else
            @compileError("setBoolPrintErrorsToStderr is unavailable");

    pub const newSizeOf =
        if (options.abi_version >= 27)
            struct {
                pub fn f(self: *Context, @"type": *Type) *Rvalue {
                    const c_rvalue = c.gcc_jit_context.new_sizeof(self.toC(), @"type".toC());
                    return Rvalue.fromC(c_rvalue.?);
                }
            }.f
        else
            @compileError("newSizeOf is unavailable");

    pub const newAlignOf =
        if (options.abi_version >= 28)
            struct {
                pub fn f(self: *Context, @"type": *Type) *Rvalue {
                    const c_rvalue = c.gcc_jit_context.new_alignof(self.toC(), @"type".toC());
                    return Rvalue.fromC(c_rvalue.?);
                }
            }.f
        else
            @compileError("newAlignOf is unavailable");
};

pub const Result = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_result;

    pub inline fn toC(self: *Result) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Result {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn getCode(self: *Result, funcname: [:0]const u8) error{NullFunction}!*anyopaque {
        const c_code = c.gcc_jit_result.get_code(self.toC(), funcname.ptr);
        return c_code orelse return error.NullFunction;
    }
    pub fn getGlobal(self: *Result, name: [:0]const u8) error{NullGlobal}!*anyopaque {
        const c_global = c.gcc_jit_result.get_global(self.toC(), name.ptr);
        return c_global orelse return error.NullGlobal;
    }
    pub fn release(self: *Result) void {
        c.gcc_jit_result.release(self.toC());
    }
};

pub const Object = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_object;

    pub inline fn toC(self: *Object) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Object {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn getContext(self: *Object) *Context {
        const c_context = c.gcc_jit_object.get_context(self.toC());
        return Context.fromC(c_context orelse unreachable);
    }
    pub fn getDebugString(self: *Object) ?[:0]const u8 {
        const c_string = c.gcc_jit_object.get_debug_string(self.toC());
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

        const c_object = c.gcc_jit_location.as_object(self.toC() orelse unreachable);

        return Object.fromC(c_object orelse unreachable);
    }
};

pub const Type = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_type;

    pub inline fn toC(self: *Type) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Type {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Type) *Object {
        const c_object = c.gcc_jit_type.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }

    // 2
    pub fn getPointer(self: *Type) *Type {
        const c_type = c.gcc_jit_type.get_pointer(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getConst(self: *Type) *Type {
        const c_type = c.gcc_jit_type.get_const(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getVolatile(self: *Type) *Type {
        const c_type = c.gcc_jit_type.get_volatile(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }

    // ABI version 7
    pub const getAligned =
        if (options.abi_version >= 7)
            struct {
                pub fn f(self: *Type, alignment_in_bytes: usize) *Type {
                    std.debug.assert(std.math.isPowerOfTwo(alignment_in_bytes));

                    const c_type = c.gcc_jit_type.get_aligned(self.toC(), alignment_in_bytes);
                    return Type.fromC(c_type orelse unreachable);
                }
            }.f
        else
            @compileError("getAligned is unavailable");

    // ABI version 8
    pub const getVector =
        if (options.abi_version >= 8)
            struct {
                pub fn f(self: *Type, num_units: usize) *Type {
                    std.debug.assert(std.math.isPowerOfTwo(num_units));

                    const c_type = c.gcc_jit_type.get_vector(self.toC(), num_units);
                    return Type.fromC(c_type orelse unreachable);
                }
            }.f
        else
            @compileError("getVector is unavailable");

    // ABI version 16
    pub const dyncastArray =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) error{TypeIsNotArray}!*Type {
                    const c_type = c.gcc_jit_type.dyncast_array(self.toC());
                    return Type.fromC(c_type orelse return error.TypeIsNotArray);
                }
            }.f
        else
            @compileError("dyncastArray is unavailable");
    pub const isBool =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) bool {
                    const c_bool = c.gcc_jit_type.is_bool(self.toC());
                    return c_bool != 0;
                }
            }.f
        else
            @compileError("isBool is unavailable");
    pub const isIntegral =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) bool {
                    const c_bool = c.gcc_jit_type.is_integral(self.toC());
                    return c_bool != 0;
                }
            }.f
        else
            @compileError("isIntegral is unavailable");
    pub const isPointer =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) error{TypeIsNotPointer}!*Type {
                    const c_type = c.gcc_jit_type.is_pointer(self.toC());
                    return Type.fromC(c_type orelse return error.TypeIsNotPointer);
                }
            }.f
        else
            @compileError("isPointer is unavailable");
    pub const isStruct =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) error{TypeIsNotStruct}!*Struct {
                    const c_struct = c.gcc_jit_type.is_struct(self.toC());
                    return Struct.fromC(c_struct orelse return error.TypeIsNotStruct);
                }
            }.f
        else
            @compileError("isStruct is unavailable");
    pub const dyncastVector =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) error{TypeIsNotVector}!*VectorType {
                    const c_vector_type = c.gcc_jit_type.dyncast_vector(self.toC());
                    return VectorType.fromC(c_vector_type orelse return error.TypeIsNotVector);
                }
            }.f
        else
            @compileError("dyncastVector is unavailable");
    pub const unqualified =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) *Type {
                    const c_type = c.gcc_jit_type.unqualified(self.toC());
                    return Type.fromC(c_type orelse unreachable);
                }
            }.f
        else
            @compileError("unqualified is unavailable");

    pub const dyncastFunctionPtrType =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Type) error{TypeIsNotFunction}!*FunctionType {
                    const c_function_type = c.gcc_jit_type.dyncast_function_ptr_type(self.toC());
                    return FunctionType.fromC(c_function_type orelse return error.TypeIsNotFunction);
                }
            }.f
        else
            @compileError("dyncastFunctionPtrType is unavailable");

    // ABI version 20
    pub const compatibleWith =
        if (options.abi_version >= 20)
            struct {
                pub fn f(self: *Type, other_type: *Type) bool {
                    const c_bool = c.compatible_types(self.toC(), other_type.toC());
                    return c_bool != 0;
                }
            }.f
        else
            @compileError("compatibleWith is unavailable");

    pub const getSize =
        if (options.abi_version >= 20)
            struct {
                pub fn f(self: *Type) error{TypeIsNotIntegerOrFloat}!usize {
                    const c_ssize_t = c.gcc_jit_type.get_size(self.toC());
                    if (c_ssize_t == -1) {
                        return error.TypeIsNotIntegerOrFloat;
                    } else {
                        return @intCast(c_ssize_t);
                    }
                }
            }.f
        else
            @compileError("getSize is unavailable");

    pub const getRestrict =
        if (options.abi_version >= 25)
            struct {
                pub fn f(self: *Type) *Type {
                    const c_type = c.gcc_jit_type.get_restrict(self.toC());
                    return Type.fromC(c_type.?);
                }
            }.f
        else
            @compileError("getRestrict is unavailable");
};

pub const Struct = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_struct;

    pub inline fn toC(self: *Struct) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Struct {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asType(self: *Struct) *Type {
        return Type.fromC(c.gcc_jit_struct.as_type(self.toC()) orelse unreachable);
    }
    pub fn setFields(self: *Struct, loc: Location, fields: []*Field) void {
        std.debug.assert(fields.len < std.math.maxInt(c_int));

        const c_fields_slice: []*Field.corresponding_c_struct = @ptrCast(fields);

        c.gcc_jit_struct.set_fields(self.toC(), loc.toC(), @intCast(c_fields_slice.len), c_fields_slice.ptr);
    }

    // ABI version 16
    pub const getField =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Struct, index: usize) *Field {
                    const c_field = c.gcc_jit_struct.get_field(self.toC(), index);
                    return Field.fromC(c_field orelse unreachable);
                }
            }.f
        else
            @compileError("getField is unavailable");
    pub const getFieldCount =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Struct) usize {
                    return c.gcc_jit_struct.get_field_count(self.toC());
                }
            }.f
        else
            @compileError("getFieldCount is unavailable");
};

pub const Field = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_field;

    pub inline fn toC(self: *Field) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Field {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Field) *Object {
        const c_object = c.gcc_jit_field.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
};

pub const Function = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_function;

    pub inline fn toC(self: *Function) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Function {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Function) *Object {
        const c_object = c.gcc_jit_function.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getParam(self: *Function, index: c_int) *Param {
        std.debug.assert(index >= 0);

        const c_param = c.gcc_jit_function.get_param(self.toC(), index);
        return Param.fromC(c_param orelse unreachable);
    }
    pub fn dumpToDot(self: *Function, path: [:0]const u8) void {
        c.gcc_jit_function.dump_to_dot(self.toC(), path.ptr);
    }

    // 2
    pub fn newBlock(self: *Function, Name: union(enum) { name: [:0]const u8, no_name }) *Block {
        const c_block = c.gcc_jit_function.new_block(self.toC(), if (Name == .name) Name.name.ptr else null);
        return Block.fromC(c_block orelse unreachable);
    }

    // 3
    pub fn newLocal(self: *Function, loc: Location, local_type: *Type, name: [:0]const u8) *Lvalue {
        const c_lvalue = c.gcc_jit_function.new_local(self.toC(), loc.toC(), local_type.toC(), name.ptr);
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // ABI version 9
    pub const getVector =
        if (options.abi_version >= 9)
            struct {
                pub fn f(self: *Function, loc: Location) error{NullRvalue}!*Rvalue {
                    const c_rvalue = c.gcc_jit_function.get_address(self.toC(), loc.toC());
                    return Rvalue.fromC(c_rvalue orelse return error.NullRvalue);
                }
            }.f
        else
            @compileError("getVector is unavailable");

    // ABI version 16
    pub const getReturnType =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Function) *Type {
                    const c_type = c.gcc_jit_function.get_return_type(self.toC());
                    return Type.fromC(c_type orelse unreachable);
                }
            }.f
        else
            @compileError("getReturnType is unavailable");
    pub const getParamCount =
        if (options.abi_version >= 16)
            struct {
                pub fn f(self: *Function) usize {
                    return c.gcc_jit_function.get_param_count(self.toC());
                }
            }.f
        else
            @compileError("getParamCount is unavailable");

    pub const addAttribute =
        if (options.abi_version >= 26)
            struct {
                pub fn f(self: *Function, attribute: FunctionAttribute) void {
                    c.gcc_jit_function.add_attribute(self.toC(), @intFromEnum(attribute));
                }
            }.f
        else
            @compileError("addAttribute is unavailable");
    pub const addStringAttribute =
        if (options.abi_version >= 26)
            struct {
                pub fn f(self: *Function, attribute: FunctionAttribute, value: [:0]const u8) void {
                    c.gcc_jit_function.add_string_attribute(self.toC(), @intFromEnum(attribute), value.ptr);
                }
            }.f
        else
            @compileError("addStringAttribute is unavailable");
    pub const addIntegerArrayAttribute =
        if (options.abi_version >= 26)
            struct {
                pub fn f(self: *Function, attribute: FunctionAttribute, values: []const c_int) void {
                    std.debug.assert(values.len < std.math.maxInt(c_int));
                    c.gcc_jit_function.add_integer_array_attribute(self.toC(), @intFromEnum(attribute), values.ptr, @intCast(values.len));
                }
            }.f
        else
            @compileError("addIntegerArrayAttribute is unavailable");
};

pub const Block = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_block;

    pub inline fn toC(self: *Block) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Block {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Block) *Object {
        const c_object = c.gcc_jit_block.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getFunction(self: *Block) *Function {
        const c_function = c.gcc_jit_block.get_function(self.toC());
        return Function.fromC(c_function orelse unreachable);
    }

    // 2
    pub fn addEval(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block.add_eval(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn addAssignment(self: *Block, loc: Location, lvalue: *Lvalue, rvalue: *Rvalue) void {
        c.gcc_jit_block.add_assignment(self.toC(), loc.toC(), lvalue.toC(), rvalue.toC());
    }
    pub fn addAssignmentOp(self: *Block, loc: Location, lvalue: *Lvalue, op: BinaryOp, rvalue: *Rvalue) void {
        c.gcc_jit_block.add_assignment_op(self.toC(), loc.toC(), lvalue.toC(), @intFromEnum(op), rvalue.toC());
    }
    pub fn addComment(self: *Block, loc: Location, text: [:0]const u8) void {
        c.gcc_jit_block.add_comment(self.toC(), loc.toC(), text.ptr);
    }
    pub fn endWithConditional(self: *Block, loc: Location, boolval: *Rvalue, on_true: *Block, on_false: *Block) void {
        c.gcc_jit_block.end_with_conditional(self.toC(), loc.toC(), boolval.toC(), on_true.toC(), on_false.toC());
    }
    pub fn endWithJump(self: *Block, loc: Location, target: *Block) void {
        c.gcc_jit_block.end_with_jump(self.toC(), loc.toC(), target.toC());
    }
    pub fn endWithReturn(self: *Block, loc: Location, rvalue: *Rvalue) void {
        c.gcc_jit_block.end_with_return(self.toC(), loc.toC(), rvalue.toC());
    }
    pub fn endWithVoidReturn(self: *Block, loc: Location) void {
        c.gcc_jit_block.end_with_void_return(self.toC(), loc.toC());
    }

    // ABI version 3
    pub const endWithSwitch =
        if (options.abi_version >= 3)
            struct {
                pub fn f(self: *Block, loc: Location, expr: *Rvalue, default_block: *Block, cases: []*Case) void {
                    std.debug.assert(cases.len < std.math.maxInt(c_int));

                    const c_cases_slice: []*Case.corresponding_c_struct = @ptrCast(cases);

                    c.gcc_jit_block.end_with_switch(self.toC(), loc.toC(), expr.toC(), default_block.toC(), @intCast(c_cases_slice.len), c_cases_slice.ptr);
                }
            }.f
        else
            @compileError("endWithSwitch is unavailable");

    // ABI version 15
    pub const addExtendedAsm =
        if (options.abi_version >= 15)
            struct {
                pub fn f(self: *Block, loc: Location, asm_template: [:0]const u8) error{NullExtendedAsm}!*ExtendedAsm {
                    const c_extended_asm = c.gcc_jit_block.add_extended_asm(self.toC(), loc.toC(), asm_template.ptr);
                    return ExtendedAsm.fromC(c_extended_asm orelse return error.NullExtendedAsm);
                }
            }.f
        else
            @compileError("addExtendedAsm is unavailable");
    pub const endWithExtendedAsmGoto =
        if (options.abi_version >= 15)
            struct {
                pub fn f(self: *Block, loc: Location, asm_template: [:0]const u8, goto_blocks: []*Block, FallthroughBlock: union(enum) { fallthrough_block: *Block, no_fallthrough_block: void }) *ExtendedAsm {
                    std.debug.assert(goto_blocks.len < std.math.maxInt(c_int));

                    const c_goto_blocks_slice: []*Block.corresponding_c_struct = @ptrCast(goto_blocks);
                    const c_extended_asm = c.gcc_jit_block.end_with_extended_asm_goto(self.toC(), loc.toC(), asm_template.ptr, @intCast(c_goto_blocks_slice.len), c_goto_blocks_slice.ptr, if (FallthroughBlock == .fallthrough_block) FallthroughBlock.fallthrough_block.toC() else null);
                    return ExtendedAsm.fromC(c_extended_asm orelse unreachable);
                }
            }.f
        else
            @compileError("endWithExtendedAsmGoto is unavailable");
};

pub const Rvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_rvalue;

    pub inline fn toC(self: *Rvalue) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Rvalue {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Rvalue) *Object {
        const c_object = c.gcc_jit_rvalue.as_object(self.toC());

        return Object.fromC(c_object orelse unreachable);
    }
    pub fn getType(self: *Rvalue) *Type {
        const c_type = c.gcc_jit_rvalue.get_type(self.toC());

        return Type.fromC(c_type orelse unreachable);
    }

    // 2
    /// self should be struct or union
    pub fn accessField(self: *Rvalue, loc: Location, field: *Field) *Rvalue {
        const c_rvalue = c.gcc_jit_rvalue.access_field(self.toC(), loc.toC(), field.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
    pub fn dereferenceField(self: *Rvalue, loc: Location, field: *Field) *Lvalue {
        const c_lvalue = c.gcc_jit_rvalue.dereference_field(self.toC(), loc.toC(), field.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }
    pub fn dereference(self: *Rvalue, loc: Location) *Lvalue {
        const c_lvalue = c.gcc_jit_rvalue.dereference(self.toC(), loc.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // ABI version 6
    pub const setBoolRequireTailCall =
        if (options.abi_version >= 6)
            struct {
                pub fn f(self: *Rvalue, require_tail_call: bool) void {
                    c.gcc_jit_rvalue.set_bool_require_tail_call(self.toC(), @intFromBool(require_tail_call));
                }
            }.f
        else
            @compileError("setBoolRequireTailCall is unavailable");
};

pub const Lvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_lvalue;

    pub inline fn toC(self: *Lvalue) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Lvalue {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Lvalue) *Object {
        const c_object = c.gcc_jit_lvalue.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn asRvalue(self: *Lvalue) *Rvalue {
        const c_rvalue = c.gcc_jit_lvalue.as_rvalue(self.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // 2
    /// when self is struct or union
    pub fn accessField(self: *Lvalue, loc: Location, field: *Field) *Lvalue {
        const c_lvalue = c.gcc_jit_lvalue.access_field(self.toC(), loc.toC(), field.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }

    // 3
    pub fn getAddress(self: *Lvalue, loc: Location) *Rvalue {
        const c_rvalue = c.gcc_jit_lvalue.get_address(self.toC(), loc.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }

    // ABI version 22
    pub const setRegisterName =
        if (options.abi_version >= 22)
            struct {
                pub fn f(self: *Lvalue, reg_name: [:0]const u8) void {
                    c.gcc_jit_lvalue.set_register_name(self.toC(), reg_name.ptr);
                }
            }.f
        else
            @compileError("setRegisterName is unavailable");

    // ABI version 24
    pub const setAlignment =
        if (options.abi_version >= 24)
            struct {
                pub fn f(self: *Lvalue, bytes: c_uint) void {
                    std.debug.assert(std.math.isPowerOfTwo(bytes));
                    c.gcc_jit_lvalue.set_alignment(self.toC(), bytes);
                }
            }.f
        else
            @compileError("setAlignment is unavailable");
    pub const getAlignment =
        if (options.abi_version >= 24)
            struct {
                pub fn f(self: *Lvalue) c_uint {
                    return c.gcc_jit_lvalue.get_alignment(self.toC());
                }
            }.f
        else
            @compileError("getAlignment is unavailable");

    pub const addStringAttribute =
        if (options.abi_version >= 26)
            struct {
                pub fn f(self: *Lvalue, attribute: VariableAttribute, value: [:0]const u8) void {
                    c.gcc_jit_lvalue.add_string_attribute(self.toC(), @intFromEnum(attribute), value.ptr);
                }
            }.f
        else
            @compileError("addStringAttribute is unavailable");
};

// doesn't exist in bindings, but I decided to add it
// as distinct from Lvalue type
pub const GlobalLvalue = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = Lvalue.corresponding_c_struct;

    pub inline fn toC(self: *GlobalLvalue) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *GlobalLvalue {
        return @ptrCast(c_struct);
    }

    pub inline fn toLvalue(self: *GlobalLvalue) *Lvalue {
        return Lvalue.fromC(self.toC());
    }

    // Functions itself
    // 1

    // ABI version 14
    pub const setInitializer =
        if (options.abi_version >= 14)
            struct {
                pub fn f(self: *GlobalLvalue, blob: *const anyopaque, num_bytes: usize) *GlobalLvalue {
                    const c_global_lvalue = c.global_set_initializer(self.toC(), blob, num_bytes);
                    return GlobalLvalue.fromC(c_global_lvalue orelse unreachable);
                }
            }.f
        else
            @compileError("setInitializer is unavailable");

    // ABI version 17
    pub const setThreadLocalStorageModel =
        if (options.abi_version >= 17)
            struct {
                pub fn f(self: *GlobalLvalue, model: ThreadLocalStorageModel) void {
                    c.gcc_jit_lvalue.set_tls_model(self.toC(), @intFromEnum(model));
                }
            }.f
        else
            @compileError("setThreadLocalStorageModel is unavailable");

    // ABI version 18
    pub const setLinkSection =
        if (options.abi_version >= 18)
            struct {
                pub fn f(self: *GlobalLvalue, section_name: [:0]const u8) void {
                    c.gcc_jit_lvalue.set_link_section(self.toC(), section_name.ptr);
                }
            }.f
        else
            @compileError("setLinkSection is unavailable");

    // ABI version 19
    pub const setInitializerRvalue =
        if (options.abi_version >= 19)
            struct {
                pub fn f(self: *GlobalLvalue, init_value: *Rvalue) error{NullGlobalLvalue}!*GlobalLvalue {
                    const c_global_lvalue = c.global_set_initializer_rvalue(self.toC(), init_value.toC());
                    return GlobalLvalue.fromC(c_global_lvalue orelse return error.NullGlobalLvalue);
                }
            }.f
        else
            @compileError("setInitializerRvalue is unavailable");
};

pub const Param = opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_param;

    pub inline fn toC(self: *Param) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Param {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Param) *Object {
        const c_object = c.gcc_jit_param.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn asLvalue(self: *Param) *Lvalue {
        const c_lvalue = c.gcc_jit_param.as_lvalue(self.toC());
        return Lvalue.fromC(c_lvalue orelse unreachable);
    }
    pub fn asRvalue(self: *Param) *Rvalue {
        const c_rvalue = c.gcc_jit_param.as_rvalue(self.toC());
        return Rvalue.fromC(c_rvalue orelse unreachable);
    }
};

// ABI version 3
pub const Case = if (options.abi_version >= 3) opaque {
    // Helpers to translate rfom and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_case;

    pub inline fn toC(self: *Case) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Case {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *Case) *Object {
        const c_object = c.gcc_jit_case.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
} else opaque {};

// ABI version 4
pub const Timer = if (options.abi_version >= 4) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_timer;

    pub inline fn toC(self: *Timer) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *Timer {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn new() error{NullTimer}!*Timer {
        const c_timer = c.gcc_jit_timer.new();
        return Timer.fromC(c_timer orelse return error.NullTimer);
    }
    pub fn release(self: *Timer) void {
        c.gcc_jit_timer.release(self.toC());
    }
    pub fn push(self: *Timer, item_name: [:0]const u8) void {
        c.gcc_jit_timer.push(self.toC(), item_name.ptr);
    }
    pub fn pop(self: *Timer, item_name: ?[:0]const u8) void {
        c.gcc_jit_timer.pop(self.toC(), if (item_name) |_item_name| _item_name.ptr else null);
    }
    pub fn print(self: *Timer, f_out: *std.c.FILE) void {
        c.gcc_jit_timer.print(self.toC(), f_out);
    }
} else opaque {};

// ABI version 13
pub const getVersion =
    if (options.abi_version >= 13)
        struct {
            pub fn f() std.SemanticVersion {
                const major_version: c_uint = @intCast(c.version_major());
                const minor_version: c_uint = @intCast(c.version_minor());
                const patchlevel_version: c_uint = @intCast(c.version_patchlevel());

                const semver = std.SemanticVersion{ .major = major_version, .minor = minor_version, .patch = patchlevel_version };
                return semver;
            }
        }.f
    else
        @compileError("getVersion is unavailable");

// ABI version 15
pub const ExtendedAsm = if (options.abi_version >= 15) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_extended_asm;

    pub inline fn toC(self: *ExtendedAsm) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *ExtendedAsm {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn asObject(self: *ExtendedAsm) *Object {
        const c_object = c.gcc_jit_extended_asm.as_object(self.toC());
        return Object.fromC(c_object orelse unreachable);
    }
    pub fn setVolatileFlag(self: *ExtendedAsm, flag: bool) void {
        c.gcc_jit_extended_asm.set_volatile_flag(self.toC(), @intFromBool(flag));
    }
    pub fn setInlineFlag(self: *ExtendedAsm, flag: bool) void {
        c.gcc_jit_extended_asm.set_inline_flag(self.toC(), @intFromBool(flag));
    }
    pub fn addOutputOperand(self: *ExtendedAsm, asm_symbolic_name: ?[:0]const u8, constraint: [:0]const u8, dest: *Lvalue) void {
        c.gcc_jit_extended_asm.add_output_operand(self.toC(), if (asm_symbolic_name) |n| n.ptr else null, constraint.ptr, dest.toC());
    }
    pub fn addInputOperand(self: *ExtendedAsm, asm_symbolic_name: ?[:0]const u8, constraint: [:0]const u8, src: *Rvalue) void {
        c.gcc_jit_extended_asm.add_input_operand(self.toC(), if (asm_symbolic_name) |n| n.ptr else null, constraint.ptr, src.toC());
    }
    pub fn addClobber(self: *ExtendedAsm, victim: [:0]const u8) void {
        c.gcc_jit_extended_asm.add_clobber(self.toC(), victim.ptr);
    }
} else opaque {};

// ABI version 16
pub const FunctionType = if (options.abi_version >= 16) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_function_type;

    pub inline fn toC(self: *FunctionType) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *FunctionType {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn getReturnType(self: *FunctionType) *Type {
        const c_type = c.gcc_jit_function_type.get_return_type(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
    pub fn getParamCount(self: *FunctionType) usize {
        return c.gcc_jit_function_type.get_param_count(self.toC());
    }
    pub fn getParamType(self: *FunctionType, index: usize) *Type {
        const c_type = c.gcc_jit_function_type.get_param_type(self.toC(), index);
        return Type.fromC(c_type orelse unreachable);
    }
} else opaque {};

// ABI version 16
pub const VectorType = if (options.abi_version >= 16) opaque {
    // Helpers to translate from and to corresponding C struct
    pub const corresponding_c_struct = c.gcc_jit_vector_type;

    pub inline fn toC(self: *VectorType) *corresponding_c_struct {
        return @ptrCast(self);
    }

    pub inline fn fromC(c_struct: *corresponding_c_struct) *VectorType {
        return @ptrCast(c_struct);
    }

    // Functions itself
    // 1
    pub fn getNumUnits(self: *VectorType) usize {
        return c.gcc_jit_vector_type.get_num_units(self.toC());
    }
    pub fn getElementType(self: *VectorType) *Type {
        const c_type = c.gcc_jit_vector_type.get_element_type(self.toC());
        return Type.fromC(c_type orelse unreachable);
    }
} else opaque {};

// Now enums!
pub const StringOption = enum(c.gcc_jit_str_option.Type) {
    program_name = c.gcc_jit_str_option.PROGNAME,
};
pub const IntOption = enum(c.gcc_jit_int_option.Type) {
    optimization_level = c.gcc_jit_int_option.OPTIMIZATION_LEVEL,
};
pub const BoolOption = enum(c.gcc_jit_bool_option.Type) {
    debuginfo = c.gcc_jit_bool_option.DEBUGINFO,
    dump_initial_tree = c.gcc_jit_bool_option.DUMP_INITIAL_TREE,
    dump_initial_gimple = c.gcc_jit_bool_option.DUMP_INITIAL_GIMPLE,
    dump_generated_code = c.gcc_jit_bool_option.DUMP_GENERATED_CODE,
    dump_summary = c.gcc_jit_bool_option.DUMP_SUMMARY,
    dump_everything = c.gcc_jit_bool_option.DUMP_EVERYTHING,
    selfcheck_gc = c.gcc_jit_bool_option.SELFCHECK_GC,
    keep_intermediates = c.gcc_jit_bool_option.KEEP_INTERMEDIATES,
};

pub const OutputKind = enum(c.gcc_jit_output_kind.Type) {
    assembler = c.gcc_jit_output_kind.ASSEMBLER,
    object_file = c.gcc_jit_output_kind.OBJECT_FILE,
    dynamic_library = c.gcc_jit_output_kind.DYNAMIC_LIBRARY,
    executable = c.gcc_jit_output_kind.EXECUTABLE,
};

pub const Types = blk: {
    const types_base_enum = enum(c.gcc_jit_types.Type) {
        void = c.gcc_jit_types.VOID,
        void_ptr = c.gcc_jit_types.VOID_PTR,

        bool = c.gcc_jit_types.BOOL,

        char = c.gcc_jit_types.CHAR,
        signed_char = c.gcc_jit_types.SIGNED_CHAR,
        unsigned_char = c.gcc_jit_types.UNSIGNED_CHAR,

        short = c.gcc_jit_types.SHORT,
        unsigned_short = c.gcc_jit_types.UNSIGNED_SHORT,

        int = c.gcc_jit_types.INT,
        unsigned_int = c.gcc_jit_types.UNSIGNED_INT,

        long = c.gcc_jit_types.LONG,
        unsigned_long = c.gcc_jit_types.UNSIGNED_LONG,
        long_long = c.gcc_jit_types.LONG_LONG,
        unsigned_long_long = c.gcc_jit_types.UNSIGNED_LONG_LONG,

        float = c.gcc_jit_types.FLOAT,
        double = c.gcc_jit_types.DOUBLE,
        long_double = c.gcc_jit_types.LONG_DOUBLE,

        const_char_ptr = c.gcc_jit_types.CONST_CHAR_PTR,

        // c lib types
        size_t = c.gcc_jit_types.SIZE_T,
        file_ptr = c.gcc_jit_types.FILE_PTR,

        complex_float = c.gcc_jit_types.COMPLEX_FLOAT,
        complex_double = c.gcc_jit_types.COMPLEX_DOUBLE,
        complex_long_double = c.gcc_jit_types.COMPLEX_LONG_DOUBLE,
    };
    // ABI version 20
    const abi_20_append_enum = if (options.abi_version >= 20) enum(c.gcc_jit_types.Type) {
        uint8_t = c.gcc_jit_types.UINT8_T,
        uint16_t = c.gcc_jit_types.UINT16_T,
        uint32_t = c.gcc_jit_types.UINT32_T,
        uint64_t = c.gcc_jit_types.UINT64_T,
        uint128_t = c.gcc_jit_types.UINT128_T,

        int8_t = c.gcc_jit_types.INT8_T,
        int16_t = c.gcc_jit_types.INT16_T,
        int32_t = c.gcc_jit_types.INT32_T,
        int64_t = c.gcc_jit_types.INT64_T,
        int128_t = c.gcc_jit_types.INT128_T,
    } else enum(c.gcc_jit_types.Type) {};

    const Types_typeInfo = ti: {
        var T = @typeInfo(types_base_enum);
        if (@hasField(std.builtin.Type, "Enum")) {
            T.Enum.fields = (T.Enum.fields ++ @typeInfo(abi_20_append_enum).Enum.fields);
            break :ti T;
        } else {
            T.@"enum".fields = (T.@"enum".fields ++ @typeInfo(abi_20_append_enum).@"enum".fields);
            break :ti T;
        }
    };

    break :blk @Type(Types_typeInfo);
};

pub const FunctionKind = enum(c.gcc_jit_function_kind.Type) {
    exported = c.gcc_jit_function_kind.EXPORTED,
    internal = c.gcc_jit_function_kind.INTERNAL,
    imported = c.gcc_jit_function_kind.IMPORTED,
    always_inline = c.gcc_jit_function_kind.ALWAYS_INLINE,
};

pub const ThreadLocalStorageModel = enum(c.gcc_jit_tls_model.Type) {
    none = c.gcc_jit_tls_model.NONE,
    global_dynamic = c.gcc_jit_tls_model.GLOBAL_DYNAMIC,
    local_dynamic = c.gcc_jit_tls_model.LOCAL_DYNAMIC,
    initial_exec = c.gcc_jit_tls_model.INITIAL_EXEC,
    local_exec = c.gcc_jit_tls_model.LOCAL_EXEC,
};

pub const GlobalKind = enum(c.gcc_jit_global_kind.Type) {
    exported = c.gcc_jit_global_kind.EXPORTED,
    internal = c.gcc_jit_global_kind.INTERNAL,
    imported = c.gcc_jit_global_kind.IMPORTED,
};

pub const UnaryUp = enum(c.gcc_jit_unary_op.Type) {
    minus = c.gcc_jit_unary_op.MINUS,
    bitwise_negate = c.gcc_jit_unary_op.BITWISE_NEGATE,
    logical_negate = c.gcc_jit_unary_op.LOGICAL_NEGATE,
    abs = c.gcc_jit_unary_op.ABS,
};

pub const BinaryOp = enum(c.gcc_jit_binary_op.Type) {
    plus = c.gcc_jit_binary_op.PLUS,
    minus = c.gcc_jit_binary_op.MINUS,
    mult = c.gcc_jit_binary_op.MULT,
    divide = c.gcc_jit_binary_op.DIVIDE,
    modulo = c.gcc_jit_binary_op.MODULO,

    bitwise_and = c.gcc_jit_binary_op.BITWISE_AND,
    bitwise_xor = c.gcc_jit_binary_op.BITWISE_XOR,
    bitwise_or = c.gcc_jit_binary_op.BITWISE_OR,

    logical_and = c.gcc_jit_binary_op.LOGICAL_AND,
    logical_or = c.gcc_jit_binary_op.LOGICAL_OR,

    left_shift = c.gcc_jit_binary_op.LSHIFT,
    right_shift = c.gcc_jit_binary_op.RSHIFT,
};

pub const Comparison = enum(c.gcc_jit_comparison.Type) {
    equals = c.gcc_jit_comparison.EQ,
    not_equals = c.gcc_jit_comparison.NE,
    less_than = c.gcc_jit_comparison.LT,
    less_than_or_equals = c.gcc_jit_comparison.LE,
    greater_than = c.gcc_jit_comparison.GT,
    greater_than_or_equals = c.gcc_jit_comparison.GE,
};

pub const FunctionAttribute = if (options.abi_version >= 26) enum(c.gcc_jit_fn_attribute.Type) {
    alias = c.gcc_jit_fn_attribute.ALIAS,
    always_inline = c.gcc_jit_fn_attribute.ALWAYS_INLINE,
    @"inline" = c.gcc_jit_fn_attribute.INLINE,
    @"noinline" = c.gcc_jit_fn_attribute.NOINLINE,
    target = c.gcc_jit_fn_attribute.TARGET,
    used = c.gcc_jit_fn_attribute.USED,
    visibility = c.gcc_jit_fn_attribute.VISIBILITY,
    cold = c.gcc_jit_fn_attribute.COLD,
    returns_twice = c.gcc_jit_fn_attribute.RETURNS_TWICE,
    pure = c.gcc_jit_fn_attribute.PURE,
    @"const" = c.gcc_jit_fn_attribute.CONST,
    weak = c.gcc_jit_fn_attribute.WEAK,
    nonnull = c.gcc_jit_fn_attribute.NONNULL,
} else enum {};

pub const VariableAttribute = if (options.abi_version >= 26) enum(c.gcc_jit_variable_attribute.Type) {
    visibility = c.gcc_jit_variable_attribute.VISIBILITY,
} else enum {};

test {
    std.testing.refAllDeclsRecursive(@This());
}
