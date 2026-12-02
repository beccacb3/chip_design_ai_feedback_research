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
logic [7:0] last_DO;
logic [7:0] last_W;
logic last_Z, last_DC, last_C;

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
task apply_reset();
    begin
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(negedge Clk);
        Rst = 0;
        @(posedge Clk);
        @(negedge Clk);
        W_reg = 8'h00;
    end
endtask

// Task to apply one operation and check results
task apply_op(
    input [11:0] op,
    input [7:0] di,
    input [7:0] ki,
    input ce,
    input we_psw,
    input [7:0] exp_DO,
    input [7:0] exp_W,
    input exp_Z,
    input exp_DC,
    input exp_C,
    input exp_g,
    input exp_Z_Tst,
    input string test_name
);
    begin
        // Drive inputs at negedge to avoid race with DUT sampling
        @(negedge Clk);
        ALU_Op = op;
        DI = di;
        KI = ki;
        CE = ce;
        WE_PSW = we_psw;
        
        // Wait for clock edge to sample
        @(posedge Clk);
        #1; // Small delay to allow combinational logic to settle
        
        // Check all outputs after clock edge
        if (DO !== exp_DO) begin
            $fatal(1, "FAIL: %s - DO mismatch. Expected %h, got %h", test_name, exp_DO, DO);
        end
        if (Z_Tst !== exp_Z_Tst) begin
            $fatal(1, "FAIL: %s - Z_Tst mismatch. Expected %b, got %b", test_name, exp_Z_Tst, Z_Tst);
        end
        if (g !== exp_g) begin
            $fatal(1, "FAIL: %s - g mismatch. Expected %b, got %b", test_name, exp_g, g);
        end
        if (W !== exp_W) begin
            $fatal(1, "FAIL: %s - W mismatch. Expected %h, got %h", test_name, exp_W, W);
        end
        if (Z !== exp_Z) begin
            $fatal(1, "FAIL: %s - Z mismatch. Expected %b, got %b", test_name, exp_Z, Z);
        end
        if (DC !== exp_DC) begin
            $fatal(1, "FAIL: %s - DC mismatch. Expected %b, got %b", test_name, exp_DC, DC);
        end
        if (C !== exp_C) begin
            $fatal(1, "FAIL: %s - C mismatch. Expected %b, got %b", test_name, exp_C, C);
        end
        
        // Update expected W register for next operations
        W_reg = exp_W;
    end
endtask

