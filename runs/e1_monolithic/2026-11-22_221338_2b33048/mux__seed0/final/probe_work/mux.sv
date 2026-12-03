module mux (
    input  wire d0,
    input  wire d1,
    input  wire d2,
    input  wire d3,
    input  wire s1,
    input  wire s0,
    output wire y
);

    wire mux1_out;
    wire mux2_out;
    assign mux1_out = s0 ? d1 : d0;
    assign mux2_out = s0 ? d3 : d2;

    assign y = s1 ? mux2_out : mux1_out;

always @(mux1_out) if (mux1_out !== 1'bx) $display("__COV__:mux.sv:13");
always @(mux2_out) if (mux2_out !== 1'bx) $display("__COV__:mux.sv:14");
always @(y) if (y !== 1'bx) $display("__COV__:mux.sv:16");
always @(*) if (s0 === 1'b0 && mux1_out === d0 && mux2_out === d2) $display("__FCOV__:REQ_STAGE1_MUX:s0_low_path");
always @(*) if (s0 === 1'b1 && mux1_out === d1 && mux2_out === d3) $display("__FCOV__:REQ_STAGE1_MUX:s0_high_path");
always @(*) if (s1 === 1'b0 && s0 === 1'b0 && y === d0) $display("__FCOV__:REQ_SEL_00_01:sel_00");
always @(*) if (s1 === 1'b0 && s0 === 1'b1 && y === d1) $display("__FCOV__:REQ_SEL_00_01:sel_01");
always @(*) if (s1 === 1'b1 && s0 === 1'b0 && y === d2) $display("__FCOV__:REQ_SEL_10_11:sel_10");
always @(*) if (s1 === 1'b1 && s0 === 1'b1 && y === d3) $display("__FCOV__:REQ_SEL_10_11:sel_11");
endmodule
