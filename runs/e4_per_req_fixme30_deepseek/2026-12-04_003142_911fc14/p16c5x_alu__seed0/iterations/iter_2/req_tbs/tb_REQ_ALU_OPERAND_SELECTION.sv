`timescale 1ns/1ps

module tb_REQ_ALU_OPERAND_SELECTION;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    wire [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] expected_W;
    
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
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            expected_W = 8'h00;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize W register through DUT operation
    // Use ADD with A=KI, B=0 to load W
    task init_w(input [7:0] value);
        begin
            // First set W to 0 using ADD with A=0, B=0
            @(negedge Clk);
            ALU_Op = 12'h001;  // ADD with A_Sel=0, B_Sel=1, B_Inv=0
            DI = 8'h00;
            KI = 8'h00;
            WE_PSW = 1;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            expected_W = 8'h00;
            
            // Verify W is 0
            if (W !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] init_w: W not reset to 0, got 0x%02X", W);
            end
            
            // Now load W with desired value using ADD with A=value, B=0
            @(negedge Clk);
            ALU_Op = 12'h001;  // ADD with A_Sel=0, B_Sel=1, B_Inv=0
            DI = 8'h00;
            KI = value;
            WE_PSW = 1;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            expected_W = value;
            
            // Verify W loaded correctly
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] init_w: W not loaded with 0x%02X, got 0x%02X", value, W);
            end
        end
    endtask
    
    // Task to perform a single ALU operation
    task do_operation(input [11:0] op, input [7:0] data_in, input [7:0] imm, input we_psw);
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = data_in;
            KI = imm;
            WE_PSW = we_psw;
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
        end
    endtask
    
    // Task to check operand selection for ADD operation
    task check_operand_selection(
        input logic a_sel, b_sel, b_inv,
        input [7:0] ki_val, di_val, w_val,
        input [7:0] expected_result,
        input string scenario
    );
        begin
            logic [11:0] op;
            logic [7:0] expected_do;
            logic [7:0] operand_a, operand_b;
            
            // Initialize W register to w_val
            init_w(w_val);
            
            // Build ALU_Op: [11]=A_Sel, [7]=B_Sel, [3]=B_Inv, [0]=ADD opcode
            op = {a_sel, 3'b000, b_sel, 3'b000, 3'b000, b_inv, 3'b001};
            
            // Compute expected operands
            operand_a = a_sel ? di_val : ki_val;
            operand_b = b_sel ? 8'h00 : expected_W;
            if (b_inv) operand_b = ~operand_b;
            
            // Expected result for ADD
            expected_do = operand_a + operand_b;
            
            // Perform operation
            do_operation(op, di_val, ki_val, 1);
            
            // Check result
            if (DO !== expected_do) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: Expected DO=0x%02X, got 0x%02X", 
                       scenario, expected_do, DO);
            end
            
            // Check W register (should not change for ADD)
            if (W !== expected_W) begin
                $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] %s: W register changed unexpectedly, expected 0x%02X, got 0x%02X", 
                       scenario, expected_W, W);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        expected_W = 8'h00;
        
        // Apply reset
        apply_reset();
        
        // Test scenario: a_sel_immediate (A_Sel=0, selects KI)
        check_operand_selection(0, 0, 0, 8'h05, 8'h03, 8'h02, 8'h07, "a_sel_immediate");
        
        // Test scenario: a_sel_data_input (A_Sel=1, selects DI)
        check_operand_selection(1, 0, 0, 8'h05, 8'h03, 8'h02, 8'h05, "a_sel_data_input");
        
        // Test scenario: b_sel_w_register (B_Sel=0, selects W)
        check_operand_selection(0, 0, 0, 8'h0A, 8'h00, 8'h03, 8'h0D, "b_sel_w_register");
        
        // Test scenario: b_sel_zero (B_Sel=1, selects 0)
        check_operand_selection(0, 1, 0, 8'h0A, 8'h00, 8'h03, 8'h0A, "b_sel_zero");
        
        // Test scenario: b_inverted (B_Inv=1)
        check_operand_selection(0, 0, 1, 8'h05, 8'h00, 8'h02, 8'h05 + ~8'h02, "b_inverted");
        
        // Test scenario: b_not_inverted (B_Inv=0)
        check_operand_selection(0, 0, 0, 8'h05, 8'h00, 8'h02, 8'h07, "b_not_inverted");
        
        // Additional corner cases
        
        // Test with B_Sel=1 and B_Inv=1 (B=~0 = 0xFF)
        check_operand_selection(0, 1, 1, 8'h01, 8'h00, 8'h00, 8'h01 + 8'hFF, "b_sel_zero_inverted");
        
        // Test with A_Sel=1 and B_Sel=1 (A=DI, B=0)
        check_operand_selection(1, 1, 0, 8'h00, 8'h3C, 8'h00, 8'h3C, "a_data_b_zero");
        
        // Test with A_Sel=1, B_Sel=1, B_Inv=1 (A=DI, B=~0)
        check_operand_selection(1, 1, 1, 8'h00, 8'h3C, 8'h00, 8'h3C + 8'hFF, "a_data_b_zero_inv");
        
        // Test with maximum values
        check_operand_selection(0, 0, 0, 8'hFF, 8'h00, 8'hFF, 8'hFE, "max_values");
        
        // Test with zero values
        check_operand_selection(0, 0, 0, 8'h00, 8'h00, 8'h00, 8'h00, "zero_values");
        
        // Test with B_Inv=1 and W=0 (B=0xFF)
        check_operand_selection(0, 0, 1, 8'h00, 8'h00, 8'h00, 8'hFF, "b_inv_zero_w");
        
        // Test with B_Inv=1 and W=0xFF (B=0x00)
        check_operand_selection(0, 0, 1, 8'h0F, 8'h00, 8'hFF, 8'h0F, "b_inv_max_w");
        
        // Test with A_Sel=1 and B_Sel=0, B_Inv=1 (A=DI, B=~W)
        check_operand_selection(1, 0, 1, 8'h00, 8'h0A, 8'h05, 8'h0A + ~8'h05, "a_data_b_w_inv");
        
        // All tests passed
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Testbench timeout");
    end

endmodule
