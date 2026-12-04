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
    
    // Task to write a value to W register through legal DUT operation
    // Uses ALU_Op to select W as output and enable WE_W
    task write_W(input [7:0] value);
        begin
            // Set up ALU to pass A (KI) directly to W
            // ALU_Op[1:0] = 00 (NOT A, but we'll use A directly)
            // ALU_Op[3:2] = 00 (select V output)
            // ALU_Op[4] = 0 (A_Sel = 0, select KI)
            // ALU_Op[5] = 0 (B_Sel = 0)
            // ALU_Op[6] = 0 (B_Inv = 0)
            // ALU_Op[7] = 0 (C_In = 0)
            // ALU_Op[8] = 0 (S_Sel = 0)
            // ALU_Op[9] = 0 (D_Sel = 0)
            // ALU_Op[10] = 1 (WE_W = 1, enable W write)
            // ALU_Op[11] = 0
            ALU_Op = 12'b0000_0100_0000; // WE_W=1, LU_Op=00
            KI = value;
            CE = 1;
            WE_PSW = 0;
            @(posedge Clk);
            #1;
            CE = 0;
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
            // Set up for logical operation
            // ALU_Op[1:0] = LU_Op
            // ALU_Op[3:2] = 00 (select V output)
            // ALU_Op[4] = 0 (A_Sel = 0, select KI)
            // ALU_Op[5] = 0 (B_Sel = 0, select W)
            // ALU_Op[6] = 0 (B_Inv = 0)
            // ALU_Op[7] = 0 (C_In = 0)
            // ALU_Op[8] = 0 (S_Sel = 0)
            // ALU_Op[9] = 0 (D_Sel = 0)
            // ALU_Op[10] = 0 (WE_W = 0, no W write)
            // ALU_Op[11] = 0
            ALU_Op = {4'b0000, 4'b0000, lu_op};
            
            // Set operands
            KI = a_val;
            // W is already set to b_val via write_W task
            
            // Enable operation
            CE = 1;
            WE_PSW = 0;
            
            // Wait for combinational logic to settle
            #1;
            
            // Check V result (should appear on DO when D_Sel selects V)
            if (DO !== expected_v) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected DO=%02h, got %02h", 
                       lu_op, expected_v, DO);
            end
            
            // Check Z flag based on result
            if (Z !== (expected_v == 8'h00)) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected Z=%0b, got %0b", 
                       lu_op, (expected_v == 8'h00), Z);
            end
            
            // Check Z_Tst
            if (Z_Tst !== (DO == 8'h00)) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] LU_Op=%02b: Expected Z_Tst=%0b, got %0b", 
                       lu_op, (DO == 8'h00), Z_Tst);
            end
            
            test_count++;
            CE = 0;
            #1;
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
        
        // Test NOT A (LU_Op = 00) - B operand is ignored for NOT
        write_W(8'h00);
        check_logical_op(2'b00, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 8'hF0, 8'h00, 8'h0F);
        check_logical_op(2'b00, 8'h80, 8'h00, 8'h7F);
        check_logical_op(2'b00, 8'h7F, 8'h00, 8'h80);
        
        // Test A OR B (LU_Op = 01)
        write_W(8'h00);
        check_logical_op(2'b01, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'h00, 8'h55);
        check_logical_op(2'b01, 8'h0F, 8'h00, 8'h0F);
        check_logical_op(2'b01, 8'h80, 8'h00, 8'h80);
        check_logical_op(2'b01, 8'h7F, 8'h00, 8'h7F);
        check_logical_op(2'b01, 8'h33, 8'h00, 8'h33);
        
        write_W(8'hFF);
        check_logical_op(2'b01, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h55, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h80, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h7F, 8'hFF, 8'hFF);
        check_logical_op(2'b01, 8'h33, 8'hFF, 8'hFF);
        
        write_W(8'hAA);
        check_logical_op(2'b01, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hAA, 8'hAF);
        check_logical_op(2'b01, 8'h80, 8'hAA, 8'hAA);
        check_logical_op(2'b01, 8'h7F, 8'hAA, 8'hFF);
        check_logical_op(2'b01, 8'h33, 8'hAA, 8'hBB);
        
        write_W(8'hF0);
        check_logical_op(2'b01, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h80, 8'hF0, 8'hF0);
        check_logical_op(2'b01, 8'h7F, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 8'h33, 8'hF0, 8'hF3);
        
        write_W(8'h01);
        check_logical_op(2'b01, 8'h80, 8'h01, 8'h81);
        check_logical_op(2'b01, 8'h7F, 8'h01, 8'h7F);
        check_logical_op(2'b01, 8'h33, 8'h01, 8'h33);
        
        write_W(8'h80);
        check_logical_op(2'b01, 8'h7F, 8'h80, 8'hFF);
        check_logical_op(2'b01, 8'h33, 8'h80, 8'hB3);
        
        write_W(8'hCC);
        check_logical_op(2'b01, 8'h33, 8'hCC, 8'hFF);
        check_logical_op(2'b01, 8'h0F, 8'hCC, 8'hCF);
        
        // Test A AND B (LU_Op = 10)
        write_W(8'h00);
        check_logical_op(2'b10, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h55, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h80, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h7F, 8'h00, 8'h00);
        check_logical_op(2'b10, 8'h33, 8'h00, 8'h00);
        
        write_W(8'hFF);
        check_logical_op(2'b10, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b10, 8'hFF, 8'hFF, 8'hFF);
        check_logical_op(2'b10, 8'h55, 8'hFF, 8'h55);
        check_logical_op(2'b10, 8'h0F, 8'hFF, 8'h0F);
        check_logical_op(2'b10, 8'h80, 8'hFF, 8'h80);
        check_logical_op(2'b10, 8'h7F, 8'hFF, 8'h7F);
        check_logical_op(2'b10, 8'h33, 8'hFF, 8'h33);
        
        write_W(8'hAA);
        check_logical_op(2'b10, 8'h55, 8'hAA, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hAA, 8'h0A);
        check_logical_op(2'b10, 8'h80, 8'hAA, 8'h80);
        check_logical_op(2'b10, 8'h7F, 8'hAA, 8'h2A);
        check_logical_op(2'b10, 8'h33, 8'hAA, 8'h22);
        
        write_W(8'hF0);
        check_logical_op(2'b10, 8'h0F, 8'hF0, 8'h00);
        check_logical_op(2'b10, 8'h80, 8'hF0, 8'h80);
        check_logical_op(2'b10, 8'h7F, 8'hF0, 8'h70);
        check_logical_op(2'b10, 8'h33, 8'hF0, 8'h30);
        
        write_W(8'h01);
        check_logical_op(2'b10, 8'h80, 8'h01, 8'h00);
        check_logical_op(2'b10, 8'h7F, 8'h01, 8'h01);
        check_logical_op(2'b10, 8'h33, 8'h01, 8'h01);
        
        write_W(8'h80);
        check_logical_op(2'b10, 8'h7F, 8'h80, 8'h00);
        check_logical_op(2'b10, 8'h33, 8'h80, 8'h00);
        
        write_W(8'hCC);
        check_logical_op(2'b10, 8'h33, 8'hCC, 8'h00);
        check_logical_op(2'b10, 8'h0F, 8'hCC, 8'h0C);
        
        write_W(8'h55);
        check_logical_op(2'b10, 8'h55, 8'h55, 8'h55);
        check_logical_op(2'b10, 8'hAA, 8'h55, 8'h00);
        
        write_W(8'h0F);
        check_logical_op(2'b10, 8'h0F, 8'h0F, 8'h0F);
        check_logical_op(2'b10, 8'hF0, 8'h0F, 8'h00);
        
        // Test A XOR B (LU_Op = 11)
        write_W(8'h00);
        check_logical_op(2'b11, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 8'h55, 8'h00, 8'h55);
        check_logical_op(2'b11, 8'h0F, 8'h00, 8'h0F);
        check_logical_op(2'b11, 8'h80, 8'h00, 8'h80);
        check_logical_op(2'b11, 8'h7F, 8'h00, 8'h7F);
        check_logical_op(2'b11, 8'h33, 8'h00, 8'h33);
        
        write_W(8'hFF);
        check_logical_op(2'b11, 8'h00, 8'hFF, 8'hFF);
        check_logical_op(2'b11, 8'hFF, 8'hFF, 8'h00);
        check_logical_op(2'b11, 8'h55, 8'hFF, 8'hAA);
        check_logical_op(2'b11, 8'h0F, 8'hFF, 8'hF0);
        check_logical_op(2'b11, 8'h80, 8'hFF, 8'h7F);
        check_logical_op(2'b11, 8'h7F, 8'hFF, 8'h80);
        check_logical_op(2'b11, 8'h33, 8'hFF, 8'hCC);
        
        write_W(8'hAA);
        check_logical_op(2'b11, 8'h55, 8'hAA, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hAA, 8'hA5);
        check_logical_op(2'b11, 8'h80, 8'hAA, 8'h2A);
        check_logical_op(2'b11, 8'h7F, 8'hAA, 8'hD5);
        check_logical_op(2'b11, 8'h33, 8'hAA, 8'h99);
        
        write_W(8'hF0);
        check_logical_op(2'b11, 8'h0F, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 8'h80, 8'hF0, 8'h70);
        check_logical_op(2'b11, 8'h7F, 8'hF0, 8'h8F);
        check_logical_op(2'b11, 8'h33, 8'hF0, 8'hC3);
        
        write_W(8'h01);
        check_logical_op(2'b11, 8'h80, 8'h01, 8'h81);
        check_logical_op(2'b11, 8'h7F, 8'h01, 8'h7E);
        check_logical_op(2'b11, 8'h33, 8'h01, 8'h32);
        
        write_W(8'h80);
        check_logical_op(2'b11, 8'h7F, 8'h80, 8'hFF);
        check_logical_op(2'b11, 8'h33, 8'h80, 8'hB3);
        
        write_W(8'hCC);
        check_logical_op(2'b11, 8'h33, 8'hCC, 8'hFF);
        check_logical_op(2'b11, 8'h0F, 8'hCC, 8'hC3);
        
        write_W(8'h55);
        check_logical_op(2'b11, 8'h55, 8'h55, 8'h00);
        check_logical_op(2'b11, 8'hAA, 8'h55, 8'hFF);
        
        write_W(8'h0F);
        check_logical_op(2'b11, 8'h0F, 8'h0F, 8'h00);
        check_logical_op(2'b11, 8'hF0, 8'h0F, 8'hFF);
        
        // Test with specific patterns
        write_W(8'hA5);
        check_logical_op(2'b01, 8'h5A, 8'hA5, 8'hFF);  // OR
        check_logical_op(2'b10, 8'h5A, 8'hA5, 8'h00);  // AND
        check_logical_op(2'b11, 8'h5A, 8'hA5, 8'hFF);  // XOR
        
        write_W(8'h3C);
        check_logical_op(2'b00, 8'hC3, 8'h3C, 8'h3C);  // NOT
        check_logical_op(2'b01, 8'hC3, 8'h3C, 8'hFF);  // OR
        check_logical_op(2'b10, 8'hC3, 8'h3C, 8'h00);  // AND
        check_logical_op(2'b11, 8'hC3, 8'h3C, 8'hFF);  // XOR
        
        write_W(8'h69);
        check_logical_op(2'b00, 8'h96, 8'h69, 8'h69);  // NOT
        check_logical_op(2'b01, 8'h96, 8'h69, 8'hFF);  // OR
        check_logical_op(2'b10, 8'h96, 8'h69, 8'h00);  // AND
        check_logical_op(2'b11, 8'h96, 8'h69, 8'hFF);  // XOR
        
        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end
    
endmodule
