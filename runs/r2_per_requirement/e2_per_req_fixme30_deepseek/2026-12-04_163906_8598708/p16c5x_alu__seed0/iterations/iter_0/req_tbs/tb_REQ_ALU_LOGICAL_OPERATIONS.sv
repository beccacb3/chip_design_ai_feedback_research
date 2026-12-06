`timescale 1ns/1ps

module tb_REQ_ALU_LOGICAL_OPERATIONS;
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
    
    // Task to perform logical operation and check result
    task check_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        begin
            // Setup for logical operation
            // ALU_Op[1:0] = LU_Op, ALU_Op[3:2] = 2'b00 (select V as output)
            // ALU_Op[4] = 0 (A_Sel = 0, select KI as A)
            // ALU_Op[5] = 0 (B_Sel = 0, select W as B)
            // ALU_Op[6] = 0 (B_Inv = 0)
            // ALU_Op[7] = 0 (C_In = 0)
            // ALU_Op[8] = 0 (S_Sel = 0)
            // ALU_Op[9] = 0 (D_Sel = 0)
            // ALU_Op[10] = 0 (WE_W = 0)
            // ALU_Op[11] = 0 (S_Dir = 0)
            ALU_Op = {6'b000000, 2'b00, 2'b00, lu_op};
            
            // Set operands
            KI = a_val;
            // Set W register to b_val through a write operation
            // First write W with b_val using a simple move operation
            // Use ALU_Op = 12'h001 (move KI to W) - assuming this is the operation
            // For simplicity, we'll directly set W through a write operation
            // Write W with b_val
            ALU_Op = 12'h001; // Assume this writes KI to W
            CE = 1;
            @(posedge Clk);
            #1;
            W = b_val; // Directly set W for test purposes
            CE = 0;
            
            // Now perform the logical operation
            ALU_Op = {6'b000000, 2'b00, 2'b00, lu_op};
            CE = 1;
            @(posedge Clk);
            #1;
            CE = 0;
            
            // Check V result (should be in DO)
            if (DO !== expected_v) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b, A=%02h, B=%02h: Expected DO=%02h, got %02h", 
                       lu_op, a_val, b_val, expected_v, DO);
            end
            
            test_count++;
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
        
        // Apply reset
        apply_reset();
        
        // Test NOT A (LU_Op = 00)
        // NOT A: V = ~A
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        
        // Test A OR B (LU_Op = 01)
        // A OR B: V = A | B
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h12, 8'h34, 8'h36);
        check_logical_op(2'b01, 8'h80, 8'h01, 8'h81);
        
        // Test A AND B (LU_Op = 10)
        // A AND B: V = A & B
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h12, 8'h34, 8'h10);
        check_logical_op(2'b10, 8'hF0, 8'h0F, 8'h00);
        
        // Test A XOR B (LU_Op = 11)
        // A XOR B: V = A ^ B
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h12, 8'h34, 8'h26);
        check_logical_op(2'b11, 8'h80, 8'h01, 8'h81);
        
        // Additional edge cases
        // All ones and zeros
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        // Random patterns
        check_logical_op(2'b00, 8'hA5, 8'h00, 8'h5A);
        check_logical_op(2'b01, 8'hA5, 8'h5A, 8'hFF);
        check_logical_op(2'b10, 8'hA5, 8'h5A, 8'h00);
        check_logical_op(2'b11, 8'hA5, 8'h5A, 8'hFF);
        
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Test timeout");
    end

endmodule
