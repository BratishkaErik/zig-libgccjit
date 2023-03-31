const std = @import("std");
const GccJit = @import("zig-gccjit");

// Tutorial part 1: Hello World
pub fn create_code(ctxt: GccJit.Context) void {
    const void_type: GccJit.Type = ctxt.getType(.void);
    const const_char_ptr_type: GccJit.Type = ctxt.getType(.const_char_ptr);
    const param_name: GccJit.Param = ctxt.newParam(.no_location, const_char_ptr_type, "name");
    const func: GccJit.Function = ctxt.newFunction(.no_location, .exported, void_type, "greet", &.{param_name}, .not_variadic);

    const param_format: GccJit.Param = ctxt.newParam(.no_location, const_char_ptr_type, "format");
    const printf_func: GccJit.Function = ctxt.newFunction(.no_location, .imported, ctxt.getType(.int), "printf", &.{param_format}, .variadic);
    var args: [2]GccJit.RValue = undefined;
    args[0] = ctxt.newStringLiteral("hello %s\n");
    args[1] = param_name.asRvalue();

    const block: GccJit.Block = func.newBlock(null);

    block.addEval(.no_location, ctxt.newCall(.no_location, printf_func, &args));
    block.endWithVoidReturn(.no_location);
}
pub fn main() !void {
    const stderr = std.io.getStdErr().writer();

    var ctxt: GccJit.Context = undefined;
    var result: GccJit.Result = undefined;

    ctxt = GccJit.Context.acquire() catch {
        try stderr.print("NULL ctxt", .{});
        std.os.exit(1);
    };

    ctxt.setBoolOption(.dump_generated_code, false);

    create_code(ctxt);

    result = ctxt.compile() catch {
        try stderr.print("NULL result", .{});
        std.os.exit(1);
    };

    const fn_type = *const fn ([*c]const u8) callconv(.C) void;
    const greet: fn_type = @ptrCast(fn_type, result.getCode("greet") catch {
        try stderr.print("NULL greet", .{});
        std.os.exit(@as(c_int, 1));
    });

    greet("world");
    greet("ZIG!");

    ctxt.release();
    result.release();
}
