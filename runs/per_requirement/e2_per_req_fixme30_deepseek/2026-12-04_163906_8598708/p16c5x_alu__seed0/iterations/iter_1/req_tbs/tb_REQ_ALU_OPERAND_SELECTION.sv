`timescale 1ns/1ps

module tb_REQ_ALU_OPERAND_SELECTION;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer test_count = 0;
    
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
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to apply reset
    task apply_reset();
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to perform a single ALU operation
    task do_operation(
        input [11:0] op,
        input [7:0] data_in,
        input [7:0] imm,
        input ce,
        input we_psw
    );
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = data_in;
            KI = imm;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1; // Sample after clock edge
        end
    endtask
    
    // Task to initialize W register through a legal operation
    // Using ALU_Op bits: A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, WE_W=1
    // This performs ADD W + KI and writes result to W
    task init_w(input [7:0] value);
        begin
            // First reset W to 0 by adding 0 to 0
            do_operation(12'h001, 8'h00, 8'h00, 1, 0);
            // Now add value to W (W=0) and write to W
            // Need WE_W=1, which is bit 11 in ALU_Op
            do_operation(12'h801, 8'h00, value, 1, 0);
        end
    endtask
    
    // Task to check operand selection for ADD operation
    // ALU_Op bit assignments (based on spec):
    // [11] WE_W, [10] S_Dir, [9:8] S_Sel, [7:6] D_Sel, [5] B_Inv, [4] B_Sel, [3] A_Sel, [2:0] LU_Op
    task check_a_sel_immediate();
        logic [7:0] expected;
        begin
            // Initialize W to known value
            apply_reset();
            init_w(8'h10);
            if (W !== 8'h10) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] W initialization failed");
            
            // Test A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0
            // ADD W + KI: W=0x10, KI=0x20 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_immediate: DO=%h, expected %h", DO, expected);
            if (W !== 8'h10) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_immediate: W should not change");
            test_count++;
        end
    endtask
    
    // Task to check A_Sel=1 (DI)
    task check_a_sel_data_input();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test A_Sel=1 (DI), B_Sel=0 (W), B_Inv=0
            // ADD W + DI: W=0x10, DI=0x20 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=1, LU_Op=001
            do_operation(12'h009, 8'h20, 8'h00, 1, 1);
            expected = 8'h30;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] a_sel_data_input: DO=%h, expected %h", DO, expected);
            test_count++;
        end
    endtask
    
    // Task to check B_Sel=0 (W register)
    task check_b_sel_w_register();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Sel=0 (W), A_Sel=0 (KI)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_sel_w_register: DO=%h, expected %h", DO, expected);
            test_count++;
        end
    endtask
    
    // Task to check B_Sel=1 (zero)
    task check_b_sel_zero();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Sel=1 (0), A_Sel=0 (KI)
            // ADD KI + 0: KI=0x20 => 0x20
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=1, A_Sel=0, LU_Op=001
            do_operation(12'h011, 8'h00, 8'h20, 1, 1);
            expected = 8'h20;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_sel_zero: DO=%h, expected %h", DO, expected);
            test_count++;
        end
    endtask
    
    // Task to check B_Inv=1 (inverted B)
    task check_b_inverted();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Inv=1, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + ~W: KI=0x20, ~W=0xEF => 0x20 + 0xEF = 0x10F, lower 8 bits = 0x0F
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=1, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h021, 8'h00, 8'h20, 1, 1);
            expected = 8'h0F;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_inverted: DO=%h, expected %h", DO, expected);
            test_count++;
        end
    endtask
    
    // Task to check B_Inv=0 (not inverted)
    task check_b_not_inverted();
        logic [7:0] expected;
        begin
            apply_reset();
            init_w(8'h10);
            // Test B_Inv=0, A_Sel=0 (KI), B_Sel=0 (W)
            // ADD KI + W: KI=0x20, W=0x10 => 0x30
            // ALU_Op: WE_W=0, S_Dir=0, S_Sel=00, D_Sel=00, B_Inv=0, B_Sel=0, A_Sel=0, LU_Op=001
            do_operation(12'h001, 8'h00, 8'h20, 1, 1);
            expected = 8'h30;
            if (DO !== expected) $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] b_not_inverted: DO=%h, expected %h", DO, expected);
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ALU_OPERAND_SELECTION tests");
        check_a_sel_immediate();
        check_a_sel_data_input();
        check_b_sel_w_register();
        check_b_sel_zero();
        check_b_inverted();
        check_b_not_inverted();
        
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Test timeout");
    end

endmodule
