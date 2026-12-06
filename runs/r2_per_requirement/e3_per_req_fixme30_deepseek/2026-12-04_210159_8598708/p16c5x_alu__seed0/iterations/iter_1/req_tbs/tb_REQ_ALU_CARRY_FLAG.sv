`timescale 1ns/1ps

module tb_REQ_ALU_CARRY_FLAG;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply stimulus and check
    task apply_and_check(
        input logic rst_val,
        input logic ce_val,
        input logic we_psw_val,
        input logic [11:0] alu_op_val,
        input logic [7:0] di_val,
        input logic [7:0] ki_val,
        input logic expected_c,
        input string test_name
    );
        begin
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            @(posedge Clk);
            #1;
            if (C !== expected_c) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] %s: Expected C=%b, got C=%b", test_name, expected_c, C);
            end
        end
    endtask
    
    // Task to initialize DUT
    task initialize_dut;
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(negedge Clk);
            @(posedge Clk);
            #1;
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to set W register to a specific value
    task set_w_register(
        input logic [7:0] value
    );
        begin
            // Use ALU_Op with WE_W set (bit 11) and operation to load W from DI
            // Assuming ALU_Op[11] = WE_W, ALU_Op[10:6] = operation select
            // Operation 0x00 = load W from DI
            apply_and_check(0, 1, 0, 12'b100000_000000, value, 8'h00, 0, "set_w");
            // Verify W was set
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] set_w: Expected W=%h, got W=%h", value, W);
            end
        end
    endtask
    
    // Task to set DO register to a specific value
    task set_do_register(
        input logic [7:0] value
    );
        begin
            // Use ALU_Op with D_Sel set to load DO from DI
            // Assuming ALU_Op[10] = D_Sel, operation to load DO from DI
            apply_and_check(0, 1, 0, 12'b010000_000000, value, 8'h00, 0, "set_do");
            // Verify DO was set
            if (DO !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] set_do: Expected DO=%h, got DO=%h", value, DO);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        initialize_dut();
        
        // Test 1: reset_active - Reset clears C
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "reset_active");
        
        // Test 2: carry_from_addition - Addition with carry out
        // Set W to 1 first
        set_w_register(8'h01);
        
        // Now add 0xFF + 0x01 = 0x100, carry out
        // Use ALU_Op with C_Sel=1 (bit 5), addition operation
        // A = DI, B = W, addition with carry-in
        apply_and_check(0, 1, 0, 12'b000001_000001, 8'hFF, 8'h00, 1, "carry_from_addition");
        
        // Test 3: psw_write_enabled - WE_PSW loads DO[0] when C_Sel=0
        // Set DO[0]=1 via some operation
        set_do_register(8'h01);
        
        // Now load C from DO[0] with WE_PSW=1, C_Sel=0
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_enabled");
        
        // Test 4: psw_write_disabled - C holds when WE_PSW=0 and C_Sel=0
        // C should remain 1 from previous test
        apply_and_check(0, 1, 0, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_write_disabled");
        
        // Test 5: clock_disabled - C holds when CE=0
        // Set C to 0 first
        set_do_register(8'h00);
        apply_and_check(0, 1, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clear_c");
        
        // Now with CE=0, C should hold
        apply_and_check(0, 0, 1, 12'b000000_000000, 8'h00, 8'h00, 0, "clock_disabled");
        
        // Test 6: carry_from_shift_right - S_Dir=0 selects A[0]
        // Shift right: S_Dir=0 (bit 4), C_Sel=1 (bit 5)
        // Set A[0]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h01, 8'h00, 1, "carry_from_shift_right");
        
        // Test 7: carry_from_shift_left - S_Dir=1 selects A[7]
        // Shift left: S_Dir=1 (bit 4), C_Sel=1 (bit 5)
        // Set A[7]=1 via DI
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h80, 8'h00, 1, "carry_from_shift_left");
        
        // Additional check: shift right with A[0]=0
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h00, 8'h00, 0, "shift_right_zero");
        
        // Additional check: shift left with A[7]=0
        apply_and_check(0, 1, 0, 12'b000011_010000, 8'h00, 8'h00, 0, "shift_left_zero");
        
        // Test: C holds when CE=0 with C_Sel=1
        // Set C to 1 first
        apply_and_check(0, 1, 0, 12'b000011_000000, 8'h01, 8'h00, 1, "set_c_shift");
        
        // Now with CE=0, C should hold even with C_Sel=1
        apply_and_check(0, 0, 0, 12'b000011_000000, 8'h00, 8'h00, 1, "clock_disabled_csel");
        
        // Test: WE_PSW=0 with C_Sel=0 and CE=1, C holds
        apply_and_check(0, 1, 0, 12'b000000_000000, 8'h00, 8'h00, 1, "psw_disabled_hold");
        
        // Final reset check
        apply_and_check(1, 0, 0, 12'h000, 8'h00, 8'h00, 0, "final_reset");
        
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end
    
endmodule
