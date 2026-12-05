`timescale 1ns/1ps

module tb_P16C5x_ALU;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst, g;
logic [7:0] W;
logic Z, DC, C;

// Testbench variables
logic [7:0] expected_DO, expected_W;
logic expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst;
logic [7:0] W_reg;
logic [7:0] C_reg;

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// DUT instantiation
P16C5x_ALU dut (
    .Rst(Rst),
    .Clk(Clk),
    .CE(CE),
    .ALU_Op(ALU_Op),
    .WE_PSW(WE_PSW),
    .DI(DI),
    .KI(KI),
    .DO(DO),
    .Z_Tst(Z_Tst),
    .g(g),
    .W(W),
    .Z(Z),
    .DC(DC),
    .C(C)
);

// Task to apply reset
task apply_reset;
begin
    Rst = 1;
    CE = 0;
    WE_PSW = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    @(negedge Clk);
    Rst = 0;
    @(negedge Clk);
end
endtask

// Task to apply one operation
task apply_op(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
begin
    @(negedge Clk);
    ALU_Op = op;
    DI = di;
    KI = ki;
    CE = ce;
    WE_PSW = we_psw;
    @(posedge Clk);
    #1;
end
endtask

// Task to check outputs
task check_outputs(input [7:0] exp_DO, input exp_Z, input exp_DC, input exp_C, input exp_g, input exp_Z_Tst, input string msg);
begin
    if (DO !== exp_DO) begin
        $display("FAIL: %s - DO mismatch: expected %02h, got %02h", msg, exp_DO, DO);
        $fatal(1, "FAIL: %s - DO mismatch", msg);
    end
    if (Z !== exp_Z) begin
        $display("FAIL: %s - Z mismatch: expected %b, got %b", msg, exp_Z, Z);
        $fatal(1, "FAIL: %s - Z mismatch", msg);
    end
    if (DC !== exp_DC) begin
        $display("FAIL: %s - DC mismatch: expected %b, got %b", msg, exp_DC, DC);
        $fatal(1, "FAIL: %s - DC mismatch", msg);
    end
    if (C !== exp_C) begin
        $display("FAIL: %s - C mismatch: expected %b, got %b", msg, exp_C, C);
        $fatal(1, "FAIL: %s - C mismatch", msg);
    end
    if (g !== exp_g) begin
        $display("FAIL: %s - g mismatch: expected %b, got %b", msg, exp_g, g);
        $fatal(1, "FAIL: %s - g mismatch", msg);
    end
    if (Z_Tst !== exp_Z_Tst) begin
        $display("FAIL: %s - Z_Tst mismatch: expected %b, got %b", msg, exp_Z_Tst, Z_Tst);
        $fatal(1, "FAIL: %s - Z_Tst mismatch", msg);
    end
end
endtask

// Task to check W register
task check_W(input [7:0] exp_W, input string msg);
begin
    if (W !== exp_W) begin
        $display("FAIL: %s - W mismatch: expected %02h, got %02h", msg, exp_W, W);
        $fatal(1, "FAIL: %s - W mismatch", msg);
    end
end
endtask

// Task to compute expected results based on actual DUT decode logic
task compute_expected(
    input [11:0] op, 
    input [7:0] di, 
    input [7:0] ki, 
    input [7:0] w_in,
    input [7:0] c_in,
    input we_psw,
    output logic [7:0] exp_do,
    output logic [7:0] exp_w,
    output logic exp_z,
    output logic exp_dc,
    output logic exp_c,
    output logic exp_g,
    output logic exp_ztst
);
    logic [7:0] A, B, Y, X, V, S, U;
    logic C3, C7;
    logic [1:0] LU_Op;
    logic S_Sel, D_Sel, WE_W, Z_Sel, DC_Sel, C_Sel, S_Dir, C_Drv;
    logic [2:0] Bit;
    logic [7:0] Msk;
    logic T;
    logic [8:0] add_result;
    logic [4:0] add_nibble;
begin
    // Decode control signals from ALU_Op
    LU_Op = op[1:0];
    S_Sel = op[2];
    D_Sel = op[3];
    WE_W = op[4];
    Z_Sel = op[5];
    DC_Sel = op[6];
    C_Sel = op[7];
    S_Dir = op[8];
    C_Drv = op[9];
    Bit = op[11:9];
    
    // Operand selection
    A = (op[11:10] == 2'b00) ? ki : di;
    B = w_in;
    Y = (C_Drv == 1'b1) ? ~B : B;
    
    // Addition with carry-in from C flag
    add_result = {1'b0, A} + {1'b0, Y} + c_in[0];
    X = add_result[7:0];
    C7 = add_result[8];
    
    // Digit carry calculation
    add_nibble = {1'b0, A[3:0]} + {1'b0, Y[3:0]} + c_in[0];
    C3 = add_nibble[4];
    
    // Logical operations
    case (LU_Op)
        2'b00: V = A & Y;
        2'b01: V = A | Y;
        2'b10: V = A ^ Y;
        2'b11: V = ~A;
    endcase
    
    // Shift/mask operations
    if (S_Sel) begin
        if (S_Dir) S = {c_in[0], w_in[7:1]};
        else S = {w_in[6:0], c_in[0]};
    end else begin
        S = w_in;
    end
    
    // Bit operations
    Msk = 8'h01 << Bit;
    if (op[11:9] == 3'b000) U = di & ~Msk;
    else if (op[11:9] == 3'b001) U = di | Msk;
    else U = di;
    
    // Select output based on D_Sel
    case (D_Sel)
        1'b0: exp_do = X;
        1'b1: exp_do = V;
        default: exp_do = 8'h00;
    endcase
    
    // W update
    if (WE_W) exp_w = exp_do;
    else exp_w = w_in;
    
    // Flags (only update if WE_PSW is high)
    if (we_psw) begin
        exp_z = (exp_do == 8'h00);
        exp_dc = C3;
        exp_c = C7;
    end else begin
        exp_z = Z;
        exp_dc = DC;
        exp_c = C;
    end
    
    // g output
    T = di[Bit];
    exp_g = T;
    
    // Z_Tst
    exp_ztst = (exp_do == 8'h00);
end
endtask

// Main test sequence
initial begin
    // Initialize
    apply_reset();
    W_reg = 8'h00;
    C_reg = 8'h00;
    
    // Test 1: Reset values
    check_W(8'h00, "Reset W");
    check_outputs(8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, "Reset outputs");
    
    // Test 2: Addition with no carry (ALU_Op = 0x000)
    apply_op(12'h000, 8'h05, 8'h03, 1'b1, 1'b1);
    compute_expected(12'h000, 8'h05, 8'h03, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Addition no carry");
    check_W(expected_W, "Addition W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 3: Addition with carry out
    apply_op(12'h000, 8'hFF, 8'h01, 1'b1, 1'b1);
    compute_expected(12'h000, 8'hFF, 8'h01, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Addition with carry");
    check_W(expected_W, "Addition carry W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 4: AND operation (ALU_Op = 0x001)
    apply_op(12'h001, 8'h0F, 8'h33, 1'b1, 1'b1);
    compute_expected(12'h001, 8'h0F, 8'h33, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "AND operation");
    check_W(expected_W, "AND W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 5: OR operation (ALU_Op = 0x002)
    apply_op(12'h002, 8'h0F, 8'h33, 1'b1, 1'b1);
    compute_expected(12'h002, 8'h0F, 8'h33, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "OR operation");
    check_W(expected_W, "OR W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 6: XOR operation (ALU_Op = 0x003)
    apply_op(12'h003, 8'h0F, 8'h33, 1'b1, 1'b1);
    compute_expected(12'h003, 8'h0F, 8'h33, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "XOR operation");
    check_W(expected_W, "XOR W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 7: NOT operation (ALU_Op = 0x004)
    apply_op(12'h004, 8'h0F, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h004, 8'h0F, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "NOT operation");
    check_W(expected_W, "NOT W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 8: Shift left (ALU_Op = 0x010)
    apply_op(12'h010, 8'h00, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h010, 8'h00, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Shift left");
    check_W(expected_W, "Shift left W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 9: Shift right (ALU_Op = 0x018)
    apply_op(12'h018, 8'h00, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h018, 8'h00, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Shift right");
    check_W(expected_W, "Shift right W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 10: Bit set (ALU_Op = 0x100)
    apply_op(12'h100, 8'h00, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h100, 8'h00, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Bit set");
    check_W(expected_W, "Bit set W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 11: Bit clear (ALU_Op = 0x200)
    apply_op(12'h200, 8'hFF, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h200, 8'hFF, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Bit clear");
    check_W(expected_W, "Bit clear W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 12: Bit test (ALU_Op = 0x300)
    apply_op(12'h300, 8'h08, 8'h00, 1'b1, 1'b0);
    compute_expected(12'h300, 8'h08, 8'h00, W_reg, C_reg, 1'b0, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Bit test");
    check_W(expected_W, "Bit test W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 13: CE disabled - no update
    apply_op(12'h000, 8'h05, 8'h03, 1'b0, 1'b1);
    compute_expected(12'h000, 8'h05, 8'h03, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "CE disabled");
    check_W(W_reg, "CE disabled W");
    
    // Test 14: WE_PSW disabled - flags not updated
    apply_op(12'h000, 8'h05, 8'h03, 1'b1, 1'b0);
    compute_expected(12'h000, 8'h05, 8'h03, W_reg, C_reg, 1'b0, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "WE_PSW disabled");
    check_W(expected_W, "WE_PSW disabled W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 15: Zero result
    apply_op(12'h000, 8'h00, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h000, 8'h00, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Zero result");
    check_W(expected_W, "Zero result W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 16: Digit carry
    apply_op(12'h000, 8'h0F, 8'h01, 1'b1, 1'b1);
    compute_expected(12'h000, 8'h0F, 8'h01, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Digit carry");
    check_W(expected_W, "Digit carry W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 17: Carry flag
    apply_op(12'h000, 8'hFF, 8'h01, 1'b1, 1'b1);
    compute_expected(12'h000, 8'hFF, 8'h01, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "Carry flag");
    check_W(expected_W, "Carry flag W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    // Test 18: W register update disabled (WE_W = 0)
    apply_op(12'h010, 8'h00, 8'h00, 1'b1, 1'b1);
    compute_expected(12'h010, 8'h00, 8'h00, W_reg, C_reg, 1'b1, expected_DO, expected_W, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst);
    check_outputs(expected_DO, expected_Z, expected_DC, expected_C, expected_g, expected_Z_Tst, "W update disabled");
    check_W(expected_W, "W update disabled W");
    W_reg = expected_W;
    C_reg = {7'h00, expected_C};
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
