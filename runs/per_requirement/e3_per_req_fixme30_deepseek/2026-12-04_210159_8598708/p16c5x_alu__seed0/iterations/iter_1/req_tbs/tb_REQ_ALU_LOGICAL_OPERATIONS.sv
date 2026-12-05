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
        begin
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
        end
    endtask
    
    // Task to load W register with a value
    task load_w(input [7:0] value);
        begin
            CE = 1;
            WE_PSW = 0;
            // Use ADD operation with A_Sel=KI, B_Sel=W, WE_W=1
            // ALU_Op[11:8]=4'h1 for ADD, [7:4]=4'hA for A_Sel=KI, B_Sel=W, WE_W=1
            ALU_Op = 12'h1A0;
            KI = value;
            DI = 8'h00;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to perform logical operation and check result
    task check_logical_op(
        input [1:0] lu_op,
        input [7:0] a_val,
        input [7:0] b_val,
        input [7:0] expected_v
    );
        begin
            // Load W with b_val
            load_w(b_val);
            
            // Perform logical operation
            // ALU_Op[11:8]=4'h2 for logical ops, [7:4]=4'h0, [3:2]=2'b00, [1:0]=lu_op
            // This sets D_Sel to route V to DO
            ALU_Op = {4'h2, 4'h0, 2'b00, lu_op};
            KI = a_val;
            @(posedge Clk);
            #1;
            
            // Check V result (should be in DO)
            if (DO !== expected_v) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b A=%02h B=%02h: Expected DO=%02h, got %02h", 
                       lu_op, a_val, b_val, expected_v, DO);
            end
            
            // Check W register (should be updated with result if WE_W is set)
            // For logical operations, WE_W is typically set, so W should equal result
            if (W !== expected_v) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected W=%02h, got %02h", 
                       lu_op, expected_v, W);
            end
            
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        apply_reset();
        
        // Test NOT A (LU_Op = 00)
        // NOT operation: result = ~A
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        
        // Test A OR B (LU_Op = 01)
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h12, 8'h34, 8'h36);
        
        // Test A AND B (LU_Op = 10)
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h12, 8'h34, 8'h10);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        
        // Test A XOR B (LU_Op = 11)
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h12, 8'h34, 8'h26);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        // Test with random values
        check_logical_op(2'b00, 8'hA5, 8'h00, 8'h5A);
        check_logical_op(2'b01, 8'hA5, 8'h5A, 8'hFF);
        check_logical_op(2'b10, 8'hA5, 8'h5A, 8'h00);
        check_logical_op(2'b11, 8'hA5, 8'h5A, 8'hFF);
        
        // Test with all ones and zeros
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Test timeout");
    end

endmodule