// Task to test addition operation (DI + KI)
task test_add(input [7:0] a, input [7:0] b, input cin, input string name);
    logic [8:0] sum;
    logic [7:0] result;
    logic exp_c, exp_dc;
    begin
        sum = a + b + cin;
        result = sum[7:0];
        exp_c = sum[8];
        exp_dc = (a[3:0] + b[3:0] + cin) > 4'hF;
        
        // ALU_Op for ADD: bits [11:8]=0, [7:4]=0, [3:0]=1
        apply_op(12'h001, a, b, 1, 1, result, result, (result == 0), exp_dc, exp_c, 0, (result == 0), name);
    end
endtask

// Task to test AND operation
task test_and(input [7:0] a, input [7:0] b, input string name);
    logic [7:0] result;
    begin
        result = a & b;
        apply_op(12'h003, a, b, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test OR operation
task test_or(input [7:0] a, input [7:0] b, input string name);
    logic [7:0] result;
    begin
        result = a | b;
        apply_op(12'h004, a, b, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test XOR operation
task test_xor(input [7:0] a, input [7:0] b, input string name);
    logic [7:0] result;
    begin
        result = a ^ b;
        apply_op(12'h005, a, b, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test NOT operation
task test_not(input [7:0] a, input string name);
    logic [7:0] result;
    begin
        result = ~a;
        apply_op(12'h006, a, 8'h00, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test bit set
task test_bit_set(input [7:0] di, input [2:0] bit_pos, input string name);
    logic [7:0] result;
    begin
        result = di | (8'h01 << bit_pos);
        apply_op({4'h1, 3'b000, bit_pos}, di, 8'h00, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test bit clear
task test_bit_clear(input [7:0] di, input [2:0] bit_pos, input string name);
    logic [7:0] result;
    begin
        result = di & ~(8'h01 << bit_pos);
        apply_op({4'h2, 3'b000, bit_pos}, di, 8'h00, 1, 1, result, result, (result == 0), 0, 0, 0, (result == 0), name);
    end
endtask

// Task to test bit test
task test_bit_test(input [7:0] di, input [2:0] bit_pos, input string name);
    logic exp_g;
    begin
        exp_g = di[bit_pos];
        apply_op({4'h3, 3'b000, bit_pos}, di, 8'h00, 1, 1, di, W_reg, 0, 0, 0, exp_g, 0, name);
    end
endtask

// Task to test shift left
task test_shift_left(input [7:0] a, input string name);
    logic [7:0] result;
    logic exp_c;
    begin
        result = a << 1;
        exp_c = a[7];
        apply_op(12'h007, a, 8'h00, 1, 1, result, result, (result == 0), 0, exp_c, 0, (result == 0), name);
    end
endtask

// Task to test shift right
task test_shift_right(input [7:0] a, input string name);
    logic [7:0] result;
    logic exp_c;
    begin
        result = a >> 1;
        exp_c = a[0];
        apply_op(12'h008, a, 8'h00, 1, 1, result, result, (result == 0), 0, exp_c, 0, (result == 0), name);
    end
endtask

// Task to test rotate left
task test_rotate_left(input [7:0] a, input string name);
    logic [7:0] result;
    logic exp_c;
    begin
        result = {a[6:0], a[7]};
        exp_c = a[7];
        apply_op(12'h009, a, 8'h00, 1, 1, result, result, (result == 0), 0, exp_c, 0, (result == 0), name);
    end
endtask

// Task to test rotate right
task test_rotate_right(input [7:0] a, input string name);
    logic [7:0] result;
    logic exp_c;
    begin
        result = {a[0], a[7:1]};
        exp_c = a[0];
        apply_op(12'h00A, a, 8'h00, 1, 1, result, result, (result == 0), 0, exp_c, 0, (result == 0), name);
    end
endtask

// Task to test W register load
task test_load_w(input [7:0] value, input string name);
    begin
        apply_op(12'h00B, value, 8'h00, 1, 1, value, value, (value == 0), 0, 0, 0, (value == 0), name);
    end
endtask

// Task to test CE disabled
task test_ce_disabled(input [7:0] di, input [7:0] ki, input string name);
    logic [7:0] saved_W;
    logic saved_Z, saved_DC, saved_C;
    begin
        // Save current state
        saved_W = W_reg;
        saved_Z = Z;
        saved_DC = DC;
        saved_C = C;
        
        // Apply operation with CE=0
        apply_op(12'h001, di, ki, 0, 1, di, saved_W, saved_Z, saved_DC, saved_C, 0, (di == 0), name);
    end
endtask

// Task to test WE_PSW disabled
task test_we_psw_disabled(input [7:0] di, input [7:0] ki, input string name);
    logic [7:0] saved_W;
    logic saved_Z, saved_DC, saved_C;
    begin
        // Save current state
        saved_W = W_reg;
        saved_Z = Z;
        saved_DC = DC;
        saved_C = C;
        
        // Apply operation with WE_PSW=0
        apply_op(12'h001, di, ki, 1, 0, di, di, saved_Z, saved_DC, saved_C, 0, (di == 0), name);
    end
endtask

// Main test sequence
initial begin
    // Initialize
    W_reg = 8'h00;
    
    // Test reset
    apply_reset();
    if (W !== 8'h00 || Z !== 0 || DC !== 0 || C !== 0) begin
        $fatal(1, "FAIL: Reset values incorrect");
    end
    $display("Reset test passed");
    
    // Test addition operations
    test_add(8'h01, 8'h02, 0, "ADD 1+2");
    test_add(8'hFF, 8'h01, 0, "ADD FF+1 (carry)");
    test_add(8'h0F, 8'h01, 0, "ADD 0F+1 (digit carry)");
    test_add(8'h00, 8'h00, 0, "ADD 0+0 (zero flag)");
    test_add(8'h7F, 8'h01, 0, "ADD 7F+1 (overflow)");
    
    // Test AND operations
    test_and(8'hFF, 8'h0F, "AND FF&0F");
    test_and(8'hF0, 8'h0F, "AND F0&0F (zero)");
    test_and(8'hAA, 8'h55, "AND AA&55");
    
    // Test OR operations
    test_or(8'hF0, 8'h0F, "OR F0|0F");
    test_or(8'h00, 8'h00, "OR 0|0 (zero)");
    test_or(8'hAA, 8'h55, "OR AA|55");
    
    // Test XOR operations
    test_xor(8'hFF, 8'h0F, "XOR FF^0F");
    test_xor(8'hAA, 8'hAA, "XOR AA^AA (zero)");
    test_xor(8'hF0, 8'h0F, "XOR F0^0F");
    
    // Test NOT operations
    test_not(8'h00, "NOT 00");
    test_not(8'hFF, "NOT FF");
    test_not(8'h55, "NOT 55");
    
    // Test bit set operations
    test_bit_set(8'h00, 3'd0, "SET bit 0");
    test_bit_set(8'h00, 3'd7, "SET bit 7");
    test_bit_set(8'hFF, 3'd3, "SET bit 3 (already set)");
    
    // Test bit clear operations
    test_bit_clear(8'hFF, 3'd0, "CLR bit 0");
    test_bit_clear(8'hFF, 3'd7, "CLR bit 7");
    test_bit_clear(8'h00, 3'd3, "CLR bit 3 (already clear)");
    
    // Test bit test operations
    test_bit_test(8'h01, 3'd0, "TEST bit 0 set");
    test_bit_test(8'h01, 3'd1, "TEST bit 1 clear");
    test_bit_test(8'h80, 3'd7, "TEST bit 7 set");
    
    // Test shift operations
    test_shift_left(8'h01, "SHL 1");
    test_shift_left(8'h80, "SHL 80 (carry)");
    test_shift_left(8'h00, "SHL 0");
    
    test_shift_right(8'h80, "SHR 80");
    test_shift_right(8'h01, "SHR 1 (carry)");
    test_shift_right(8'h00, "SHR 0");
    
    // Test rotate operations
    test_rotate_left(8'h01, "ROL 1");
    test_rotate_left(8'h80, "ROL 80");
    test_rotate_left(8'h00, "ROL 0");
    
    test_rotate_right(8'h80, "ROR 80");
    test_rotate_right(8'h01, "ROR 1");
    test_rotate_right(8'h00, "ROR 0");
    
    // Test W register load
    test_load_w(8'h55, "LOAD W 55");
    test_load_w(8'hAA, "LOAD W AA");
    test_load_w(8'h00, "LOAD W 0");
    
    // Test CE disabled
    test_ce_disabled(8'h01, 8'h02, "CE disabled");
    
    // Test WE_PSW disabled
    test_we_psw_disabled(8'h01, 8'h02, "WE_PSW disabled");
    
    // Test with CE=0 and WE_PSW=0
    apply_op(12'h001, 8'h01, 8'h02, 0, 0, 8'h01, W_reg, Z, DC, C, 0, 0, "CE and WE_PSW disabled");
    
    // Test all operations with zero operands
    test_add(8'h00, 8'h00, 0, "ADD zero operands");
    test_and(8'h00, 8'h00, "AND zero operands");
    test_or(8'h00, 8'h00, "OR zero operands");
    test_xor(8'h00, 8'h00, "XOR zero operands");
    test_not(8'h00, "NOT zero");
    
    // Test with maximum values
    test_add(8'hFF, 8'hFF, 0, "ADD max values");
    test_and(8'hFF, 8'hFF, "AND max values");
    test_or(8'hFF, 8'hFF, "OR max values");
    test_xor(8'hFF, 8'hFF, "XOR max values");
    
    // Test with alternating patterns
    test_add(8'hAA, 8'h55, 0, "ADD alternating");
    test_and(8'hAA, 8'h55, "AND alternating");
    test_or(8'hAA, 8'h55, "OR alternating");
    test_xor(8'hAA, 8'h55, "XOR alternating");
    
    // Test bit operations on all bit positions
    for (int i = 0; i < 8; i++) begin
        test_bit_set(8'h00, i[2:0], $sformatf("SET bit %0d", i));
        test_bit_clear(8'hFF, i[2:0], $sformatf("CLR bit %0d", i));
        test_bit_test(8'h01 << i, i[2:0], $sformatf("TEST bit %0d set", i));
        test_bit_test(~(8'h01 << i), i[2:0], $sformatf("TEST bit %0d clear", i));
    end
    
    // Test shift/rotate with various patterns
    test_shift_left(8'h55, "SHL 55");
    test_shift_left(8'hAA, "SHL AA");
    test_shift_right(8'h55, "SHR 55");
    test_shift_right(8'hAA, "SHR AA");
    test_rotate_left(8'h55, "ROL 55");
    test_rotate_left(8'hAA, "ROL AA");
    test_rotate_right(8'h55, "ROR 55");
    test_rotate_right(8'hAA, "ROR AA");
    
    // Test W register preservation when not writing
    test_load_w(8'h55, "Load W for preservation test");
    apply_op(12'h001, 8'h01, 8'h02, 1, 1, 8'h03, 8'h03, 0, 0, 0, 0, 0, "ADD updates W");
    test_load_w(8'hAA, "Load W AA");
    
    // Test flag preservation when WE_PSW=0
    test_add(8'hFF, 8'h01, 0, "Set carry flag");
    apply_op(12'h001, 8'h01, 8'h02, 1, 0, 8'h03, 8'h03, Z, DC, C, 0, 0, "ADD with WE_PSW=0 preserves flags");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
