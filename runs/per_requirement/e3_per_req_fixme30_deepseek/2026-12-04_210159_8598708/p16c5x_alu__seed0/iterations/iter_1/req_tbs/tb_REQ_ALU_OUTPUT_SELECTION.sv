`timescale 1ns/1ps

module tb_REQ_ALU_OUTPUT_SELECTION;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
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
    
    // Task to apply reset with proper synchronization
    task apply_reset();
        begin
            // Deassert all control signals
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            
            // Assert reset at negedge
            @(negedge Clk);
            Rst = 1;
            
            // Wait for two clock edges to ensure reset is registered
            @(posedge Clk);
            @(posedge Clk);
            
            // Deassert reset at negedge
            @(negedge Clk);
            Rst = 0;
            
            // Wait for one more posedge to allow DO to be cleared
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to apply stimulus and wait for output
    task apply_stimulus(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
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
    
    // Test 1: Reset clears DO
    task test_reset_active();
        begin
            apply_reset();
            if (DO !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO. Expected 0x00, got 0x%02h", DO);
            end
            $display("  Reset test passed");
        end
    endtask
    
    // Test 2: Output addition result (D_Sel = 2'b00)
    task test_output_addition();
        begin
            // Setup: A = KI, B = W, addition operation
            // ALU_Op[7:6] = 00 for X output
            apply_reset();
            
            // Write W = 0x05 using AND operation with W write enable
            // ALU_Op = 12'b0001_00_00_00 (AND, D_Sel=00)
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h05, 1'b1, 1'b0);
            if (W !== 8'h05) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x05. Got 0x%02h", W);
            end
            
            // Perform addition: A = KI = 0x03, B = W = 0x05, result = 0x08
            // ALU_Op[11:8] = 4'b0010 for ADD, D_Sel = 00
            apply_stimulus(12'b0010_00_00_00, 8'h00, 8'h03, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output mismatch. Expected 0x08, got 0x%02h", DO);
            end
            $display("  Addition output test passed");
        end
    endtask
    
    // Test 3: Output logical result (D_Sel = 2'b01)
    task test_output_logical();
        begin
            apply_reset();
            
            // Setup W = 0x0F
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h0F, 1'b1, 1'b0);
            if (W !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x0F. Got 0x%02h", W);
            end
            
            // Perform AND: A = KI = 0x33, B = W = 0x0F, result = 0x03
            // ALU_Op[11:8] = 4'b0001 (AND), D_Sel = 01
            apply_stimulus(12'b0001_01_00_00, 8'h00, 8'h33, 1'b1, 1'b0);
            if (DO !== 8'h03) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output mismatch. Expected 0x03, got 0x%02h", DO);
            end
            $display("  Logical output test passed");
        end
    endtask
    
    // Test 4: Output shift result (D_Sel = 2'b10)
    task test_output_shift();
        begin
            apply_reset();
            
            // Setup W = 0x01
            apply_stimulus(12'b0001_00_00_00, 8'h00, 8'h01, 1'b1, 1'b0);
            if (W !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Failed to setup W=0x01. Got 0x%02h", W);
            end
            
            // Perform shift left: A = KI = 0x00, B = W = 0x01, result = 0x02
            // ALU_Op[11:8] = 4'b0100 (shift), D_Sel = 10, S_Dir = 0 (left)
            apply_stimulus(12'b0100_10_00_00, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h02) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output mismatch. Expected 0x02, got 0x%02h", DO);
            end
            $display("  Shift output test passed");
        end
    endtask
    
    // Test 5: Output bit manipulation result (D_Sel = 2'b11)
    task test_output_bit_manip();
        begin
            apply_reset();
            
            // Setup DI = 0x00, set bit 3
            // ALU_Op[11:8] = 4'b1000 (bit set), D_Sel = 11, Bit = 3
            apply_stimulus(12'b1000_11_00_11, 8'h00, 8'h00, 1'b1, 1'b0);
            if (DO !== 8'h08) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output mismatch. Expected 0x08, got 0x%02h", DO);
            end
            $display("  Bit manipulation output test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ALU_OUTPUT_SELECTION tests...");
        
        test_reset_active();
        test_output_addition();
        test_output_logical();
        test_output_shift();
        test_output_bit_manip();
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Test timeout");
    end

endmodule
